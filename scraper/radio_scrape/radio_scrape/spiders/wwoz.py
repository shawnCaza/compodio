from collections import defaultdict
from dataclasses import dataclass
from datetime import datetime
import re
from urllib.parse import parse_qs, urlsplit
from zoneinfo import ZoneInfo

import scrapy

from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_key
from radio_scrape.radio_scrape.wwoz_series import SCHEDULE_URL, SOURCE, STATION_HOST, series_edition, series_show


AUDIO_HOST = "wwoz-od.streamguys1.com"
ARCHIVE_URL = f"https://{STATION_HOST}/listen/archive/"
WWOZ_SETTINGS = {
    "USER_AGENT": "Compodio (https://www.compodio.com)",
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 10,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "COOKIES_ENABLED": False,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
    "TELNETCONSOLE_ENABLED": False,
}
CHICAGO = ZoneInfo("America/Chicago")
TORONTO = ZoneInfo("America/Toronto")
PROGRAM_LINK = 'a[href^="/programs/"]'
RECORDING_PATH = re.compile(r"/wwoz/(\d{14})-[^/]+\.mp3")
CONTENT_RANGE = re.compile(rb"bytes 0-1/([0-9]+)")
AIRTIME_RANGE = re.compile(r"(\d{1,2}:\d{2}\s*[ap]m)\s*[-–]\s*(\d{1,2}:\d{2}\s*[ap]m)", re.I)
REDIRECT_STATUSES = (301, 302, 303, 307, 308)
PROGRAM_FOOTER = re.compile(
    r"\s*(?:Two[-– ]Week Archive\s*:\s*hear recent episodes of this show on demand\s*)?"
    r"(?:(?:Support WWOZ\s*\|\s*Listen Live|Recent playlists from this show)\s*)?\Z",
    re.IGNORECASE,
)

# These labels differ from the recurring program titles. Confirm the slot
# before using the target, since a special can take over another show's slot.
PROGRAM_ALIASES = {
    "The Blues Eclectic with Andrew Grafe": "blues-eclectic-with-andrew-grafe",
    "Cajun and Zydeco": "cajun-and-zydeco-with-charles-laborde-or-jim-hobbs",
    "Morning Set with Fox Duhon": "morning-set-with-fox-duhon",
    "New Orleans Music Show - Friday": "new-orleans-music-show-with-black-mold-or-bill-deturk",
    "Old Time Country and Bluegrass": "old-time-country-and-bluegrass-with-hazel-delta-rambler",
    "Tiene Sabor with Yolanda Estrada": "tiene-sabor-latin-show-with-yolanda-estrada",
}
PROGRAM_ALIASES = {show_key(title): path for title, path in PROGRAM_ALIASES.items()}
EPISODE_ALIASES = {
    ("2026-11-23", show_key("DJ Swamp Boogie's Centennial Tribute to RL Burnside")):
        "r-b-with-dj-swamp-boogie",
}


@dataclass(frozen=True)
class Recording:
    program_url: str
    ep_date: datetime
    audio_url: str


def text_of(selector):
    return selector.xpath("normalize-space(.)").get(default="")


def program_description(description):
    return PROGRAM_FOOTER.sub("", description).strip()


def parse_time(value):
    return datetime.strptime("".join(value.upper().split()), "%I:%M%p")


def weekly_slots(response):
    """Map program links to their starting weekday and time in the schedule grid."""
    slots = defaultdict(set)
    table = response.css("table.table-condensed")
    if not table:
        return slots

    occupied_until = [0] * 7
    for row_index, row in enumerate(table[0].css("tbody tr")):
        cells = row.xpath("./td")
        if not cells:
            continue
        try:
            start = parse_time(text_of(cells[0])).time()
        except ValueError:
            continue

        free_days = (day for day, end in enumerate(occupied_until) if end <= row_index)
        for day, cell in zip(free_days, cells[1:]):
            occupied_until[day] = row_index + int(cell.attrib.get("rowspan", "1"))
            href = cell.css(f"{PROGRAM_LINK}::attr(href)").get()
            if href:
                slots[response.urljoin(href)].add((day, start))
    return slots


