"""Radio Blau's seven-day replay archive, grouped by its editorial programme pages."""
from collections import defaultdict
from datetime import datetime, timedelta, timezone
from email.utils import parsedate_to_datetime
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

SOURCE = "blau"
STATION = "www.radioblau.de"
BASE = f"https://{STATION}"
ARCHIVE = f"{BASE}/nachhoeren/"
ARCHIVE_DAYS = 7
TORONTO = ZoneInfo("America/Toronto")
BLAU_SETTINGS = {
    "USER_AGENT": "Compodio (https://www.compodio.com)",
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 2,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "COOKIES_ENABLED": False,
    "TELNETCONSOLE_ENABLED": False,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
}
# These programme pages identify outside production or station administration.
SKIP_NAMES = {"democracy-now", "darc-radio", "radio-darc", "der-rost-brennt", "frequenz-femina", "blauadmin", "freier-sendeplatz"}
SYNDICATED = re.compile(r"sendungs[üu]bernahme|aus dem hause radio|produziert (?:von|bei) radio (?!blau)", re.I)


def archive_groups(response, now):
    groups = defaultdict(list)
    for entry in response.css("article.mediathek-entry"):
        editorial = entry.css('.mediathek-entry-more a[href*="/redaktion/"]')
        title = editorial.xpath("normalize-space(.)").get(default="")
        link = editorial.attrib.get("href", "")
        if not re.fullmatch(re.escape(BASE) + r"/redaktion/[a-z0-9%-]+/", link):
            continue
        key = show_key(title)
        if not key or key in SKIP_NAMES or link.rstrip("/").rsplit("/", 1)[-1] in SKIP_NAMES:
            continue
        description = entry.css(".mediathek-entry-content").xpath("normalize-space(.)").get(default="")
        if re.search(r"\b(?:wdh\.?|wiederholung|rebroadcast)\b", description, re.I):
            continue
        try:
            published = datetime.fromisoformat(entry.css("time::attr(datetime)").get(default=""))
        except ValueError:
            continue
        if published.tzinfo is None or not now - timedelta(days=ARCHIVE_DAYS) < published < now:
            continue
        audio = entry.css(".mediathek-entry-player-download-link::attr(href)").get(default="")
        parts = urlsplit(audio)
        if ((parts.scheme, parts.netloc) != ("https", STATION) or not parts.path.startswith("/media/")
                or not parts.path.lower().endswith(".mp3") or parts.query or parts.fragment):
            continue
        audio = safe_url_string(audio)
        local = published.astimezone(TORONTO)
        if len(audio) > 300 or local.fold:
            continue
        episode_title = entry.css(".mediathek-entry-title").xpath("normalize-space(.)").get()
        groups[(key, title, link)].append((local.replace(tzinfo=None), audio, published, episode_title))
    return groups


def programme_info(response):
    title = response.css("main h1.entry-title").xpath("normalize-space(.)").get(default="")
    description = response.css("main > .entry-content").get(default="")
    text = response.css("main > .entry-content").xpath("normalize-space(.)").get(default="")
    if not title or show_key(title) in SKIP_NAMES or SYNDICATED.search(text):
        return None
    image = response.css("main .header-thumbnail img::attr(src)").get()
    if image:
        parts = urlsplit(image)
        if (parts.scheme != "https" or parts.netloc not in {STATION, "intern.radioblau.de"}
                or not re.match(r"/+media/shows/", parts.path) or len(safe_url_string(image)) > 200):
            image = None
        else:
            image = safe_url_string(image)
    return title, description[:4000], image


class BlauArchiveSpider(scrapy.Spider):
    allowed_domains = [STATION]

    def start_requests(self):
        db = MySQL()
        self.now = datetime.now(timezone.utc)
        self.shows = {show_key(r["showName"]): r for r in db.get_shows_by_source(SOURCE)}
        self.excluded = {show_key(r["showName"]) for r in db.get_show_names_from_other_sources(SOURCE) if r["showName"]}
        self.known = defaultdict(set)
        for row in db.get_episode_dates_by_source(SOURCE):
            self.known[row["show_id"]].add(row["ep_date"])
        self.seen_audio = set()
        yield scrapy.Request(ARCHIVE, self.parse)

    def parse(self, response):
        for (key, title, link), recordings in archive_groups(response, self.now).items():
            if key not in self.excluded:
                yield from self.accept_group(key, title, link, recordings)


class BlauShowsSpider(BlauArchiveSpider):
    name = "blau_shows"
    custom_settings = {**BLAU_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def accept_group(self, key, title, link, recordings):
        yield scrapy.Request(link, self.parse_programme, cb_kwargs={"key": key})

    def parse_programme(self, response, key):
        details = programme_info(response)
        if details is None:
            return
        title, description, image = details
        if show_key(title) != key or key in self.excluded:
            return
        yield ShowItem(
            showName=self.shows.get(key, {}).get("showName", title)[:250],
            source=SOURCE, img=image, desc=description, host=None,
            internal_link=response.url, ext_link=None, email=None, duration=None,
        )


class BlauEpisodesSpider(BlauArchiveSpider):
    name = "blau_episodes"
    custom_settings = {**BLAU_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def accept_group(self, key, title, link, recordings):
        show = self.shows.get(key)
        if show is None:
            return
        for ep_date, audio, published, source_title in recordings:
            if ep_date in self.known[show["id"]] or audio in self.seen_audio:
                continue
            self.seen_audio.add(audio)
            self.known[show["id"]].add(ep_date)
            yield mp3_range_request(audio, self.parse_audio, show_id=show["id"], ep_date=ep_date,
                                    recent=published > self.now - timedelta(hours=12), source_title=source_title)

    def parse_audio(self, response, show_id, ep_date, recent, source_title=None):
        size = mp3_range_size(response)
        if size is None:
            return
        if recent:
            # Do not publish a length while a newly recorded archive file is still changing.
            try:
                modified = parsedate_to_datetime(response.headers.get("Last-Modified", b"").decode())
            except (ValueError, TypeError, IndexError):
                return
            if modified.tzinfo is None or modified > self.now - timedelta(minutes=15):
                return
        yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url,
                          file_size=size, source_title=source_title)
