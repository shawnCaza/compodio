from collections import defaultdict
from datetime import datetime, timedelta, timezone
import re
from urllib.parse import urlsplit
from zoneinfo import ZoneInfo

import scrapy

from radio_scrape.radio_scrape.description_format import format_description
from radio_scrape.radio_scrape.episode_rotation import episode_requests, invalid_archive
from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_duration, show_key


SOURCE = "cfro"
STATION = "coopradio.org"
AUDIO_HOST = "coopradio.net"
DIRECTORY = f"https://{STATION}/wp-json/wp/v2/show?per_page=100&orderby=id&order=asc&_fields=link&page="
CFRO_SETTINGS = {
    "USER_AGENT": "Compodio (https://www.compodio.com)",
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 2,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "COOKIES_ENABLED": False,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
    "TELNETCONSOLE_ENABLED": False,
}
VANCOUVER = ZoneInfo("America/Vancouver")
# B.C. stayed on UTC-7 after the March 2026 change. Older tzdata still falls back.
PERMANENT_PACIFIC_START = datetime(2026, 3, 8, 3)
PACIFIC_TIME = timezone(timedelta(hours=-7), "PCT")
TORONTO = ZoneInfo("America/Toronto")
SHOW_PATH = re.compile(r"/shows/[a-z0-9][a-z0-9-]*/")
CONTENT_RANGE = re.compile(rb"bytes 0-1/([0-9]+)")


def show_url(url):
    parts = urlsplit(url)
    if (parts.scheme, parts.netloc) == ("https", STATION) and SHOW_PATH.fullmatch(parts.path):
        return f"https://{STATION}{parts.path}"
    return None


def web_link(response, href, limit):
    if href:
        url = response.urljoin(href)
        if urlsplit(url).scheme in {"http", "https"} and len(url) <= limit:
            return url
    return None


def excluded_names(db):
    return {
        show_key(row["showName"])
        for row in db.get_show_names_from_other_sources(SOURCE)
        if row["showName"]
    }


def is_syndicated(response):
    return any(
        tag.strip().casefold() == "syndicated"
        for tag in response.css(".cfro-show-header__genres .cfro-genre-tag::text").getall()
    )


def show_description(response):
    return format_description(response.css(".cfro-show-about__card"))


def archive_recordings(response):
    seen_dates = set()
    for row in response.css("article.cfro-episode"):
        title = row.css(".cfro-episode__title").xpath("normalize-space(.)").get(default="")
        if "rebroadcast" in title.casefold():
            continue
        href = row.css('audio source[type="audio/mpeg"]::attr(src)').get()
        if not href or len(href) > 300:
            continue
        audio = urlsplit(href)
        if (audio.scheme, audio.netloc) != ("https", AUDIO_HOST) or not audio.path.lower().endswith(".mp3"):
            continue
        try:
            published = datetime.fromisoformat(row.css("time::attr(datetime)").get(default=""))
        except ValueError:
            continue
        if published.tzinfo is None:
            zone = PACIFIC_TIME if published >= PERMANENT_PACIFIC_START else VANCOUVER
            published = published.replace(tzinfo=zone)
            if published.utcoffset() != published.replace(fold=1).utcoffset():
                continue
        local_time = published.astimezone(TORONTO)
        # The database stores Toronto wall time and cannot distinguish the repeated hour.
        if local_time.fold:
            continue
        ep_date = local_time.replace(tzinfo=None)
        if ep_date not in seen_dates:
            seen_dates.add(ep_date)
            yield ep_date, href, title


