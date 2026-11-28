from collections import defaultdict
from datetime import datetime, time, timedelta
import re
from urllib.parse import urlencode, urlsplit
from zoneinfo import ZoneInfo

import scrapy

from radio_scrape.radio_scrape.archive_audio import mp3_range_request, mp3_range_size
from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_key


SOURCE = "kzsu"
STATION = "kzsu.stanford.edu"
PLAYLISTS = "zookeeper.stanford.edu"
SCHEDULE = f"https://{STATION}/api/shows/bydate/"
PLAYLIST_API = f"https://{PLAYLISTS}/api/v1/playlist"
SEGMENT = f"https://{STATION}/show-segment/"
PACIFIC = ZoneInfo("America/Los_Angeles")
TORONTO = ZoneInfo("America/Toronto")
ARCHIVE_DAYS = 14
RECORDING_SECONDS = 3600
LOGGER_SETTLE_SECONDS = 300
TIMESPAN = re.compile(r"([0-2][0-9])([0-5][0-9])-([0-2][0-9])([0-5][0-9])")
SKIP_NAMES = {"zootopia", "democracy-now", "bluegrass-country", "philosophy-talk"}
KZSU_SETTINGS = {
    "USER_AGENT": "Compodio (https://www.compodio.com)",
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 2,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "COOKIES_ENABLED": False,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
    "TELNETCONSOLE_ENABLED": False,
}


def schedule_by_hour(shows):
    scheduled = {}
    for show in shows:
        start = show.get("start_time") or ""
        if show.get("venue") == "kzsu-1" and re.fullmatch(r"(?:[01][0-9]|2[0-3])[0-5][0-9]", start):
            title = (show.get("title") or "").removeprefix("LIVE!!").strip()
            scheduled[(start, show_key(title))] = show
    return scheduled


def logged_recordings(rows, day, now):
    present = now.timestamp()
    cutoff = present - ARCHIVE_DAYS * 24 * 60 * 60
    dates = {value.isoformat(): value for value in (day - timedelta(days=1), day)}
    recordings = defaultdict(list)
    for row in rows:
        entry = row["attributes"]
        log_day = dates.get(entry.get("date"))
        if log_day is None:
            continue
        span = TIMESPAN.fullmatch(entry.get("time") or "")
        if not span:
            continue
        start_hour, start_minute, end_hour, end_minute = map(int, span.groups())
        if start_hour >= 24 or end_hour > 24 or (end_hour == 24 and end_minute):
            continue
        day_start = datetime.combine(log_day, time.min)
        start = day_start + timedelta(hours=start_hour, minutes=start_minute)
        end = day_start + timedelta(hours=end_hour, minutes=end_minute)
        if end < start:
            end += timedelta(days=1)
        hour = start.replace(minute=0)
        while hour < end and hour.date() <= day:
            hour_end = hour + timedelta(hours=1)
            local = hour.replace(tzinfo=PACIFIC)
            stamp = local.timestamp()
            if (
                hour.date() == day and cutoff < stamp <= present - RECORDING_SECONDS - LOGGER_SETTLE_SECONDS
                and local.utcoffset() == local.replace(fold=1).utcoffset()
            ):
                recordings[hour].append((row, start <= hour and hour_end <= end))
            hour = hour_end

    for hour, candidates in recordings.items():
        # The FM logger stores one file per hour, so conflicting logs cannot both be right.
        if len(candidates) != 1:
            continue
        row, full_hour = candidates[0]
        if not full_hour:
            continue
        entry = row["attributes"]
        title = (entry.get("name") or "").strip()
        key = show_key(title)
        if (
            not key or key in SKIP_NAMES or entry.get("rebroadcast") is not False
            or "syndicated" in title.casefold() or "rebroadcast" in title.casefold()
        ):
            continue
        toronto = hour.replace(tzinfo=PACIFIC).astimezone(TORONTO)
        if not toronto.fold:
            yield key, row, toronto.replace(tzinfo=None), f"{SEGMENT}?showtime={hour:%Y-%m-%dT%H%M}"


