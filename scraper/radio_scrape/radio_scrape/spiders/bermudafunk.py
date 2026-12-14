"""Bermudafunk's seven-day archive of dated hourly recordings."""
from collections import defaultdict
from datetime import datetime, timedelta, timezone
import re
from urllib.parse import urlsplit
from zoneinfo import ZoneInfo

import scrapy

from radio_scrape.radio_scrape.archive_audio import mp3_range_request, mp3_range_size
from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_key

SOURCE = "bermudafunk"
BASE = "https://bermudafunk.org"
ZONE = ZoneInfo("Europe/Berlin")
TORONTO = ZoneInfo("America/Toronto")
BERMUDAFUNK_SETTINGS = {
    "USER_AGENT": "Compodio (https://www.compodio.com)",
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 2,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "COOKIES_ENABLED": False,
    "TELNETCONSOLE_ENABLED": False,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
}
# Shared news, programmes produced at other stations, automation, and rotating open slots.
SKIP = {"sonar", "mrs-pepsteins-welt", "xpuk", "bermuda-music", "frei-raum-sonntag", "frei-raum-samstag"}


def archive_groups(response, now):
    groups = defaultdict(list)
    for entry in response.css(".singlesendung"):
        link = entry.css("h3 a::attr(href)").get(default="")
        title = entry.css("h3 a").xpath("normalize-space(.)").get(default="")
        if (not re.fullmatch(re.escape(BASE) + r"/hoeren/sendungen/[a-z0-9-]+", link)
                or not title or show_key(title) in SKIP):
            continue
        audio = entry.css("audio::attr(src)").get(default="")
        parts = urlsplit(audio)
        match = re.fullmatch(r"/fileadmin/mp3_uploads/(\d{4}-\d{2}-\d{2})_(\d{2})\.mp3", parts.path)
        if (parts.scheme, parts.netloc) != ("https", "bermudafunk.org") or not match or parts.query or parts.fragment:
            continue
        try:
            published = datetime.strptime(match[1] + match[2], "%Y-%m-%d%H").replace(tzinfo=ZONE)
        except ValueError:
            continue
        if (published.replace(fold=1).utcoffset() != published.utcoffset()
                or not now - timedelta(days=7) < published < now - timedelta(minutes=65)):
            continue
        local = published.astimezone(TORONTO)
        if not local.fold:
            groups[(link, title)].append((local.replace(tzinfo=None), audio))
    return groups


def programme_info(response):
    title = response.css("main h1").xpath("normalize-space(.)").get(default="")
    # The profile publishes its recurring description beside h1 for search/no-JS readers.
    description = response.css("main h1").xpath("following-sibling::div[1]/p").getall()
    if not title or show_key(title) in SKIP or not description:
        return None
    return title, "\n".join(description)[:4000]


class BermudafunkArchiveSpider(scrapy.Spider):
    allowed_domains = ["bermudafunk.org"]

    def start_requests(self):
        db = MySQL()
        self.now = datetime.now(timezone.utc)
        self.shows = {r["internal_link"]: r for r in db.get_shows_by_source(SOURCE)}
        self.excluded = {show_key(r["showName"]) for r in db.get_show_names_from_other_sources(SOURCE) if r["showName"]}
        self.known = defaultdict(set)
        for row in db.get_episode_dates_by_source(SOURCE):
            self.known[row["show_id"]].add(row["ep_date"])
        self.seen_audio = set()
        yield scrapy.Request(BASE + "/_webcal/webcal_mediathek.php", self.parse)

    def parse(self, response):
        for (profile, title), recordings in archive_groups(response, self.now).items():
            if show_key(title) not in self.excluded:
                yield from self.accept_group(profile, title, recordings)


class BermudafunkShowsSpider(BermudafunkArchiveSpider):
    name = "bermudafunk_shows"
    custom_settings = {**BERMUDAFUNK_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def accept_group(self, profile, title, recordings):
        yield scrapy.Request(profile, self.parse_programme)

    def parse_programme(self, response):
        details = programme_info(response)
        if details is None or show_key(details[0]) in self.excluded:
            return
        title, description = details
        yield ShowItem(showName=self.shows.get(response.url, {}).get("showName", title)[:250],
                       source=SOURCE, img=None, desc=description, internal_link=response.url,
                       host=None, ext_link=None, email=None, duration=None)


class BermudafunkEpisodesSpider(BermudafunkArchiveSpider):
    name = "bermudafunk_episodes"
    custom_settings = {**BERMUDAFUNK_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def accept_group(self, profile, title, recordings):
        show = self.shows.get(profile)
        if show is None:
            return
        for ep_date, audio in recordings:
            if ep_date in self.known[show["id"]] or audio in self.seen_audio:
                continue
            self.known[show["id"]].add(ep_date)
            self.seen_audio.add(audio)
            yield mp3_range_request(audio, self.parse_audio, show_id=show["id"], ep_date=ep_date)

    def parse_audio(self, response, show_id, ep_date):
        size = mp3_range_size(response)
        if size is not None:
            yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url, file_size=size)
