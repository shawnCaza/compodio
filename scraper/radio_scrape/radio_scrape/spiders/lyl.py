from collections import defaultdict
from datetime import datetime, timedelta, timezone
import re
from urllib.parse import quote, urlsplit
from zoneinfo import ZoneInfo

import scrapy
from w3lib.url import safe_url_string

from radio_scrape.radio_scrape.archive_audio import mp3_range_request, mp3_range_size
from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_key


SOURCE = "lyl"
STATION = "lyl.live"
API_HOST = "strapi.lyl.live"
MEDIA_HOST = "static.lyl.live"
API = f"https://{API_HOST}/graphql"
TORONTO = ZoneInfo("America/Toronto")
SHOW_SLUG = re.compile(r"[^\W_]+(?:-[^\W_]+)*")
DURATION = re.compile(r"(\d{2}):([0-5]\d):([0-5]\d)(?:\.\d+)?")
PAGE_SIZE = 50
MAX_PAGES = 80
LOOKBACK_DAYS = 150
LYL_SETTINGS = {
    "USER_AGENT": "Compodio (https://www.compodio.com)",
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 2,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "COOKIES_ENABLED": False,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
    "TELNETCONSOLE_ENABLED": False,
}
ARCHIVE_QUERY = """
query LylArchive($start: Int!, $limit: Int!) {
  episodes(pagination: {start: $start, limit: $limit}, sort: ["startAt:desc"]) {
    slug title startAt duration
    audio { url mime }
    show { slug title recursion description artists image { url } }
  }
}
"""


def episode_time(value):
    try:
        parsed = datetime.fromisoformat(value)
    except (TypeError, ValueError):
        return None
    return parsed if parsed.tzinfo is not None else None


def asset(value, length):
    if not value:
        return None
    parts = urlsplit(value)
    if (
        (parts.scheme, parts.netloc) == ("https", MEDIA_HOST) and parts.path.startswith("/uploads/")
        and not (parts.query or parts.fragment)
    ):
        encoded = safe_url_string(value)
        return encoded if len(encoded) <= length else None
    return None


def recording(row, aired):
    show = row.get("show") or {}
    title = (show.get("title") or "").strip()
    slug = show.get("slug") or ""
    audio = row.get("audio") or {}
    url = asset(audio.get("url"), 300)
    label = (row.get("title") or "").casefold()
    if (
        not title or not SHOW_SLUG.fullmatch(slug) or audio.get("mime") != "audio/mpeg"
        or not url or not url.casefold().endswith(".mp3")
        or any(word in label for word in ("rebroadcast", "rediffusion", "syndicated"))
    ):
        return None
    ep_date = aired.astimezone(TORONTO)
    if ep_date.fold:
        return None
    return f"https://{STATION}/show/{quote(slug)}", ep_date.replace(tzinfo=None), url


class LylArchiveSpider(scrapy.Spider):
    def start_requests(self):
        db = MySQL()
        self.now = datetime.now(timezone.utc)
        self.cutoff = self.now - timedelta(days=LOOKBACK_DAYS)
        self.shows = {
            row["internal_link"]: row for row in db.get_shows_by_source(SOURCE)
        }
        self.excluded = {
            show_key(row["showName"])
            for row in db.get_show_names_from_other_sources(SOURCE)
            if row["showName"]
        }
        self.seen_recordings = set()
        self.prepare(db)
        yield self.page_request(0)

    def page_request(self, page):
        return scrapy.http.JsonRequest(
            API,
            data={"query": ARCHIVE_QUERY, "variables": {"start": page * PAGE_SIZE, "limit": PAGE_SIZE}},
            headers={"Origin": f"https://{STATION}"},
            callback=self.parse, cb_kwargs={"page": page},
        )

    def parse(self, response, page):
        rows = (response.json().get("data") or {}).get("episodes")
        if not isinstance(rows, list):
            self.logger.warning("LYL returned an invalid archive page at %d", page)
            return
        recent_items = False
        for row in rows:
            aired = episode_time(row.get("startAt"))
            if aired is None or aired < self.cutoff:
                continue
            recent_items = True
            record = recording(row, aired)
            if aired <= self.now and record and record[2] not in self.seen_recordings:
                self.seen_recordings.add(record[2])
                if show_key(row["show"]["title"]) not in self.excluded:
                    yield from self.accept_recording(row, *record)
        if recent_items and len(rows) == PAGE_SIZE and page + 1 < MAX_PAGES:
            yield self.page_request(page + 1)
        else:
            yield from self.finish_archive()

    def finish_archive(self):
        return ()


class LylShowsSpider(LylArchiveSpider):
    name = "lyl_shows"
    allowed_domains = [API_HOST]
    custom_settings = {**LYL_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def prepare(self, db):
        self.recurrence = defaultdict(set)
        self.latest = {}

    def accept_recording(self, row, show_url, ep_date, audio):
        self.recurrence[show_url].add(ep_date.date())
        self.latest.setdefault(show_url, row)
        return ()

    def finish_archive(self):
        recent = self.now.astimezone(TORONTO).date() - timedelta(days=75)
        seen_names = set()
        for show_url, row in self.latest.items():
            show = row["show"]
            dates = self.recurrence[show_url]
            existing = self.shows.get(show_url, {})
            recurrence = (show.get("recursion") or "").casefold()
            if not existing and (
                recurrence in {"oneoff", "terminated"} or (max(dates) - min(dates)).days < 7
                or max(dates) < recent
            ):
                continue
            title = existing.get("showName") or show["title"].strip()
            key = show_key(title)
            if key in seen_names:
                continue
            seen_names.add(key)
            image = asset((show.get("image") or {}).get("url"), 200)
            if image and re.search(r"placeholder|default|logo", urlsplit(image).path, re.I):
                image = None
            duration = DURATION.fullmatch(row.get("duration") or "")
            seconds = 0
            if duration:
                hours, minutes, seconds = map(int, duration.groups())
                seconds += hours * 3600 + minutes * 60
            yield ShowItem(
                showName=title[:250], source=SOURCE, img=image, desc=(show.get("description") or "")[:4000],
                host=(show.get("artists") or "")[:150] or None, email=None,
                internal_link=show_url, ext_link=None, duration=seconds,
            )


class LylEpisodesSpider(LylArchiveSpider):
    name = "lyl_episodes"
    allowed_domains = [API_HOST, MEDIA_HOST]
    custom_settings = {**LYL_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def prepare(self, db):
        self.known = defaultdict(set)
        for row in db.get_episode_dates_by_source(SOURCE):
            self.known[row["show_id"]].add(row["ep_date"])

    def accept_recording(self, row, show_url, ep_date, audio):
        show = self.shows.get(show_url)
        if show and ep_date not in self.known[show["id"]]:
            show_id = show["id"]
            self.known[show_id].add(ep_date)
            yield mp3_range_request(audio, self.parse_audio, show_id=show_id, ep_date=ep_date)

    def parse_audio(self, response, show_id, ep_date):
        file_size = mp3_range_size(response)
        if file_size is not None:
            yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url, file_size=file_size)
