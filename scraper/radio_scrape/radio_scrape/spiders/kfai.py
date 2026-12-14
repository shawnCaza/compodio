from collections import defaultdict
from datetime import datetime
import re
from urllib.parse import urlsplit, urlunsplit
from zoneinfo import ZoneInfo

import scrapy
from w3lib.url import safe_url_string

from radio_scrape.radio_scrape.archive_audio import mp3_range_request, mp3_range_size
from radio_scrape.radio_scrape.description_format import format_description, omit_protected_email_sentences
from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_duration, show_key


SOURCE = "kfai"
STATION = "kfai.org"
ORIGIN = f"https://{STATION}"
PROGRAMS = f"{ORIGIN}/programs/"
ARCHIVE = f"{ORIGIN}/on-demand/"
AUDIO_HOST = "archive.kfai.org"
PLAYER = f"{ORIGIN}/player/"
PROGRAM_PATH = re.compile(r"/program/[a-z0-9][a-z0-9-]*/")
OLDER_PAGE = re.compile(r"/on-demand/page/[1-9][0-9]*/")
PLAYER_ID = re.compile(r"""APSAP_PlayFile\(['"]([1-9][0-9]*)['"]\);?""")
PLAYER_MP3 = re.compile(r"""\bmp3\s*:\s*['"](https?://archive\.kfai\.org/[^'"\s]+\.mp3)['"]""", re.I)
DATE_PREFIX = re.compile(r"^\d{1,2}/\d{1,2}/\d{4}\s+")
CHICAGO = ZoneInfo("America/Chicago")
TORONTO = ZoneInfo("America/Toronto")
ARCHIVE_SECONDS = 14 * 24 * 60 * 60
KFAI_SETTINGS = {
    "USER_AGENT": "Compodio (https://www.compodio.com)",
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 2,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "COOKIES_ENABLED": False,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
    "TELNETCONSOLE_ENABLED": False,
}


def program_url(value):
    parts = urlsplit(value)
    if (parts.scheme, parts.netloc) == ("https", STATION) and PROGRAM_PATH.fullmatch(parts.path):
        return f"{ORIGIN}{parts.path}"
    return None


def archive_recordings(response, now):
    present = now.timestamp()
    for row in response.css(".archive-item"):
        label = row.xpath("normalize-space(.//h3)").get(default="")
        title = DATE_PREFIX.sub("", label).strip()
        key = show_key(title)
        onclick = row.css(".ep-btns a[onclick]::attr(onclick)").get(default="")
        player = PLAYER_ID.fullmatch(onclick.strip())
        if not key or not player or "rebroadcast" in key:
            continue
        airtime = row.xpath("normalize-space(./span[1])").get(default="")
        try:
            local = datetime.strptime(airtime, "%B %d, %Y at %I:%M %p").replace(tzinfo=CHICAGO)
        except ValueError:
            continue
        if local.utcoffset() != local.replace(fold=1).utcoffset():
            continue
        if present - ARCHIVE_SECONDS < local.timestamp() <= present:
            toronto = local.astimezone(TORONTO)
            if not toronto.fold:
                yield key, toronto.replace(tzinfo=None), local.date(), player[1]


def player_audio_url(response, date):
    for script in response.xpath("//script[contains(., 'inputAudio')]/text()").getall():
        link = PLAYER_MP3.search(script)
        if link:
            parts = urlsplit(link[1])
            if parts.path.endswith(f"{date:%Y-%m-%d}.mp3"):
                url = safe_url_string(urlunsplit(("https", AUDIO_HOST, parts.path, "", "")))
                if len(url) <= 300:
                    return url
    return None