def playlist_request(day, callback, **cb_kwargs):
    query = urlencode({"filter[date]": day.isoformat()})
    return scrapy.Request(f"{PLAYLIST_API}?{query}", callback, cb_kwargs={"day": day, **cb_kwargs})


class KzsuArchiveSpider(scrapy.Spider):
    allowed_domains = [STATION, PLAYLISTS]

    def load_shows(self):
        db = MySQL()
        self.now = datetime.now(PACIFIC)
        self.shows = {show_key(row["showName"]): row for row in db.get_shows_by_source(SOURCE)}
        self.excluded = {
            show_key(row["showName"])
            for row in db.get_show_names_from_other_sources(SOURCE)
            if row["showName"]
        }
        return db

    def days(self):
        return (self.now.date() - timedelta(days=age) for age in range(ARCHIVE_DAYS + 1))


class KzsuShowsSpider(KzsuArchiveSpider):
    name = "kzsu_shows"
    custom_settings = {**KZSU_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def start_requests(self):
        self.load_shows()
        self.seen = set()
        for day in self.days():
            yield scrapy.Request(f"{SCHEDULE}{day.isoformat()}/", self.parse, cb_kwargs={"day": day})

    def parse(self, response, day):
        shows = response.json()["day"]["shows"]
        yield playlist_request(day, self.parse_playlists, scheduled=schedule_by_hour(shows))

    def parse_playlists(self, response, day, scheduled):
        for key, row, _, _ in logged_recordings(response.json()["data"], day, self.now):
            if key in self.excluded or key in self.seen:
                continue
            log = row["attributes"]
            details = scheduled.get((log["time"][:4], key), {}) if log["date"] == day.isoformat() else {}
            if "syndicat" in (details.get("show_type") or "").casefold():
                continue
            self.seen.add(key)
            website = details.get("website_url") or ""
            image = details.get("show_image_url") or ""
            image_parts = urlsplit(image)
            if (
                image_parts.scheme != "https" or len(image) > 200
                or not re.search(r"\.(?:jpg|jpeg|png|webp)$", image_parts.path, re.I)
                or re.search(r"placeholder|default|logo", image_parts.path, re.I)
            ):
                image = None
            description = details.get("long_description") or details.get("short_description") or ""
            title = self.shows.get(key, {}).get("showName") or log["name"].strip()
            yield ShowItem(
                showName=title[:250], source=SOURCE, img=image, desc=description[:4000],
                host=(log.get("airname") or "")[:150] or None, email=None,
                internal_link=f"https://{PLAYLISTS}/?action=viewListById&playlist={row['id']}",
                ext_link=website if website.startswith(("http://", "https://")) and len(website) <= 250 else None,
                duration=RECORDING_SECONDS,
            )


class KzsuEpisodesSpider(KzsuArchiveSpider):
    name = "kzsu_episodes"
    custom_settings = {**KZSU_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def start_requests(self):
        db = self.load_shows()
        self.known = defaultdict(set)
        for row in db.get_episode_dates_by_source(SOURCE):
            self.known[row["show_id"]].add(row["ep_date"])
        for day in self.days():
            yield playlist_request(day, self.parse)

    def parse(self, response, day):
        for key, _, ep_date, url in logged_recordings(response.json()["data"], day, self.now):
            show = self.shows.get(key)
            if show and key not in self.excluded and ep_date not in self.known[show["id"]]:
                show_id = show["id"]
                self.known[show_id].add(ep_date)
                yield mp3_range_request(url, self.parse_audio, show_id=show_id, ep_date=ep_date)

    def parse_audio(self, response, show_id, ep_date):
        file_size = mp3_range_size(response)
        if file_size is not None:
            yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url, file_size=file_size)