class CfroShowsSpider(scrapy.Spider):
    name = "cfro_shows"
    allowed_domains = [STATION]
    custom_settings = {**CFRO_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def start_requests(self):
        self.excluded = excluded_names(MySQL())
        yield scrapy.Request(f"{DIRECTORY}1", self.parse_directory, cb_kwargs={"page": 1})

    def parse_directory(self, response, page):
        directory = response.json()
        if not isinstance(directory, list):
            self.logger.error("Unexpected CFRO show catalogue at %s", response.url)
            return
        for show in directory:
            url = show_url(show.get("link") or "")
            if url:
                yield scrapy.Request(url, self.parse)
        total_pages = int(response.headers.get("X-WP-TotalPages", b"1"))
        if page < total_pages:
            yield scrapy.Request(f"{DIRECTORY}{page + 1}", self.parse_directory, cb_kwargs={"page": page + 1})

    def parse(self, response):
        title = response.css("h1.cfro-show-header__title::text").get(default="").strip()
        if not title or show_key(title) in self.excluded or is_syndicated(response):
            return
        url = show_url(response.url)
        if not url or not next(archive_recordings(response), None):
            return
        host = response.xpath(
            'normalize-space(//*[contains(@class,"cfro-show-header__meta-item")'
            ' and starts-with(normalize-space(.),"Hosted by ")])'
        ).get(default="").removeprefix("Hosted by ")
        image = response.css(".cfro-show-header__image img")
        image_url = (image.attrib.get("data-src") or image.attrib.get("src")) if image else None
        website = response.css(".cfro-show-connect__item").xpath(
            './*[normalize-space(.)="Website"]/following-sibling::a[1]/@href'
        ).get()
        email = response.css('.cfro-show-connect a[href^="mailto:"]::attr(href)').get()
        durations = {
            show_duration(slot) for slot in response.css(".cfro-show-header__schedule-slot > span:first-child::text").getall()
        } - {0}
        yield ShowItem(
            showName=title[:250],
            source=SOURCE,
            img=web_link(response, image_url, 200),
            desc=show_description(response),
            host=host[:150] or None,
            internal_link=url,
            ext_link=web_link(response, website, 250),
            email=email.removeprefix("mailto:").partition("?")[0][:150] if email else None,
            duration=durations.pop() if len(durations) == 1 else 0,
        )


class CfroEpisodesSpider(scrapy.Spider):
    name = "cfro_episodes"
    allowed_domains = [STATION, AUDIO_HOST]
    custom_settings = {**CFRO_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def start_requests(self):
        db = MySQL()
        self.excluded = excluded_names(db)
        recorded = defaultdict(set)
        for episode in db.get_episode_dates_by_source(SOURCE):
            recorded[episode["show_id"]].add(episode["ep_date"])
        candidates = []
        for show in db.get_shows_by_source(SOURCE):
            url = show_url(show["internal_link"] or "")
            if url and show_key(show["showName"]) not in self.excluded:
                request = scrapy.Request(url, self.parse, cb_kwargs={
                    "show_id": show["id"], "recorded_dates": recorded[show["id"]],
                })
                candidates.append((show["id"], request))
        yield from episode_requests(self, SOURCE, candidates)

    def parse(self, response, show_id, recorded_dates):
        title = response.css("h1.cfro-show-header__title::text").get(default="").strip()
        if not title or show_key(title) in self.excluded or is_syndicated(response):
            if not title:
                invalid_archive(response)
            return
        for ep_date, audio_url, source_title in archive_recordings(response):
            if ep_date in recorded_dates:
                continue
            yield scrapy.Request(
                audio_url,
                headers={"Range": "bytes=0-1", "Accept-Encoding": "identity"},
                meta={"download_maxsize": 65536, "dont_redirect": True},
                callback=self.parse_audio,
                cb_kwargs={"show_id": show_id, "ep_date": ep_date, "source_title": source_title},
            )

    def parse_audio(self, response, show_id, ep_date, source_title):
        content_type = response.headers.get(b"Content-Type", b"").split(b";", 1)[0].strip().lower()
        size = CONTENT_RANGE.fullmatch(response.headers.get(b"Content-Range", b""))
        if response.status != 206 or content_type != b"audio/mpeg" or len(response.body) != 2 or not size:
            self.logger.warning("Invalid CFRO audio range response at %s", response.url)
            return
        file_size = int(size[1])
        if 2 <= file_size <= 2_147_483_647:
            yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url,
                              file_size=file_size, source_title=source_title)