class KfaiArchiveSpider(scrapy.Spider):
    def load_shows(self):
        db = MySQL()
        self.now = datetime.now(CHICAGO)
        self.excluded = {
            show_key(row["showName"])
            for row in db.get_show_names_from_other_sources(SOURCE)
            if row["showName"]
        } | {"democracy-now"}
        self.shows = {
            show_key(row["showName"]): row for row in db.get_shows_by_source(SOURCE)
        }
        return db

    def parse_archive(self, response, page):
        for key, ep_date, local_date, player in archive_recordings(response, self.now):
            if key not in self.excluded:
                yield from self.accept_recording(key, ep_date, local_date, player)
        # The archive pages correspond to days. Follow the site's older-page link.
        if page < 16:
            prev = response.xpath(
                '//div[contains(@class,"paginationbyday")]//a[contains(normalize-space(.),"Prev")]/@href'
            ).get()
            if prev:
                parts = urlsplit(response.urljoin(prev))
                if (parts.scheme, parts.netloc) == ("https", STATION) and OLDER_PAGE.fullmatch(parts.path):
                    yield scrapy.Request(f"{ORIGIN}{parts.path}", self.parse_archive, cb_kwargs={"page": page + 1})


class KfaiShowsSpider(KfaiArchiveSpider):
    name = "kfai_shows"
    allowed_domains = [STATION]
    start_urls = [PROGRAMS]
    custom_settings = {**KFAI_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def parse(self, response):
        self.load_shows()
        self.programs = {}
        self.scheduled = set()
        for heading in response.css(".block-details h3 a[href]"):
            title = heading.xpath("normalize-space(.)").get(default="")
            url = program_url(response.urljoin(heading.attrib["href"]))
            if url and title:
                self.programs.setdefault(show_key(title), url)
        if not self.programs:
            self.logger.warning("No station programs found in the KFAI directory")
            return
        yield scrapy.Request(ARCHIVE, self.parse_archive, cb_kwargs={"page": 1})

    def accept_recording(self, key, ep_date, local_date, player):
        url = self.programs.get(key)
        if url and key not in self.scheduled:
            self.scheduled.add(key)
            yield scrapy.Request(url, self.parse_show, cb_kwargs={"key": key})

    def parse_show(self, response, key):
        title = response.xpath("normalize-space((//h1)[1])").get(default="")
        url = program_url(response.url)
        if not title or not url or show_key(title) in self.excluded:
            return
        details = response.css(".col-program-details")
        description = omit_protected_email_sentences(format_description(response.css(".col-program-desc")))
        image = response.css(".col-program-image img::attr(src)").get()
        if image:
            image = response.urljoin(image)
            if (
                urlsplit(image).scheme != "https" or len(image) > 200
                or re.search(r"blank|placeholder|kfai[-_]logo|default", urlsplit(image).path, re.I)
            ):
                image = None
        hosts = details.css(".djs a").xpath("normalize-space(.)").getall()
        durations = {
            show_duration(airtime.replace("midnight", "12:00 am").replace("noon", "12:00 pm"))
            for airtime in details.css(".sched::text").getall()
        } - {0}
        yield ShowItem(
            showName=self.shows.get(key, {}).get("showName", title)[:250], source=SOURCE,
            img=image, desc=description, host=", ".join(hosts)[:150] or None,
            internal_link=url, ext_link=None, email=None,
            duration=next(iter(durations)) if len(durations) == 1 else 0,
        )


class KfaiEpisodesSpider(KfaiArchiveSpider):
    name = "kfai_episodes"
    allowed_domains = [STATION, AUDIO_HOST]
    custom_settings = {**KFAI_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def start_requests(self):
        db = self.load_shows()
        self.known = defaultdict(set)
        for row in db.get_episode_dates_by_source(SOURCE):
            self.known[row["show_id"]].add(row["ep_date"])
        yield scrapy.Request(ARCHIVE, self.parse_archive, cb_kwargs={"page": 1})

    def accept_recording(self, key, ep_date, local_date, player):
        show = self.shows.get(key)
        if show and ep_date not in self.known[show["id"]]:
            show_id = show["id"]
            self.known[show_id].add(ep_date)
            yield scrapy.Request(
                f"{PLAYER}?episode_id={player}", self.parse_player,
                cb_kwargs={"show_id": show_id, "ep_date": ep_date, "local_date": local_date},
            )

    def parse_player(self, response, show_id, ep_date, local_date):
        url = player_audio_url(response, local_date)
        if url:
            yield mp3_range_request(url, self.parse_audio, show_id=show_id, ep_date=ep_date)

    def parse_audio(self, response, show_id, ep_date):
        file_size = mp3_range_size(response)
        if file_size is not None:
            yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url, file_size=file_size)
