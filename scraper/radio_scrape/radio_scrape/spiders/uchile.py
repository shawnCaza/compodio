from collections import defaultdict
from datetime import datetime, timedelta
import re
from urllib.parse import urlsplit
from zoneinfo import ZoneInfo

import scrapy
from w3lib.url import safe_url_string

from radio_scrape.radio_scrape.archive_audio import mp3_range_request, mp3_range_size
from radio_scrape.radio_scrape.description_format import format_description
from radio_scrape.radio_scrape.episode_rotation import episode_requests
from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_key


SOURCE = "uchile"
STATION = "radio.uchile.cl"
ARCHIVE = f"https://{STATION}/vuelve-a-escuchar/"
AUDIO_HOST = "uchile-media-storage.nyc3.digitaloceanspaces.com"
SHOW_PATH = re.compile(r"/vuelve-a-escuchar/[a-z0-9]+(?:-[a-z0-9]+)*/")
CHAPTER_DATE = re.compile(r"\w+ (\d{1,2}) (\w+) (\d{4})(?: · \d{1,2}:\d{2} hrs)?", re.I)
MONTHS = {
    month: index for index, month in enumerate(
        ("enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto",
         "septiembre", "octubre", "noviembre", "diciembre"), 1
    )
}
SANTIAGO = ZoneInfo("America/Santiago")
UC_SETTINGS = {
    "USER_AGENT": "Compodio (https://www.compodio.com)",
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 2,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "COOKIES_ENABLED": False,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
    "TELNETCONSOLE_ENABLED": False,
}


def show_url(value):
    parts = urlsplit(value)
    if (parts.scheme, parts.netloc) == ("https", STATION) and SHOW_PATH.fullmatch(parts.path):
        return f"https://{STATION}{parts.path}"
    return None


def chapter_recordings(response):
    for row in response.css(".vae-chapter-item"):
        label = row.css(".vae-chapter-date").xpath("normalize-space(.)").get(default="")
        date = CHAPTER_DATE.fullmatch(label)
        if not date:
            continue
        try:
            # The catalogue consistently supplies a broadcast date. Preserve it in RSS.
            ep_date = datetime(int(date[3]), MONTHS[date[2].casefold()], int(date[1]))
        except (ValueError, KeyError):
            continue
        src = row.css('audio source[type="audio/mpeg"]::attr(src)').get(default="")
        parts = urlsplit(src)
        if (
            (parts.scheme, parts.netloc) == ("https", AUDIO_HOST)
            and parts.path.startswith("/wp-content/uploads/")
            and parts.path.casefold().endswith(".mp3")
            and not (parts.query or parts.fragment)
        ):
            url = safe_url_string(src)
            if len(url) <= 300:
                yield ep_date, url


def excluded_names(db):
    return {
        show_key(row["showName"])
        for row in db.get_show_names_from_other_sources(SOURCE)
        if row["showName"]
    }


class UchileShowsSpider(scrapy.Spider):
    name = "uchile_shows"
    start_urls = [ARCHIVE]
    allowed_domains = [STATION]
    custom_settings = {**UC_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def parse(self, response):
        db = MySQL()
        self.excluded = excluded_names(db)
        self.existing = {row["internal_link"]: row["showName"] for row in db.get_shows_by_source(SOURCE)}
        self.today = datetime.now(SANTIAGO).date()
        for card in response.css(".vae-grid .vae-card"):
            link = card.css(".vae-card-title a[href]::attr(href)").get()
            url = show_url(response.urljoin(link)) if link else None
            if url:
                description = card.css(".vae-card-desc")
                text = " ".join(description.xpath(".//text()").getall()).strip()
                if len(text) <= 250 and re.fullmatch(r"https?://[^\s]+", text):
                    rendered = text
                else:
                    rendered = format_description(description)
                yield scrapy.Request(url, self.parse_show, cb_kwargs={"description": rendered})

    def parse_show(self, response, description):
        url = show_url(response.url)
        title = response.css(".vae-programa-text h1").xpath("normalize-space(.)").get()
        if not url or not title or show_key(title) in self.excluded or "sindicado" in title.casefold():
            return
        recent_dates = {
            ep_date.date() for ep_date, _ in chapter_recordings(response)
            if self.today - timedelta(days=90) <= ep_date.date() <= self.today
        }
        if url not in self.existing and (
            len(recent_dates) < 2 or max(recent_dates) < self.today - timedelta(days=45)
        ):
            return
        image_path = response.css("img.vae-programa-image::attr(src)").get()
        image = response.urljoin(image_path) if image_path else None
        if image and (
            urlsplit(image).scheme != "https" or len(image) > 200
            or re.search(r"placeholder|default|(?:^|[/_-])logo(?:[_.-]|$)", urlsplit(image).path, re.I)
        ):
            image = None
        ext_link = description if description.startswith(("http://", "https://")) and len(description) <= 250 else None
        yield ShowItem(
            showName=self.existing.get(url, title)[:250], source=SOURCE, img=image,
            desc="" if ext_link else description, host=None, email=None,
            internal_link=url, ext_link=ext_link, duration=0,
        )


class UchileEpisodesSpider(scrapy.Spider):
    name = "uchile_episodes"
    allowed_domains = [STATION, AUDIO_HOST]
    custom_settings = {**UC_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def start_requests(self):
        db = MySQL()
        self.today = datetime.now(SANTIAGO).date()
        self.cutoff = self.today - timedelta(days=180)
        excluded = excluded_names(db)
        self.known = defaultdict(set)
        for row in db.get_episode_dates_by_source(SOURCE):
            self.known[row["show_id"]].add(row["ep_date"])
        candidates = []
        for show in db.get_shows_by_source(SOURCE):
            url = show_url(show["internal_link"] or "")
            if url and show_key(show["showName"]) not in excluded:
                request = scrapy.Request(url, self.parse, cb_kwargs={"show_id": show["id"], "page": 1})
                candidates.append((show["id"], request))
        yield from episode_requests(self, SOURCE, candidates)

    def parse(self, response, show_id, page):
        recordings = [
            (ep_date, url) for ep_date, url in chapter_recordings(response)
            if self.cutoff <= ep_date.date() <= self.today
        ]
        for ep_date, url in recordings:
            if ep_date not in self.known[show_id]:
                self.known[show_id].add(ep_date)
                yield mp3_range_request(url, self.parse_audio, show_id=show_id, ep_date=ep_date)

        next_page = response.css(".vae-pagination a.next::attr(href)").get()
        if recordings and next_page:
            next_url = response.urljoin(next_page)
            if show_url(next_url) == show_url(response.url) and urlsplit(next_url).query == f"paged={page + 1}":
                yield scrapy.Request(next_url, self.parse, cb_kwargs={"show_id": show_id, "page": page + 1})

    def parse_audio(self, response, show_id, ep_date):
        file_size = mp3_range_size(response)
        if file_size is not None:
            yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url, file_size=file_size)
