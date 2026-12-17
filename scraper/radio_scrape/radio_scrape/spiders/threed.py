"""Three D Radio's public programme catalogue and dated full-show recordings."""
from collections import defaultdict
from datetime import datetime, timedelta
from html import escape, unescape
import json
import re
from urllib.parse import urlsplit
from zoneinfo import ZoneInfo

import scrapy
from w3lib.html import remove_tags
from w3lib.url import safe_url_string

from radio_scrape.radio_scrape.archive_audio import mp3_range_request, mp3_range_size
from radio_scrape.radio_scrape.episode_rotation import episode_requests, invalid_archive
from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_key

SOURCE = "threed"
STATION = "threedradio.com"
BASE = f"https://{STATION}"
CATALOGUE = f"{BASE}/wp-json/wp/v2/program"
EPISODE = f"{BASE}/wp-json/radio-logic/v1/episode?id="
AUDIO_HOST = "threedradio-ondemand-files.sfo3.cdn.digitaloceanspaces.com"
ADELAIDE = ZoneInfo("Australia/Adelaide")
TORONTO = ZoneInfo("America/Toronto")
ARCHIVE_DAYS = 28
THREED_SETTINGS = {
    "USER_AGENT": "Compodio (https://www.compodio.com)",
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 2,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "COOKIES_ENABLED": False,
    "TELNETCONSOLE_ENABLED": False,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
}


def programme(row):
    title = unescape(remove_tags(row.get("name") or "")).strip()
    fields = row.get("acf") or {}
    schedules = fields.get("shows_schedule") or []
    slug = row.get("slug") or ""
    if not title or not schedules or not re.fullmatch(r"[a-z0-9%-]+", slug):
        return None
    image = fields.get("program_featured_image") or {}
    image = image.get("url") if isinstance(image, dict) else None
    if image:
        parts = urlsplit(image)
        if ((parts.scheme, parts.netloc) != ("https", STATION)
                or not parts.path.startswith("/wp-content/uploads/") or len(image) > 200
                or re.search(r"placeholder|presenter-image|default|logo|generic", parts.path, re.I)):
            image = None
    description = fields.get("show_description") or ""
    if not unescape(remove_tags(description)).replace("\xa0", " ").strip():
        description = "<br>".join(escape((fields.get("show_excerpt") or "").strip()).splitlines())
    hosts = ", ".join(unescape(h.get("post_title") or "").strip() for h in fields.get("hosted_by") or [])
    return {
        "title": title, "key": show_key(title), "schedules": schedules,
        "link": f"{BASE}/program/{slug}/", "image": image,
        "description": description[:4000],
        "host": hosts[:150] or None,
    }


def airtime(day, schedules):
    spans = set()
    for row in schedules:
        if row.get("week_of_the_day") != day.strftime("%A"):
            continue
        try:
            start, end = (datetime.strptime(row[k].upper(), "%I:%M %p").time()
                          for k in ("start_time", "end_time"))
        except (KeyError, TypeError, ValueError, AttributeError):
            continue
        spans.add((start, end))
    # A date alone cannot distinguish differing odd/even-week airtimes.
    if len(spans) != 1:
        return None
    start_time, end_time = spans.pop()
    start = datetime.combine(day, start_time, ADELAIDE)
    end = datetime.combine(day, end_time, ADELAIDE)
    if end <= start:
        end += timedelta(days=1)
    if start.utcoffset() != start.replace(fold=1).utcoffset():
        return None
    return start, end


def recording(row, schedules, now):
    try:
        day = datetime.strptime(row["date"], "%Y-%m-%d").date()
    except (KeyError, TypeError, ValueError):
        return None
    times = airtime(day, schedules)
    if times is None:
        return None
    start, end = times
    if not now - timedelta(days=ARCHIVE_DAYS) < start or end > now - timedelta(minutes=5):
        return None
    audio = row.get("recording_url") or ""
    parts = urlsplit(audio)
    prefix = f"/{day.isoformat()}-{day:%a}/"
    if (row.get("has_recording") is not True or (parts.scheme, parts.netloc) != ("https", AUDIO_HOST)
            or not parts.path.startswith(prefix) or not parts.path.lower().endswith(".mp3")
            or parts.query or parts.fragment):
        return None
    audio = safe_url_string(audio)
    size = row.get("recording_size")
    if len(audio) > 300 or type(size) is not int or not 2 <= size <= 2_147_483_647:
        return None
    local = start.astimezone(TORONTO)
    if local.fold:
        return None
    return local.replace(tzinfo=None), audio, size, int(end.timestamp() - start.timestamp())


