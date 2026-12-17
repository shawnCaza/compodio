"""WFMU archive notices link M3U playlists, rather than podcast enclosures."""
from collections import defaultdict
from dataclasses import dataclass
from datetime import datetime, timedelta, timezone
from email.utils import parsedate_to_datetime
import re
from urllib.parse import parse_qs, urlsplit
from zoneinfo import ZoneInfo

import scrapy

from radio_scrape.radio_scrape.archive_audio import mp3_range_request, mp3_range_size
from radio_scrape.radio_scrape.description_format import format_description
from radio_scrape.radio_scrape.episode_rotation import episode_fallback, episode_requests, invalid_archive
from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_key

SOURCE = "wfmu"
BASE = "https://wfmu.org"
TORONTO = ZoneInfo("America/Toronto")
WFMU_SETTINGS = {
    "USER_AGENT": "Compodio (https://www.compodio.com)",
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 2,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "COOKIES_ENABLED": False,
    "TELNETCONSOLE_ENABLED": False,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
}


def programme_codes(response):
    codes = set()
    for link in response.css("a.show-title-link"):
        match = re.fullmatch(r"/playlists/([A-Za-z0-9_-]+)", link.attrib.get("href", ""))
        archive = link.xpath("../following-sibling::span[@class='archive-link'][1]")
        if match and archive.css('a[href^="/listen.m3u?"]'):
            codes.add(match[1])
    return sorted(codes)


def programme_info(response):
    headings = response.css(".songs > h2")
    if not headings:
        return None
    heading = headings[0].xpath("text()").getall()
    title = " ".join(" ".join(heading).split())
    title = re.sub(r":?\s*(?:Playlists(?: and Archives)?|Archives)\s*$", "", title).strip()
    profile = headings[0].xpath("following-sibling::div[1]")
    # Older profiles wrap their bios in center/font elements. Exclude the
    # station-generated schedule and stream controls, retaining editorial text.
    intro = profile.xpath("./*[not(self::div[.//a[@href='/audiostream.shtml']]) and normalize-space(.)]")
    description = format_description(intro)
    if not title or not description or show_key(title) == "democracy-now":
        return None
    image = None
    candidates = profile.xpath(".//img/@src").getall()
    candidates += headings[0].xpath("following-sibling::table[1]//img/@src").getall()
    for candidate in candidates:
        parts = urlsplit(response.urljoin(candidate))
        if (parts.netloc not in {"wfmu.org", "www.wfmu.org"}
                or not parts.path.startswith(("/Gfx/user_images/", "/Gfx/playlist_images/"))
                or re.search(r"default|blank|placeholder|no[_-]?avatar", parts.path, re.I)):
            continue
        image = BASE + parts.path
        if len(image) <= 200:
            break
        image = None
    return title, description, image


def archive_notices(response, now):
    for entry in response.css("item"):
        try:
            published = parsedate_to_datetime(entry.css("pubDate::text").get(default=""))
        except (ValueError, TypeError, IndexError):
            continue
        if published.tzinfo is None or not now - timedelta(days=90) < published < now - timedelta(minutes=15):
            continue
        link = urlsplit(entry.css("link::text").get(default=""))
        query = parse_qs(link.query)
        if (link.scheme not in {"http", "https"} or link.netloc not in {"wfmu.org", "www.wfmu.org"}
                or link.path != "/listen.m3u" or set(query) != {"show", "archive"}
                or any(len(v) != 1 or not v[0].isdigit() for v in query.values())):
            continue
        local = published.astimezone(TORONTO)
        if not local.fold:
            yield ArchiveNotice(
                local.replace(tzinfo=None),
                published.astimezone(timezone.utc).replace(tzinfo=None),
                query["show"][0],
                query["archive"][0],
                entry.xpath("normalize-space(title)").get(),
            )


@dataclass(frozen=True)
class ArchiveNotice:
    episode_date: datetime
    published_at: datetime
    playlist_id: str
    archive_id: str
    title: str

    @property
    def audio_playlist(self):
        return f"{BASE}/listen.m3u?show={self.playlist_id}&archive={self.archive_id}"


def broadcast_metadata(response, fallback_title):
    for heading in response.css("h2"):
        label = heading.xpath("normalize-space(.)").get()
        match = re.search(r": Playlist from ([A-Za-z]+ \d{1,2}, \d{4})$", label, re.I)
        if not match:
            continue
        try:
            day = datetime.strptime(match[1], "%B %d, %Y").date()
        except ValueError:
            continue
        for node in response.css("h2, h3, h4, strong, b"):
            date_label, _, title = node.xpath("normalize-space(.)").get().partition(": ")
            if date_label == match[1] and title:
                return day, title
        return day, fallback_title
    return None, fallback_title


