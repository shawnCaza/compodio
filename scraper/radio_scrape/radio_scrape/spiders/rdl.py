from collections import defaultdict
from datetime import datetime, timedelta, timezone
import re
from urllib.parse import urlsplit
from zoneinfo import ZoneInfo

import scrapy
from w3lib.url import safe_url_string

from radio_scrape.radio_scrape.archive_audio import mp3_range_request, mp3_range_size
from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_key


SOURCE = "rdl"
HOST = "rdl.de"
ORIGIN = f"https://{HOST}"
ARCHIVE = f"{ORIGIN}/mediathek"
SHOW_PATH = re.compile(r"/sendung/[a-z0-9]+(?:-[a-z0-9-]+)?/?")
TORONTO = ZoneInfo("America/Toronto")
LOOKBACK_DAYS = 120
MAX_PAGES = 40
RDL_SETTINGS = {
    "USER_AGENT": "Compodio (https://www.compodio.com)",
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 2,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "COOKIES_ENABLED": False,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
    "TELNETCONSOLE_ENABLED": False,
}


def station_show_url(value):
    parts = urlsplit(value)
    if (parts.scheme, parts.netloc) == ("https", HOST) and SHOW_PATH.fullmatch(parts.path):
        return f"{ORIGIN}{parts.path.rstrip('/')}"
    return None


def broadcast_date(article):
    labels = article.css(".field-name-field-showtime .date-display-single::attr(content)").getall()
    dates = []
    for label in labels:
        try:
            aired = datetime.fromisoformat(label)
        except ValueError:
            continue
        if aired.tzinfo is not None:
            dates.append(aired)
    return min(dates) if dates else None


def archive_recording(response, article, aired):
    show = article.css(".field-name-field-series .field-item a[href]")
    link = show.attrib.get("href", "")
    program = station_show_url(response.urljoin(link))
    title = show.xpath("normalize-space(.)").get(default="")
    label = article.css("h2.node-title").xpath("normalize-space(.)").get(default="").casefold()
    if (
        not program or not title or article.css(".rdl-audio-playbutton .expiration")
        or any(word in label for word in ("wiederholung", "rebroadcast"))
    ):
        return None
    download = article.css(".rdl-audio-playbutton a.download::attr(href)").get()
    if not download or download != article.css(".rdl-audio-meta a.audio::attr(href)").get():
        return None
    parts = urlsplit(download)
    if (
        (parts.scheme, parts.netloc) != ("https", HOST) or parts.query or parts.fragment
        or not parts.path.startswith("/sites/default/files/audio/")
        or not parts.path.casefold().endswith(".mp3")
    ):
        return None
    url = safe_url_string(download)
    local = aired.astimezone(TORONTO)
    if local.fold or len(url) > 300:
        return None
    image = article.css(f'.field-name-field-teaser-image a[href="{urlsplit(program).path}"] img::attr(src)').get()
    if image and (not image.startswith(f"{ORIGIN}/sites/default/files/") or len(image) > 200):
        image = None
    return program, title, local.replace(tzinfo=None), url, image


class RdlArchiveSpider(scrapy.Spider):
    allowed_domains = [HOST]

    def start_requests(self):
        db = MySQL()
        self.now = datetime.now(timezone.utc)
        self.cutoff = self.now - timedelta(days=LOOKBACK_DAYS)
        self.shows = {row["internal_link"]: row for row in db.get_shows_by_source(SOURCE)}
        self.excluded = {
            show_key(row["showName"])
            for row in db.get_show_names_from_other_sources(SOURCE)
            if row["showName"]
        }
        self.seen = set()
        self.prepare(db)
        yield scrapy.Request(ARCHIVE, self.parse, cb_kwargs={"page": 0})

    def parse(self, response, page):
        recent = False
        for article in response.css(".view-id-mediathek_live article.view-mode-mediathek"):
            aired = broadcast_date(article)
            if aired is None or aired < self.cutoff:
                continue
            recent = True
            record = archive_recording(response, article, aired)
            if aired <= self.now and record and record[3] not in self.seen:
                self.seen.add(record[3])
                if show_key(record[1]) not in self.excluded:
                    yield from self.accept_recording(*record)

        next_page = response.css(".pager-next a::attr(href)").get()
        if recent and page + 1 < MAX_PAGES and next_page == f"/mediathek?page={page + 1}":
            yield scrapy.Request(response.urljoin(next_page), self.parse, cb_kwargs={"page": page + 1})
        else:
            yield from self.finish_archive()

    def finish_archive(self):
        return ()


class RdlShowsSpider(RdlArchiveSpider):
    name = "rdl_shows"
    custom_settings = {**RDL_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def prepare(self, db):
        self.dates = defaultdict(set)
        self.art = {}
        self.titles = {}

    def accept_recording(self, url, title, ep_date, audio, image):
        self.dates[url].add(ep_date.date())
        self.titles.setdefault(url, title)
        if image:
            self.art.setdefault(url, image)
        return ()

    def finish_archive(self):
        cutoff = self.now.astimezone(TORONTO).date() - timedelta(days=60)
        for url, dates in self.dates.items():
            if url in self.shows or (len(dates) >= 2 and max(dates) >= cutoff):
                yield scrapy.Request(url, self.parse_show)

    def parse_show(self, response):
        url = station_show_url(response.url)
        if url not in self.titles:
            return
        description = " ".join(
            response.css(".pane-node-body").xpath(".//p//text()[normalize-space()]").getall()
        )
        title = self.shows.get(url, {}).get("showName", self.titles[url])
        yield ShowItem(
            showName=title[:250], source=SOURCE, img=self.art.get(url), desc=" ".join(description.split())[:4000],
            host=None, email=None, internal_link=url, ext_link=None, duration=0,
        )


class RdlEpisodesSpider(RdlArchiveSpider):
    name = "rdl_episodes"
    custom_settings = {**RDL_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def prepare(self, db):
        self.known = defaultdict(set)
        for row in db.get_episode_dates_by_source(SOURCE):
            self.known[row["show_id"]].add(row["ep_date"])

    def accept_recording(self, url, title, ep_date, audio, image):
        show = self.shows.get(url)
        if show and ep_date not in self.known[show["id"]]:
            show_id = show["id"]
            self.known[show_id].add(ep_date)
            yield mp3_range_request(audio, self.parse_audio, show_id=show_id, ep_date=ep_date)

    def parse_audio(self, response, show_id, ep_date):
        file_size = mp3_range_size(response)
        if file_size is not None:
            yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url, file_size=file_size)
