"""WFMU archive notices link M3U playlists, rather than podcast enclosures."""
from collections import defaultdict
from datetime import datetime, timedelta, timezone
from email.utils import parsedate_to_datetime
import re
from urllib.parse import parse_qs, urlsplit
from zoneinfo import ZoneInfo

import scrapy

from radio_scrape.radio_scrape.archive_audio import mp3_range_request, mp3_range_size
from radio_scrape.radio_scrape.description_format import format_description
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
            yield local.replace(tzinfo=None), f"{BASE}/listen.m3u?show={query['show'][0]}&archive={query['archive'][0]}"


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
        for show in db.get_shows_by_source(SOURCE):
            match = re.fullmatch(re.escape(BASE) + r"/playlists/([A-Za-z0-9_-]+)", show["internal_link"] or "")
            if match and show_key(show["showName"]) not in excluded:
                yield scrapy.Request(f"{BASE}/archivefeed/mp3/{match[1]}.xml", self.parse, cb_kwargs={"show_id": show["id"]})

    def parse(self, response, show_id):
        for ep_date, playlist in archive_notices(response, self.now):
            if ep_date not in self.known[show_id]:
                self.known[show_id].add(ep_date)
                yield scrapy.Request(playlist, self.parse_playlist, cb_kwargs={"show_id": show_id, "ep_date": ep_date})

    def parse_playlist(self, response, show_id, ep_date):
        audio = playlist_audio(response)
        if audio and audio not in self.seen_audio:
            self.seen_audio.add(audio)
            yield mp3_range_request(audio, self.parse_audio, show_id=show_id, ep_date=ep_date)

    def parse_audio(self, response, show_id, ep_date):
        size = mp3_range_size(response)
        if size is not None:
            yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url, file_size=size)
