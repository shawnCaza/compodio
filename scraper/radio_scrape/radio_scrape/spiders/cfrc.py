from collections import defaultdict
from datetime import datetime, timedelta
import json
import re
from urllib.parse import urlsplit
from zoneinfo import ZoneInfo

import scrapy

from radio_scrape.radio_scrape.archive_audio import mp3_range_request, mp3_range_size
from radio_scrape.radio_scrape.description_format import format_description
from radio_scrape.radio_scrape.episode_rotation import episode_requests, invalid_archive
from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_key


SOURCE = "cfrc"
STATION = "radio.cfrc.ca"
AUDIO_HOST = "audio.cfrc.ca"
ORIGIN = f"https://{STATION}"
PROGRAMS = f"{ORIGIN}/programs"
PROGRAM_PATH = re.compile(r"/programs/[1-9][0-9]*")
FILE_PATH = re.compile(r"/archives/(\d{4}-\d{2}-\d{2}-[0-9]{2})\.mp3")
AIRTIME = re.compile(r"([a-z]+),\s+(\d{1,2}:\d{2}\s*[ap]m)\s+for\s+(\d+)\s+minutes?\.", re.I)
START_LABEL = re.compile(r"([a-z]+\s+\d{1,2}\s+\d{4})\s+at\s+(\d{1,2}:\d{2}\s*[ap]m)", re.I)
PART_LABEL = re.compile(r"([a-z]+\s+\d{1,2}\s+\d{4})\s+Hour\s+(\d+)", re.I)
TORONTO = ZoneInfo("America/Toronto")
ARCHIVE_SECONDS = 42 * 24 * 60 * 60
RECORDING_SECONDS = 60 * 60
LOGGER_SETTLE_SECONDS = 5 * 60
CFRC_SETTINGS = {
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
    if (parts.scheme, parts.netloc) == ("https", STATION) and PROGRAM_PATH.fullmatch(parts.path):
        return f"{ORIGIN}{parts.path}"
    return None


def directory_urls(response):
    for action in dict.fromkeys(response.css("td[phx-click]::attr(phx-click)").getall()):
        try:
            command, = json.loads(action)
            method, params = command
            url = show_url(response.urljoin(params.get("href", "")))
        except (ValueError, TypeError, AttributeError):
            continue
        if method == "navigate" and url:
            yield url


def program_hours(response):
    times = response.xpath(
        '//*[self::h3 and normalize-space(.)="Timeslot(s)"]'
        '/following-sibling::p[preceding-sibling::h3[1][normalize-space(.)="Timeslot(s)"]]'
    )
    slots = {}
    for time in times:
        label = time.xpath("normalize-space(.)").get(default="")
        slot = AIRTIME.fullmatch(label)
        if not slot:
            continue
        try:
            start = datetime.strptime(" ".join(slot[2].split()).lower(), "%I:%M %p").time()
        except ValueError:
            continue
        minutes = int(slot[3])
        if start.minute == 0 and minutes >= 60 and minutes % 60 == 0:
            slots[(slot[1].lower(), start)] = minutes // 60
    return slots


def archive_recordings(response, now):
    slots = program_hours(response)
    present = now.timestamp()
    start = None
    date_label = None
    hours = 0
    seen = set()
    for row in response.css("#programArchivesContainer .audio-wrapper"):
        label = " ".join(" ".join(row.xpath("./text()").getall()).split())
        start_match = START_LABEL.fullmatch(label)
        part_match = PART_LABEL.fullmatch(label)
        if start_match:
            date_label = start_match[1]
            try:
                start = datetime.strptime(f"{start_match[1]} {start_match[2]}", "%B %d %Y %I:%M %p")
            except ValueError:
                start = None
                continue
            hours = slots.get((start.strftime("%A").lower(), start.time()), 0)
            number = 1
        elif start is not None and part_match and part_match[1] == date_label:
            number = int(part_match[2])
        else:
            start = None
            continue
        if not 1 <= number <= hours:
            continue
        href = row.css('audio source[type="audio/mpeg"]::attr(src)').get(default="")
        parts = urlsplit(href)
        expected = start + timedelta(hours=number - 1)
        filename = FILE_PATH.fullmatch(parts.path)
        if (
            (parts.scheme, parts.netloc) != ("https", AUDIO_HOST) or parts.query or parts.fragment
            or not filename or filename[1] != expected.strftime("%Y-%m-%d-%H")
        ):
            continue
        airtime = expected.replace(tzinfo=TORONTO)
        if airtime.utcoffset() != airtime.replace(fold=1).utcoffset():
            continue
        started = airtime.timestamp()
        if (
            present - ARCHIVE_SECONDS < started <= present - RECORDING_SECONDS - LOGGER_SETTLE_SECONDS
            and expected not in seen
        ):
            seen.add(expected)
            yield expected, href


def local_title(response):
    title = response.xpath("normalize-space((//h1)[1])").get(default="")
    words = title.casefold()
    if title and not any(label in words for label in ("(syndicated", "(hidden)", "rebroadcast", "radio roulette")):
        return title
    return None


def excluded_names(db):
    return {
        show_key(row["showName"])
        for row in db.get_show_names_from_other_sources(SOURCE)
        if row["showName"]
    }


class CfrcShowsSpider(scrapy.Spider):
    name = "cfrc_shows"
    allowed_domains = [STATION]
    start_urls = [PROGRAMS]
    custom_settings = {**CFRC_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def parse(self, response):
        db = MySQL()
        self.excluded = excluded_names(db)
        self.existing = {
            show_url(row["internal_link"] or ""): row for row in db.get_shows_by_source(SOURCE)
        }
        self.now = datetime.now(TORONTO)
        urls = list(directory_urls(response))
        if not urls:
            self.logger.warning("No CFRC programs found in the station directory")
        for url in urls:
            yield scrapy.Request(url, self.parse_show)

    def parse_show(self, response):
        url = show_url(response.url)
        title = local_title(response)
        if not url or not title or show_key(title) in self.excluded:
            return
        if not next(archive_recordings(response, self.now), None):
            return
        image = response.css("#program-image::attr(src)").get()
        if image:
            image = response.urljoin(image)
            image_parts = urlsplit(image)
            if (
                (image_parts.scheme, image_parts.netloc) != ("https", STATION)
                or not image_parts.path.startswith(urlsplit(url).path + "/images/")
            ):
                image = None
        paragraphs = response.css(".show-description").xpath(
            ".//*[self::p or self::li][not(ancestor::p or ancestor::li)]"
        )
        description = format_description(paragraphs)
        website = response.xpath(
            '//a[normalize-space(.)="Website" and starts-with(@href,"http")]/@href'
        ).get()
        yield ShowItem(
            showName=self.existing.get(url, {}).get("showName", title)[:250],
            source=SOURCE, img=image, desc=description, host=None, internal_link=url,
            ext_link=website if website and len(website) <= 250 else None, email=None, duration=3600,
        )


class CfrcEpisodesSpider(scrapy.Spider):
    name = "cfrc_episodes"
    allowed_domains = [STATION, AUDIO_HOST]
    custom_settings = {**CFRC_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def start_requests(self):
        db = MySQL()
        self.now = datetime.now(TORONTO)
        self.excluded = excluded_names(db)
        known = defaultdict(set)
        for row in db.get_episode_dates_by_source(SOURCE):
            known[row["show_id"]].add(row["ep_date"])
        candidates = []
        for show in db.get_shows_by_source(SOURCE):
            url = show_url(show["internal_link"] or "")
            if url and show_key(show["showName"]) not in self.excluded:
                request = scrapy.Request(url, self.parse, cb_kwargs={
                    "show_id": show["id"], "known_dates": known[show["id"]],
                })
                candidates.append((show["id"], request))
        yield from episode_requests(self, SOURCE, candidates)

    def parse(self, response, show_id, known_dates):
        title = local_title(response)
        if not title or show_key(title) in self.excluded:
            if not title:
                invalid_archive(response)
            return
        for ep_date, url in archive_recordings(response, self.now):
            if ep_date not in known_dates:
                yield mp3_range_request(url, self.parse_audio, show_id=show_id, ep_date=ep_date)

    def parse_audio(self, response, show_id, ep_date):
        file_size = mp3_range_size(response)
        if file_size is not None:
            yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url, file_size=file_size)