class ThreedArchiveSpider(scrapy.Spider):
    allowed_domains = [STATION, AUDIO_HOST]

    def start_requests(self):
        db = MySQL()
        self.now = datetime.now(ADELAIDE)
        self.shows = {show_key(r["showName"]): r for r in db.get_shows_by_source(SOURCE)}
        self.excluded = {show_key(r["showName"]) for r in db.get_show_names_from_other_sources(SOURCE) if r["showName"]}
        self.known = defaultdict(set)
        for row in db.get_episode_dates_by_source(SOURCE):
            self.known[row["show_id"]].add(row["ep_date"])
        self.seen_programmes = set()
        self.seen_audio = set()
        self.episode_candidates = []
        yield scrapy.Request(f"{CATALOGUE}?per_page=100&page=1", self.parse_catalogue, cb_kwargs={"page": 1})

    def parse_catalogue(self, response, page):
        for row in response.json():
            details = programme(row)
            if not details or details["key"] in self.excluded or details["key"] in self.seen_programmes:
                continue
            self.seen_programmes.add(details["key"])
            request = scrapy.Request(details["link"], self.parse_programme, cb_kwargs={"details": details})
            if isinstance(self, ThreedEpisodesSpider):
                if show := self.shows.get(details["key"]):
                    self.episode_candidates.append((show["id"], request))
            else:
                yield request
        total = int(response.headers.get("X-WP-TotalPages", b"1"))
        if page < total:
            yield scrapy.Request(f"{CATALOGUE}?per_page=100&page={page + 1}", self.parse_catalogue, cb_kwargs={"page": page + 1})
        elif isinstance(self, ThreedEpisodesSpider):
            yield from episode_requests(self, SOURCE, self.episode_candidates)


class ThreedShowsSpider(ThreedArchiveSpider):
    name = "threed_shows"
    custom_settings = {**THREED_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def parse_programme(self, response, details):
        raw = response.css("[data-loaded-episodes]::attr(data-loaded-episodes)").get()
        if not raw:
            return
        episodes = json.loads(raw)
        recent = [candidate for row in episodes if (candidate := recording(row, details["schedules"], self.now))]
        if not recent:
            return
        durations = {candidate[3] for candidate in recent}
        yield ShowItem(
            showName=self.shows.get(details["key"], {}).get("showName", details["title"])[:250],
            source=SOURCE, img=details["image"], desc=details["description"], host=details["host"],
            internal_link=details["link"], ext_link=None, email=None,
            duration=durations.pop() if len(durations) == 1 else 0,
        )


class ThreedEpisodesSpider(ThreedArchiveSpider):
    name = "threed_episodes"
    custom_settings = {**THREED_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def parse_programme(self, response, details):
        raw = response.css("[data-loaded-episodes]::attr(data-loaded-episodes)").get()
        index = response.css("[data-episode-index]::attr(data-episode-index)").get()
        if not raw or not index:
            invalid_archive(response)
            return
        loaded = json.loads(raw)
        loaded_ids = {row["id"] for row in loaded}
        for row in loaded:
            yield from self.accept_episode(row, details)
        for row in json.loads(index):
            try:
                day = datetime.strptime(row["date"], "%Y-%m-%d").date()
            except (KeyError, TypeError, ValueError):
                continue
            if self.now.date() - timedelta(days=ARCHIVE_DAYS) <= day <= self.now.date() and row["id"] not in loaded_ids:
                yield scrapy.Request(EPISODE + str(int(row["id"])), self.parse_episode, cb_kwargs={"details": details})

    def parse_episode(self, response, details):
        yield from self.accept_episode(response.json(), details)

    def accept_episode(self, row, details):
        candidate = recording(row, details["schedules"], self.now)
        if candidate is None:
            return
        ep_date, audio, size, _ = candidate
        show_id = self.shows[details["key"]]["id"]
        if ep_date in self.known[show_id] or audio in self.seen_audio:
            return
        self.known[show_id].add(ep_date)
        self.seen_audio.add(audio)
        yield mp3_range_request(audio, self.parse_audio, show_id=show_id, ep_date=ep_date, expected_size=size)

    def parse_audio(self, response, show_id, ep_date, expected_size):
        size = mp3_range_size(response)
        if size is not None and size == expected_size:
            yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url, file_size=size)
