"""WZBC's dated hourly logger, matched to actual Spinitron broadcast logs."""
from collections import defaultdict
from datetime import datetime, timedelta
from urllib.parse import urlencode, urlsplit
from zoneinfo import ZoneInfo

import scrapy

from radio_scrape.radio_scrape.archive_audio import mp3_range_request, mp3_range_size
from radio_scrape.radio_scrape.description_format import format_description
from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_key

SOURCE = "wzbc"
ZONE = ZoneInfo("America/Toronto")
ARCHIVE_DAYS = 14
BASE = "https://spinitron.com"
AUDIO = "http://stream.wzbc.org:8080/archive/wzbc"
WZBC_SETTINGS = {
    "USER_AGENT": "Compodio (https://www.compodio.com)",
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 10,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "DOWNLOAD_SLOTS": {
        "spinitron.com": {"delay": 10, "concurrency": 1, "randomize_delay": False},
        "stream.wzbc.org": {"delay": 2, "concurrency": 1, "randomize_delay": False},
    },
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "COOKIES_ENABLED": False,
    "TELNETCONSOLE_ENABLED": False,
}
SKIP = {"democracy-now", "new-dimensions", "counterspin", "alternative-radio"}


def logged_hours(rows, now):
    candidates = defaultdict(dict)
    for row in rows:
        # Scheduled programmes are not proof that a show actually aired.
        if "spin-cal-pl" not in row.get("className", "").split():
            continue
        try:
            start, end = (datetime.fromisoformat(row[k]) for k in ("start", "end"))
        except (KeyError, TypeError, ValueError):
            continue
        if start.tzinfo is None or end.tzinfo is None or not start < end:
            continue
        hour = start.astimezone(ZONE).replace(minute=0, second=0, microsecond=0)
        while hour < end:
            stop = hour + timedelta(hours=1)
            if now - timedelta(days=ARCHIVE_DAYS) < hour <= now - timedelta(minutes=65):
                candidates[hour][row.get("id")] = (row, start <= hour and stop <= end)
            hour = stop
    for hour, entries in sorted(candidates.items()):
        # Any overlapping log makes the hourly recording ambiguous.
        if len(entries) != 1 or hour.utcoffset() != hour.replace(fold=1).utcoffset():
            continue
        row, complete = next(iter(entries.values()))
        key = show_key(row.get("title") or "")
        text = (row.get("title", "") + " " + row.get("text", "")).casefold()
        if (not complete or not key or key in SKIP or "automated" in row.get("className", "")
                or any(word in text for word in ("bot bot", "rebroadcast", "syndicated"))):
            continue
        path = row.get("url", "")
        if not path.startswith("/WZBC/pl/") or "?" in path:
            continue
        day = f"{hour:%a_%b}_{hour.day}_{hour.year}".lower()
        clock = "12mid" if hour.hour == 0 else "12noon" if hour.hour == 12 else f"{hour.hour % 12}{'am' if hour.hour < 12 else 'pm'}"
        yield key, row, hour.replace(tzinfo=None), f"{AUDIO}/{day}/{clock}.mp3"


class WzbcArchiveSpider(scrapy.Spider):
    allowed_domains = ["spinitron.com", "stream.wzbc.org"]

    @classmethod
    def from_crawler(cls, crawler, *args, **kwargs):
        spider = super().from_crawler(crawler, *args, **kwargs)
        # Docker's Scrapy 2.7 predates DOWNLOAD_SLOTS settings.
        crawler.signals.connect(spider.configure_slot, signal=scrapy.signals.request_scheduled)
        return spider

    def configure_slot(self, request, spider):
        _, slot = self.crawler.engine.downloader._get_slot(request, self)
        slot.delay = 2 if urlsplit(request.url).hostname == "stream.wzbc.org" else 10

    def start_requests(self):
        db = MySQL()
        self.now = datetime.now(ZONE)
        self.shows = {show_key(r["showName"]): r for r in db.get_shows_by_source(SOURCE)}
        self.excluded = {show_key(r["showName"]) for r in db.get_show_names_from_other_sources(SOURCE) if r["showName"]}
        self.known = defaultdict(set)
        for r in db.get_episode_dates_by_source(SOURCE):
            self.known[r["show_id"]].add(r["ep_date"])
        query = urlencode({"timeslot": 30, "start": (self.now - timedelta(days=ARCHIVE_DAYS)).date().isoformat(), "end": (self.now + timedelta(days=1)).date().isoformat()})
        yield scrapy.Request(f"{BASE}/WZBC/calendar-feed?{query}", self.parse)


class WzbcShowsSpider(WzbcArchiveSpider):
    name = "wzbc_shows"
    custom_settings = {**WZBC_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def parse(self, response):
        latest = {}
        for key, row, _, _ in logged_hours(response.json(), self.now):
            if key not in self.excluded:
                latest[key] = row
        for key, row in latest.items():
            yield scrapy.Request(BASE + row["url"], self.parse_show, cb_kwargs={"key": key, "row": row})

    def parse_show(self, response, key, row):
        head = response.css(".head.playlist")
        show_path = head.css(".show-title a::attr(href)").get()
        if not show_path or not show_path.startswith("/WZBC/show/"):
            return
        title = head.css(".show-title a").xpath("string(.)").get(default="").strip()
        key = show_key(title)
        if not key or key in self.excluded or key in SKIP:
            return
        image = head.css(".image img::attr(src)").get()
        if image:
            image = response.urljoin(image)
            parts = urlsplit(image)
            if parts.scheme != "https" or len(image) > 200 or "/Station/" in parts.path or "default" in parts.path:
                image = None
        yield ShowItem(
            showName=self.shows.get(key, {}).get("showName", title)[:250],
            source=SOURCE, img=image,
            desc=format_description(head.css(".description")),
            host=(row.get("text") or "")[:150] or None,
            internal_link=BASE + show_path, ext_link=None, email=None, duration=3600,
        )


class WzbcEpisodesSpider(WzbcArchiveSpider):
    name = "wzbc_episodes"
    custom_settings = {**WZBC_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def parse(self, response):
        aliases = defaultdict(list)
        for key, row, ep_date, audio in logged_hours(response.json(), self.now):
            if key in self.shows:
                yield from self.queue_audio(key, ep_date, audio)
            elif key not in self.excluded:
                aliases[key].append((row, ep_date, audio))
        for recordings in aliases.values():
            yield scrapy.Request(BASE + recordings[-1][0]["url"], self.resolve_alias,
                                 cb_kwargs={"recordings": recordings})

    def resolve_alias(self, response, recordings):
        title = response.css(".head.playlist .show-title a").xpath("string(.)").get(default="")
        for _, ep_date, audio in recordings:
            yield from self.queue_audio(show_key(title), ep_date, audio)

    def queue_audio(self, key, ep_date, audio):
        show = self.shows.get(key)
        if show and key not in self.excluded and ep_date not in self.known[show["id"]]:
            self.known[show["id"]].add(ep_date)
            yield mp3_range_request(audio, self.parse_audio, show_id=show["id"], ep_date=ep_date)

    def parse_audio(self, response, show_id, ep_date):
        size = mp3_range_size(response)
        if size is not None:
            yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url, file_size=size)
