from collections import defaultdict
from datetime import datetime, timedelta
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
from radio_scrape.radio_scrape.spiders.cjlo import show_duration, show_key


SOURCE = "kgnu"
STATION = "kgnu.org"
ORIGIN = f"https://{STATION}"
SCHEDULE = f"{ORIGIN}/program-schedule/"
ARCHIVE_ENDPOINT = f"{ORIGIN}/wp-content/plugins/kgnu_comrad/src/kgnu_ajax.php"
AUDIO_HOST = "aa.kgnu.net"
SHOW_PATH = re.compile(r"/shows/[a-z0-9][a-z0-9-]*/")
START_TIME = re.compile(r"^\s*(\d{1,2}:\d{2}\s*[ap]m)", re.I)
DENVER = ZoneInfo("America/Denver")
TORONTO = ZoneInfo("America/Toronto")
ARCHIVE_DAYS = 14
KGNU_SETTINGS = {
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
    if (parts.scheme, parts.netloc) == ("https", STATION) and SHOW_PATH.fullmatch(parts.path):
        return f"{ORIGIN}{parts.path}"
    return None


def archive_fields(response):
    for block in response.css(".kgnuShowArchiveBlock"):
        station = block.attrib.get("data-station")
        kind = block.attrib.get("data-type")
        identifier = block.attrib.get("data-showid", "")
        if station == SOURCE and kind in {"music", "news"} and identifier.isdecimal():
            return {
                "dType": "showList", "type": kind, "showid": identifier,
                "hostid": block.attrib.get("data-hostid", ""),
                "starttime": block.attrib.get("data-starttime", ""), "station": station,
            }
    return None


def schedule_shows(response):
    programs = {}
    for card in response.css("article.type-shows"):
        if any(class_name.startswith("show_type-syndicated") for class_name in card.attrib["class"].split()):
            continue
        link = card.css("h3 a")
        if not link:
            continue
        url = show_url(response.urljoin(link.attrib.get("href", "")))
        title = link.xpath("normalize-space(.)").get()
        if not url or not title:
            continue
        program = programs.setdefault(url, {"title": title, "durations": set()})
        duration = show_duration(card.xpath('normalize-space(.//*[contains(@class,"proradio-itemmetas")])').get())
        if duration:
            program["durations"].add(duration)
    return programs


def archive_recordings(response, program_url, now):
    present = now.timestamp()
    cutoff = present - ARCHIVE_DAYS * 24 * 60 * 60
    seen = set()
    for row in response.css(".archiveItem"):
        links = row.css(".archiveTitle a")
        if len(links) < 2 or show_url(response.urljoin(links[0].attrib.get("href", ""))) != program_url:
            continue
        title = links[0].xpath("normalize-space(.)").get(default="")
        if "rebroadcast" in title.casefold():
            continue
        audio = row.css("[data-qtmplayer-file]::attr(data-qtmplayer-file)").get()
        parts = urlsplit(audio or "")
        if (
            (parts.scheme, parts.netloc) != ("https", AUDIO_HOST)
            or not parts.path.startswith("/audioarchives/")
            or not parts.path.lower().endswith(".mp3")
            or parts.query or parts.fragment or len(audio) > 300
        ):
            continue
        date = links[1].xpath("normalize-space(.)").get(default="")
        airtime = START_TIME.match(row.xpath("./p[1]/text()").get(default=""))
        if not airtime:
            continue
        try:
            start = datetime.strptime(f"{date} {airtime[1].replace(' ', '')}", "%B %d, %Y %I:%M%p").replace(tzinfo=DENVER)
        except ValueError:
            continue
        if start.utcoffset() != start.replace(fold=1).utcoffset() or not cutoff < start.timestamp() <= present:
            continue
        start_toronto = start.astimezone(TORONTO)
        ep_date = start_toronto.replace(tzinfo=None)
        if not start_toronto.fold and ep_date not in seen:
            seen.add(ep_date)
            yield ep_date, audio


class KgnuScheduleSpider(scrapy.Spider):
    allowed_domains = [STATION]
    start_urls = [SCHEDULE]

    def parse(self, response):
        db = MySQL()
        self.now = datetime.now(DENVER)
        excluded = {
            show_key(row["showName"])
            for row in db.get_show_names_from_other_sources(SOURCE)
            if row["showName"]
        }
        self.existing = {
            show_url(row["internal_link"] or ""): row for row in db.get_shows_by_source(SOURCE)
        }
        programs = schedule_shows(response)
        if not programs:
            self.logger.warning("No KGNU shows found on the station schedule")
        self.load_episodes(db)
        requests = (
            scrapy.Request(url, self.parse_show, cb_kwargs={"metadata": metadata})
            for url, metadata in programs.items()
            if show_key(metadata["title"]) not in excluded and self.should_fetch(url)
        )
        if isinstance(self, KgnuEpisodesSpider):
            candidates = ((self.existing[request.url]["id"], request) for request in requests)
            yield from episode_requests(self, SOURCE, candidates)
        else:
            yield from requests

    def load_episodes(self, db):
        pass


class KgnuShowsSpider(KgnuScheduleSpider):
    name = "kgnu_shows"
    custom_settings = {**KGNU_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def should_fetch(self, url):
        return True

    def parse_show(self, response, metadata):
        url = show_url(response.url)
        if not url or not archive_fields(response):
            return
        details = response.css(".showDetails")
        description = format_description(details.css(".showsRightColumn p"))
        image = details.css(".imgCon img::attr(src)").get()
        if image:
            parts = urlsplit(image)
            if parts.scheme != "https" or len(image) > 200 or "default" in parts.path.lower():
                image = None
        durations = metadata["durations"]
        yield ShowItem(
            showName=self.existing.get(url, {}).get("showName", metadata["title"])[:250],
            source=SOURCE, img=image, desc=description, host=None, internal_link=url,
            ext_link=None, email=None, duration=next(iter(durations)) if len(durations) == 1 else 0,
        )


class KgnuEpisodesSpider(KgnuScheduleSpider):
    name = "kgnu_episodes"
    allowed_domains = [STATION, AUDIO_HOST]
    custom_settings = {**KGNU_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def load_episodes(self, db):
        self.known = defaultdict(set)
        for row in db.get_episode_dates_by_source(SOURCE):
            self.known[row["show_id"]].add(row["ep_date"])

    def should_fetch(self, url):
        return url in self.existing

    def parse_show(self, response, metadata):
        program_url = show_url(response.url)
        show = self.existing.get(program_url)
        fields = archive_fields(response)
        if not show or not fields:
            invalid_archive(response)
        if show and fields:
            fields.update(
                startdate=(self.now.date() - timedelta(days=ARCHIVE_DAYS)).strftime("%m/%d/%Y"),
                enddate=self.now.date().strftime("%m/%d/%Y"),
            )
            yield scrapy.FormRequest(
                ARCHIVE_ENDPOINT, formdata=fields, callback=self.parse_archive,
                cb_kwargs={"show_id": show["id"], "program_url": program_url},
            )

    def parse_archive(self, response, show_id, program_url):
        for ep_date, url in archive_recordings(response, program_url, self.now):
            if ep_date not in self.known[show_id]:
                yield mp3_range_request(url, self.parse_audio, show_id=show_id, ep_date=ep_date)

    def parse_audio(self, response, show_id, ep_date):
        file_size = mp3_range_size(response)
        if file_size is not None:
            yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url, file_size=file_size)
