"""Frankfurt's radio x +7 replays, with descriptions from programme profiles."""
from collections import defaultdict
from datetime import datetime, timedelta, timezone
from email.utils import parsedate_to_datetime
import re
from urllib.parse import urlsplit
from zoneinfo import ZoneInfo

import scrapy
from radio_scrape.radio_scrape.archive_audio import mp3_range_request, mp3_range_size
from radio_scrape.radio_scrape.description_format import format_description, omit_radiox_email_notice
from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_key

SOURCE = "radiox"
BASE = "https://www.radiox.de"
ZONE = ZoneInfo("Europe/Berlin")
TORONTO = ZoneInfo("America/Toronto")
RADIOX_SETTINGS = {
    "USER_AGENT": "Compodio (https://www.compodio.com)",
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 2,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "COOKIES_ENABLED": False,
    "TELNETCONSOLE_ENABLED": False,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
}


def replay(response, now):
    programme = response.css('#component a[href^="/sendungen/"]::attr(href)').get(default="")
    if not re.fullmatch(r"/sendungen/[a-z0-9-]+", programme):
        return None
    audio = response.css("#component audio source::attr(src)").get(default="")
    parts = urlsplit(audio)
    match = re.fullmatch(r"/plus7/resources/recordings/rx-(\d{4}-\d{2}-\d{2}-\d{2})-[a-z0-9]+\.mp3", parts.path)
    if (parts.scheme not in {"http", "https"} or parts.netloc != "www.radiox.de"
            or not match or parts.query or parts.fragment):
        return None
    published = datetime.strptime(match[1], "%Y-%m-%d-%H").replace(tzinfo=ZONE)
    if (published.replace(fold=1).utcoffset() != published.utcoffset()
            or not now - timedelta(days=7) < published < now - timedelta(hours=3)):
        return None
    local = published.astimezone(TORONTO)
    if local.fold:
        return None
    # The same public recording path supports HTTPS without a redirect.
    return BASE + programme, local.replace(tzinfo=None), BASE + parts.path


def programme_info(response):
    title = response.css(".page-header").xpath("normalize-space(.)").get(default="")
    description = omit_radiox_email_notice(format_description(response.css('[itemprop="articleBody"]')))
    if not title or not description:
        return None
    return title, description


def programme_image(response):
    for src in response.css('[itemprop="articleBody"] img::attr(src)').getall():
        image = response.urljoin(src)
        parts = urlsplit(image)
        if (parts.scheme == "https" and parts.netloc == "www.radiox.de"
                and parts.path.startswith("/images/alle-sendungen/") and len(image) <= 200):
            return image
    return None


class RadioxArchiveSpider(scrapy.Spider):
    allowed_domains = ["www.radiox.de"]

    def start_requests(self):
        db = MySQL()
        self.now = datetime.now(timezone.utc)
        self.shows = {r["internal_link"]: r for r in db.get_shows_by_source(SOURCE)}
        self.excluded = {show_key(r["showName"]) for r in db.get_show_names_from_other_sources(SOURCE) if r["showName"]}
        self.known = defaultdict(set)
        for row in db.get_episode_dates_by_source(SOURCE):
            self.known[row["show_id"]].add(row["ep_date"])
        self.seen_profiles = set()
        self.seen_audio = set()
        yield scrapy.Request(BASE + "/plus7/ajax/plus7_content_all", self.parse)

    def parse(self, response):
        ids = set(re.findall(r"plus7_show_recording\(([0-9]+)\)", response.text))
        for identifier in sorted(ids, key=int):
            yield scrapy.Request(BASE + "/plus7/ajax/player/" + identifier, self.parse_player)

    def parse_player(self, response):
        recording = replay(response, self.now)
        if recording:
            yield from self.accept_recording(*recording)


class RadioxShowsSpider(RadioxArchiveSpider):
    name = "radiox_shows"
    custom_settings = {**RADIOX_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def accept_recording(self, profile, ep_date, audio):
        if profile not in self.seen_profiles:
            self.seen_profiles.add(profile)
            yield scrapy.Request(profile, self.parse_programme)

    def parse_programme(self, response):
        details = programme_info(response)
        if details is None or show_key(details[0]) in self.excluded:
            return
        title, description = details
        yield ShowItem(showName=self.shows.get(response.url, {}).get("showName", title)[:250],
                       source=SOURCE, img=programme_image(response), desc=description, internal_link=response.url,
                       host=None, ext_link=None, email=None, duration=None)


class RadioxEpisodesSpider(RadioxArchiveSpider):
    name = "radiox_episodes"
    custom_settings = {**RADIOX_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def accept_recording(self, profile, ep_date, audio):
        show = self.shows.get(profile)
        if show is None or show_key(show["showName"]) in self.excluded:
            return
        if ep_date in self.known[show["id"]] or audio in self.seen_audio:
            return
        self.known[show["id"]].add(ep_date)
        self.seen_audio.add(audio)
        yield mp3_range_request(audio, self.parse_audio, show_id=show["id"], ep_date=ep_date)

    def parse_audio(self, response, show_id, ep_date):
        size = mp3_range_size(response)
        try:
            modified = parsedate_to_datetime(response.headers.get("Last-Modified", b"").decode())
        except (ValueError, TypeError, IndexError):
            return
        if size is not None and modified.tzinfo is not None and modified < self.now - timedelta(minutes=15):
            yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url, file_size=size)
