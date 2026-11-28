from collections import defaultdict
from datetime import datetime, timedelta
import re
from urllib.parse import quote, unquote, urlencode
from zoneinfo import ZoneInfo

import scrapy

from radio_scrape.radio_scrape.archive_audio import mp3_range_request, mp3_range_size
from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_key


SOURCE = "wcbn"
ARCHIVE_HOST = "floyd.wcbn.org"
ARCHIVE_URL = f"https://{ARCHIVE_HOST}/listen/index.html"
SCHEDULE_ORIGIN = "https://spinitron.com"
SCHEDULE_FEED = f"{SCHEDULE_ORIGIN}/WCBN/calendar-feed"
SCHEDULED_SHOW = re.compile(r"/WCBN/show/[0-9]+/[a-zA-Z0-9-]+")
RECORDING = re.compile(r"wcbn-(?P<label>.+)-(?P<start>\d{4}-\d{2}-\d{2}-\d{4})\.mp3")
LOCAL_TIME = ZoneInfo("America/Detroit")
ARCHIVE_SECONDS = 14 * 24 * 60 * 60
RECORDING_SECONDS = 60 * 60
WCBN_SETTINGS = {
    "USER_AGENT": "Compodio (https://www.compodio.com)",
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 2,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "COOKIES_ENABLED": False,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
    "TELNETCONSOLE_ENABLED": False,
}


def archive_recordings(response, now):
    present = now.timestamp()
    seen = set()
    for href in response.css("audio#mejs source::attr(src)").getall():
        filename = unquote(href)
        match = RECORDING.fullmatch(filename)
        if not match or any(char in filename for char in "/\\\r\n?#"):
            continue
        title, separator, host = match["label"].rpartition("_with_")
        if not separator or "_with_WCBN_Sports_and_" in match["label"]:
            # Some hourly files contain both the sports report and another show.
            continue
        title = " ".join(title.replace("_", " ").split())
        key = show_key(title)
        if not key or key == "overnight-service" or "rebroadcast" in key:
            continue
        try:
            start = datetime.strptime(match["start"], "%Y-%m-%d-%H%M").replace(tzinfo=LOCAL_TIME)
        except ValueError:
            continue
        # The filenames carry wall time only, so skip ambiguous and nonexistent hours.
        if start.utcoffset() != start.replace(fold=1).utcoffset():
            continue
        if not present - ARCHIVE_SECONDS < start.timestamp() <= present:
            continue
        ep_date = start.replace(tzinfo=None)
        audio = f"https://{ARCHIVE_HOST}/listen/{quote(filename, safe='')}"
        if (key, ep_date) not in seen and len(audio) <= 300:
            seen.add((key, ep_date))
            yield key, title, host.replace("_", " ").strip(), ep_date, audio


def excluded_names(db):
    return {
        show_key(show["showName"])
        for show in db.get_show_names_from_other_sources(SOURCE)
        if show["showName"]
    }


class WcbnShowsSpider(scrapy.Spider):
    name = "wcbn_shows"
    allowed_domains = [ARCHIVE_HOST, "spinitron.com"]
    start_urls = [ARCHIVE_URL]
    custom_settings = {
        **WCBN_SETTINGS,
        # The Spinitron calendar and robots.txt each need to respect its 10-second delay.
        "DOWNLOAD_DELAY": 10,
        "ITEM_PIPELINES": show_pipelines(),
    }

    def parse(self, response):
        db = MySQL()
        excluded = excluded_names(db)
        existing = {show_key(row["showName"]): row for row in db.get_shows_by_source(SOURCE)}
        now = datetime.now(LOCAL_TIME)
        shows = {}
        for key, title, host, _, _ in archive_recordings(response, now):
            if key in excluded:
                continue
            if key not in shows:
                shows[key] = (title, set())
            if host:
                shows[key][1].add(host)
        if not shows:
            self.logger.warning("No eligible WCBN recordings in the archive")
            return
        dates = urlencode({
            "timeslot": 30,
            "start": now.date() - timedelta(days=14),
            "end": now.date() + timedelta(days=7),
        })
        yield scrapy.Request(
            f"{SCHEDULE_FEED}?{dates}",
            callback=self.parse_schedule,
            errback=self.schedule_failed,
            cb_kwargs={"shows": shows, "existing": existing},
        )

    def parse_schedule(self, response, shows, existing):
        try:
            events = response.json()
        except ValueError:
            events = None
        if not isinstance(events, list):
            self.logger.warning("Invalid WCBN program calendar at %s", response.url)
            events = []
        yield from self.show_items(shows, existing, events)

    def schedule_failed(self, failure):
        self.logger.warning("Unable to read WCBN program calendar: %s", failure.value)
        yield from self.show_items(**failure.request.cb_kwargs, events=[])

    def show_items(self, shows, existing, events):
        schedule = {}
        robots = set()
        for event in events:
            title = event.get("title") or ""
            key = show_key(title)
            path = event.get("url") or ""
            if (event.get("data") or {}).get("category") == "Robot":
                robots.add(key)
                continue
            if key not in schedule or SCHEDULED_SHOW.fullmatch(path):
                schedule[key] = event
        for key, (title, hosts) in shows.items():
            if key in robots and key not in schedule:
                continue
            current = existing.get(key, {})
            match = schedule.get(key, {})
            path = match.get("url") or ""
            official_show = SCHEDULED_SHOW.fullmatch(path)
            host = match.get("text") if official_show else None
            yield ShowItem(
                showName=current.get("showName", match.get("title") or title)[:250],
                img=current.get("img"),
                source=SOURCE,
                desc=current.get("desc") or "",
                host=(host or (next(iter(hosts)) if len(hosts) == 1 else ""))[:150] or None,
                internal_link=f"{SCHEDULE_ORIGIN}{path}" if official_show else current.get("internal_link") or ARCHIVE_URL,
                ext_link=current.get("ext_link"),
                email=current.get("email"),
                duration=RECORDING_SECONDS,
            )


class WcbnEpisodesSpider(scrapy.Spider):
    name = "wcbn_episodes"
    allowed_domains = [ARCHIVE_HOST]
    start_urls = [ARCHIVE_URL]
    custom_settings = {**WCBN_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def parse(self, response):
        db = MySQL()
        excluded = excluded_names(db)
        shows = {show_key(row["showName"]): row["id"] for row in db.get_shows_by_source(SOURCE)}
        known = {
            (row["show_id"], row["ep_date"]) for row in db.get_episode_dates_by_source(SOURCE)
        }
        now = datetime.now(LOCAL_TIME)
        for key, _, _, ep_date, audio in archive_recordings(response, now):
            show_id = shows.get(key)
            if show_id is None or key in excluded or (show_id, ep_date) in known:
                continue
            yield mp3_range_request(audio, self.parse_audio, show_id=show_id, ep_date=ep_date)

    def parse_audio(self, response, show_id, ep_date):
        file_size = mp3_range_size(response)
        if file_size is not None:
            yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url, file_size=file_size)