def recording_start(audio_url, episode_url):
    parts = urlsplit(audio_url)
    match = RECORDING_PATH.fullmatch(parts.path)
    if parts.scheme != "https" or parts.netloc != AUDIO_HOST or parts.query or parts.fragment or not match:
        raise ValueError("Unexpected WWOZ audio URL")

    local = datetime.strptime(match[1], "%Y%m%d%H%M%S").replace(second=0)
    # Archive share links round half-hour starts down. Use the filename's minute
    # and check the share link's date against it.
    date = parse_qs(urlsplit(episode_url).query).get("date", [])
    if date != [local.date().isoformat()]:
        raise ValueError("Archive date differs from the audio filename")

    broadcast = local.replace(tzinfo=CHICAGO)
    if broadcast.utcoffset() != broadcast.replace(fold=1).utcoffset():
        # The archive supplies no UTC offset to identify a repeated local hour.
        raise ValueError("Ambiguous or nonexistent New Orleans broadcast time")
    return broadcast


class WwozArchiveSpider(scrapy.Spider):
    allowed_domains = [STATION_HOST, AUDIO_HOST]
    start_urls = [SCHEDULE_URL]

    def __init__(self, programs=None, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.programs = set(programs or ())
        self.db = MySQL()

    def parse(self, response):
        self.urls_by_title = defaultdict(set)
        self.schedule_urls = set()
        for link in response.css(PROGRAM_LINK):
            title = text_of(link)
            if title:
                url = response.urljoin(link.attrib["href"])
                self.urls_by_title[show_key(title)].add(url)
                self.schedule_urls.add(url)
        if not self.schedule_urls:
            self.logger.error("No WWOZ program links found in the schedule")
            return
        self.slots = weekly_slots(response)
        self.excluded_names = {
            show_key(row["showName"])
            for row in self.db.get_show_names_from_other_sources(SOURCE)
            if row["showName"]
        }
        shows = self.db.get_shows_by_source(SOURCE)
        self.existing_shows = {show["internal_link"]: show for show in shows}
        self.shows_by_name = {show["showName"]: show for show in shows}
        yield scrapy.Request(ARCHIVE_URL, callback=self.parse_archive)

    def archive_recordings(self, response):
        rows = response.css("#archive-list li.list-group-item")
        if not rows.css(".show[data-stream]"):
            self.logger.error("No WWOZ recordings found in the archive")
        for row in rows:
            audio_url = row.css(".show::attr(data-stream)").get()
            title_node = row.css(".show-title")
            if not audio_url or not title_node:
                continue
            title = text_of(title_node[0])
            episode_url = row.css("a.copy-show-url-link::attr(href)").get(default="")
            try:
                broadcast = recording_start(audio_url, episode_url)
            except ValueError as error:
                self.logger.warning("Skipping WWOZ recording %r: %s", title, error)
                continue

            title_key = show_key(title)
            urls = self.urls_by_title.get(title_key, set())
            if len(urls) == 1:
                program_url, = urls
            else:
                path = PROGRAM_ALIASES.get(title_key) or EPISODE_ALIASES.get(
                    (broadcast.date().isoformat(), title_key)
                )
                program_url = f"https://{STATION_HOST}/programs/{path}"
                slot = (broadcast.weekday(), broadcast.time())
                if not path or slot not in self.slots.get(program_url, ()):
                    self.logger.info("Skipping unmatched WWOZ recording %r on %s", title, broadcast)
                    continue
            if self.programs and urlsplit(program_url).path.rsplit("/", 1)[-1] not in self.programs:
                continue
            ep_date = broadcast.astimezone(TORONTO).replace(tzinfo=None)
            yield Recording(program_url, ep_date, audio_url)


class WwozShowsSpider(WwozArchiveSpider):
    name = "wwoz_shows"
    custom_settings = {**WWOZ_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def parse_archive(self, response):
        urls = dict.fromkeys(recording.program_url for recording in self.archive_recordings(response))
        series_found = set()
        for program_url in urls:
            edition = series_edition(program_url)
            if edition:
                series, _ = edition
                if series not in series_found and show_key(series.name) not in self.excluded_names:
                    series_found.add(series)
                    yield series_show(series)
                continue
            yield scrapy.Request(
                program_url, callback=self.parse_program, cb_kwargs={"program_url": program_url}
            )

    def parse_program(self, response, program_url):
        program = response.css(".node-program")
        title = response.css('meta[property="og:title"]::attr(content)').get(default="").strip()
        if not program or not title:
            self.logger.warning("Missing WWOZ program metadata at %s", response.url)
            return
        existing = self.existing_shows.get(program_url)
        if existing:
            title = existing["showName"]
        if show_key(title) in self.excluded_names:
            self.logger.info("Skipping WWOZ show already covered elsewhere: %s", title)
            return

        host = program.css(".field-name-field-hosted-by .field-item")
        image = program.css(".field-name-field-lead-image img::attr(src)").get()
        description = program_description(
            response.css('meta[property="og:description"]::attr(content)').get(default="")
        )
        airtime = program.xpath("./div[@class='content']/div[1]/text()").get(default="")
        times = AIRTIME_RANGE.search(airtime)
        try:
            start, end = map(parse_time, times.groups()) if times else (None, None)
            duration = (end - start).seconds if times else 0
        except ValueError:
            duration = 0
            self.logger.warning("Invalid WWOZ program airtime at %s", response.url)
        yield ShowItem(
            showName=title,
            source=SOURCE,
            img=response.urljoin(image) if image else None,
            desc=description,
            host=text_of(host[0]) if host else None,
            internal_link=program_url,
            ext_link=None,
            email=None,
            duration=duration,
        )


class WwozEpisodesSpider(WwozArchiveSpider):
    name = "wwoz_episodes"
    custom_settings = {**WWOZ_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def parse_archive(self, response):
        known = {
            (row["show_id"], row["ep_date"])
            for row in self.db.get_episode_dates_by_source(SOURCE)
        }
        for recording in self.archive_recordings(response):
            edition = series_edition(recording.program_url)
            if edition:
                show = self.shows_by_name.get(edition[0].name)
            else:
                show = self.existing_shows.get(recording.program_url)
            if not show or show_key(show["showName"]) in self.excluded_names:
                continue
            key = (show["id"], recording.ep_date)
            if key in known:
                continue
            known.add(key)
            yield scrapy.Request(
                recording.audio_url,
                headers={"Range": "bytes=0-1", "Accept-Encoding": "identity"},
                meta={
                    "download_maxsize": 65536,
                    "dont_redirect": True,
                    "handle_httpstatus_list": REDIRECT_STATUSES,
                },
                callback=self.parse_audio,
                errback=self.audio_failed,
                cb_kwargs={"show_id": show["id"], "recording": recording, "redirects": 0},
            )

    def parse_audio(self, response, show_id, recording, redirects):
        if response.status in REDIRECT_STATUSES:
            location = response.headers.get(b"Location", b"").decode("latin-1")
            try:
                target = urlsplit(response.urljoin(location))
            except ValueError:
                target = None
            if (
                location and redirects < 3 and target and target.scheme == "https"
                and target.netloc in {AUDIO_HOST, f"{AUDIO_HOST}:443"}
            ):
                yield response.request.replace(
                    url=target._replace(netloc=AUDIO_HOST).geturl(),
                    cb_kwargs={"show_id": show_id, "recording": recording, "redirects": redirects + 1},
                )
            else:
                self.logger.warning("Unexpected WWOZ audio redirect for %s", recording.audio_url)
            return

        content_type = response.headers.get(b"Content-Type", b"").split(b";", 1)[0].strip().lower()
        size = CONTENT_RANGE.fullmatch(response.headers.get(b"Content-Range", b""))
        if response.status != 206 or content_type != b"audio/mpeg" or len(response.body) != 2 or not size:
            self.logger.warning("Invalid WWOZ byte-range response for %s", recording.audio_url)
            return
        file_size = int(size[1])
        if not 2 <= file_size <= 2_147_483_647:
            self.logger.warning("Invalid WWOZ recording size for %s", recording.audio_url)
            return
        episode = EpisodeItem(show_id=show_id, ep_date=recording.ep_date, mp3=recording.audio_url, file_size=file_size)
        edition = series_edition(recording.program_url)
        if edition:
            episode["broadcast_host"] = edition[1]
        yield episode

    def audio_failed(self, failure):
        recording = failure.request.cb_kwargs["recording"]
        self.logger.warning("WWOZ audio probe failed for %s: %s", recording.audio_url, failure.getErrorMessage())