def playlist_audio(response):
    urls = [line.strip() for line in response.text.splitlines() if line.strip() and not line.startswith("#")]
    if len(urls) != 1:
        return None
    audio = urls[0]
    parts = urlsplit(audio)
    if (parts.scheme != "https" or parts.netloc != "podcast.wfmu.org" or parts.query or parts.fragment
            or not re.fullmatch(r"/(?:kdb/mp3jump[0-9]*\.mp3/[0-9:]+/0/)?[A-Za-z0-9_-]+/[A-Za-z0-9_.-]+\.mp3", parts.path)
            or len(audio) > 300):
        return None
    return audio


class WfmuShowsSpider(scrapy.Spider):
    name = "wfmu_shows"
    allowed_domains = ["wfmu.org"]
    custom_settings = {**WFMU_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def start_requests(self):
        db = MySQL()
        self.shows = {r["internal_link"]: r for r in db.get_shows_by_source(SOURCE)}
        self.excluded = {show_key(r["showName"]) for r in db.get_show_names_from_other_sources(SOURCE) if r["showName"]}
        yield scrapy.Request(BASE + "/recentarchives.php", self.parse)

    def parse(self, response):
        for code in programme_codes(response):
            yield scrapy.Request(f"{BASE}/playlists/{code}", self.parse_programme)

    def parse_programme(self, response):
        details = programme_info(response)
        if details is None or show_key(details[0]) in self.excluded:
            return
        title, description, image = details
        yield ShowItem(showName=self.shows.get(response.url, {}).get("showName", title)[:250], source=SOURCE,
                       img=image, desc=description, internal_link=response.url, host=None,
                       ext_link=None, email=None, duration=None)


class WfmuEpisodesSpider(scrapy.Spider):
    name = "wfmu_episodes"
    allowed_domains = ["wfmu.org"]
    custom_settings = {**WFMU_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def start_requests(self):
        db = MySQL()
        self.now = datetime.now(timezone.utc)
        excluded = {show_key(r["showName"]) for r in db.get_show_names_from_other_sources(SOURCE) if r["showName"]}
        self.known = defaultdict(set)
        for row in db.get_episode_dates_by_source(SOURCE):
            self.known[row["show_id"]].add(row["ep_date"])
        self.seen_audio = set()
        candidates = []
        for show in db.get_shows_by_source(SOURCE):
            match = re.fullmatch(re.escape(BASE) + r"/playlists/([A-Za-z0-9_-]+)", show["internal_link"] or "")
            if match and show_key(show["showName"]) not in excluded:
                request = scrapy.Request(f"{BASE}/archivefeed/mp3/{match[1]}.xml", self.parse, cb_kwargs={"show_id": show["id"]})
                candidates.append((show["id"], request))
        yield from episode_requests(self, SOURCE, candidates)

    def parse(self, response, show_id):
        if not response.css("rss channel"):
            invalid_archive(response)
        for notice in archive_notices(response, self.now):
            if notice.episode_date not in self.known[show_id]:
                self.known[show_id].add(notice.episode_date)
                yield scrapy.Request(notice.audio_playlist, self.parse_playlist,
                                     cb_kwargs={"show_id": show_id, "notice": notice})

    def parse_playlist(self, response, show_id, notice):
        audio = playlist_audio(response)
        if audio and audio not in self.seen_audio:
            self.seen_audio.add(audio)
            yield scrapy.Request(
                f"https://www.wfmu.org/playlists/shows/{notice.playlist_id}",
                self.parse_broadcast, errback=self.broadcast_failed,
                cb_kwargs={"audio": audio, "show_id": show_id, "notice": notice},
            )

    def parse_broadcast(self, response, audio, show_id, notice):
        day, title = broadcast_metadata(response, notice.title)
        yield mp3_range_request(audio, self.parse_audio, show_id=show_id, notice=notice,
                                broadcast_date=day, source_title=title)

    def broadcast_failed(self, failure):
        args = failure.request.cb_kwargs
        replacement = mp3_range_request(args["audio"], self.parse_audio, show_id=args["show_id"], notice=args["notice"],
                                        broadcast_date=None, source_title=args["notice"].title)
        yield episode_fallback(self, failure.request, replacement)

    def parse_audio(self, response, show_id, notice, broadcast_date, source_title):
        size = mp3_range_size(response)
        if size is not None:
            yield EpisodeItem(show_id=show_id, ep_date=notice.episode_date, mp3=response.url, file_size=size,
                              published_at=notice.published_at, broadcast_date=broadcast_date, source_title=source_title)
