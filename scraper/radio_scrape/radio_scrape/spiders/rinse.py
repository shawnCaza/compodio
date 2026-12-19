from collections import defaultdict
from datetime import datetime, timedelta
import json
import re
from urllib.parse import unquote, urlsplit
from zoneinfo import ZoneInfo

import scrapy
from w3lib.url import safe_url_string

from radio_scrape.radio_scrape.description_format import format_description, plain_description
from radio_scrape.radio_scrape.episode_rotation import episode_requests, invalid_archive
from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_key


SOURCE = "rinse"
ORIGIN = "https://www.rinse.fm"
DIRECTORY_URL = f"{ORIGIN}/api/query/v1/shows/filter"
RINSE_SETTINGS = {
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 2,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
    "TELNETCONSOLE_ENABLED": False,
}
LONDON = ZoneInfo("Europe/London")
PARIS = ZoneInfo("Europe/Paris")
TORONTO = ZoneInfo("America/Toronto")
RECENT_EPISODE_WINDOW = timedelta(days=60)
LONG_SHOW_HISTORY = timedelta(days=730)
MIN_EPISODES_FOR_REGULAR_SCHEDULE = 12
REGULAR_GAP_RANGE = (2, 21)
MIN_REGULAR_GAP_RATIO = 0.7
SHOW_PATH = re.compile(r"/shows/([^\W_](?:[^\W_]|-)*)/?\Z")
PAGE_CHUNK = re.compile(r"self\.__next_f\.push\((.*)\)\s*\Z", re.DOTALL)
PAGE_RECORD = re.compile(r"[0-9a-f]+:([\[{].*)\Z")
BROADCAST_SLUG = re.compile(r"-(\d{2}-\d{2}-\d{4}-\d{4})(?:-\d+)?$")
BROADCAST_TITLE = re.compile(r"(\d{2}/\d{2}/\d{4}) - (\d{2}:\d{2})\s*$")


def page_entries(value):
    if isinstance(value, dict):
        if value.get("__typename") in {"show_Entry", "episode_Entry"}:
            yield value
        for child in value.values():
            yield from page_entries(child)
    elif isinstance(value, list):
        for child in value:
            yield from page_entries(child)


def broadcast_date(episode, station_timezone=LONDON):
    # The date portion of episodeTime is unrelated to the original broadcast.
    # Prefer the local date and time in the public URL or episode title.
    slug_date = BROADCAST_SLUG.search(episode["slug"])
    title_date = BROADCAST_TITLE.search(episode.get("title") or "")
    try:
        if slug_date:
            local_time = datetime.strptime(slug_date[1], "%d-%m-%Y-%H%M").replace(tzinfo=station_timezone)
        elif title_date:
            local_time = datetime.strptime(
                f"{title_date[1]} {title_date[2]}", "%d/%m/%Y %H:%M"
            ).replace(tzinfo=station_timezone)
        else:
            date = datetime.fromisoformat(episode["episodeDate"])
            time = datetime.fromisoformat(episode["episodeTime"])
            if date.tzinfo is None or time.tzinfo is None:
                return None
            local_time = datetime.combine(
                date.astimezone(station_timezone).date(),
                time.astimezone(station_timezone).time(),
                tzinfo=station_timezone,
            )
    except (KeyError, TypeError, ValueError):
        return None
    return local_time.astimezone(TORONTO).replace(tzinfo=None)


def show_archive(response, slug, channel="uk", station_timezone=LONDON):
    # The server renders the episode links and supplies the associated media in
    # Next.js Flight chunks. Join them before decoding complete records.
    chunks = []
    for script in response.xpath('//script[contains(text(), "self.__next_f.push")]/text()').getall():
        match = PAGE_CHUNK.fullmatch(script.strip())
        if not match:
            continue
        try:
            chunk = json.loads(match[1])
        except ValueError:
            continue
        if isinstance(chunk, list) and len(chunk) == 2 and chunk[0] == 1 and isinstance(chunk[1], str):
            chunks.append(chunk[1])

    visible_episodes = {
        unquote(urlsplit(href).path).removeprefix("/episodes/").strip("/")
        for href in response.css('a[href^="/episodes/"]::attr(href)').getall()
    }
    show = None
    episodes = {}
    for line in "".join(chunks).split("\n"):
        record = PAGE_RECORD.fullmatch(line)
        if not record:
            continue
        try:
            value = json.loads(record[1])
        except ValueError:
            continue
        for entry in page_entries(value):
            entry_slug = entry.get("slug")
            if entry["__typename"] == "show_Entry" and entry_slug == slug and entry.get("title"):
                if show is None:
                    show = dict(entry)
                else:
                    # Flight records can contain multiple projections of the same
                    # show. A sparse first occurrence must not hide later prose.
                    for key, value in entry.items():
                        if value and not show.get(key):
                            show[key] = value
            if entry["__typename"] != "episode_Entry" or entry_slug not in visible_episodes:
                continue
            if entry.get("isRebroadcast") or not entry.get("fileUrl"):
                continue
            audio = urlsplit(entry["fileUrl"])
            if (audio.scheme, audio.netloc) != ("https", "replay.rinse.fm"):
                continue
            if not audio.path.startswith(f"/{channel}/") or not audio.path.lower().endswith(".mp3"):
                continue
            if len(safe_url_string(entry["fileUrl"])) > 300:
                continue
            ep_date = broadcast_date(entry, station_timezone)
            if ep_date is not None:
                episodes.setdefault(ep_date, entry)

    return show, sorted(episodes.items(), reverse=True)


def show_description(response, show):
    extract = show.get("extract")
    if isinstance(extract, str) and plain_description(extract):
        return plain_description(extract)

    # The station renders longer programme/artist biographies under About.
    # Only take prose in that section, not releases, genres, or episode notes.
    for heading in response.xpath(
        '//*[self::h2 or self::h3 or self::h4][normalize-space(.)="About"]'
    ):
        paragraphs = []
        for sibling in heading.xpath("following-sibling::*"):
            if sibling.root.tag in {"h1", "h2", "h3", "h4", "h5", "h6"} or sibling.css(
                "h1, h2, h3, h4, h5, h6"
            ):
                break
            if sibling.root.tag == "p":
                paragraphs.append(sibling)
            elif sibling.root.tag == "div":
                paragraphs.extend(sibling.css("p"))
        prose = []
        for paragraph in paragraphs:
            # Ignore metadata embedded inside About (not just sections after it).
            if paragraph.xpath("ancestor-or-self::*[@hidden or @aria-hidden='true' or self::nav or self::aside or self::footer]"):
                continue
            if any(
                re.match(r"^(?:genres?|themes?|tags?|categor(?:y|ies)|hosts?|social|links?)(?:[-_]|$)", name, re.I)
                for element in paragraph.xpath("ancestor-or-self::*")
                for name in element.attrib.get("class", "").split()
            ):
                continue
            if paragraph.xpath(".//a") and not paragraph.xpath(".//text()[normalize-space() and not(ancestor::a)]"):
                continue
            text = format_description([paragraph])
            if not text or re.match(
                r"^(?:(?:genres?|themes?|tags?|categor(?:y|ies)|hosts?)\s*:|hosted by\b|presented by\b)", text, re.I
            ):
                continue
            prose.append(text)
        if prose:
            return "\n\n".join(prose)
    return ""


def show_hosts(show):
    """Use explicit host fields only; the show title need not be a person."""
    hosts = show.get("hosts") or show.get("host") or []
    if not isinstance(hosts, list):
        hosts = [hosts]
    names = []
    for host in hosts:
        name = (host.get("name") or host.get("title")) if isinstance(host, dict) else host
        if isinstance(name, str) and name.strip():
            names.append(" ".join(name.split()))
    return ", ".join(dict.fromkeys(names))[:150] or None


def existing_show_names(db, source=SOURCE):
    return {
        show_key(row["showName"])
        for row in db.get_show_names_from_other_sources(source)
        if row["showName"]
    }


def qualifies_as_ongoing(episodes, today=None):
    if not episodes:
        return False

    today = today or datetime.now(TORONTO).date()
    episode_dates = sorted(
        episode_date.date() if isinstance(episode_date, datetime) else episode_date
        for episode_date, _ in episodes
    )
    if episode_dates[-1] < today - RECENT_EPISODE_WINDOW:
        return False

    if episode_dates[-1] - episode_dates[0] >= LONG_SHOW_HISTORY:
        return True

    gaps = [(later - earlier).days for earlier, later in zip(episode_dates, episode_dates[1:])]
    regular_gaps = sum(REGULAR_GAP_RANGE[0] <= gap <= REGULAR_GAP_RANGE[1] for gap in gaps)
    return (
        len(episode_dates) >= MIN_EPISODES_FOR_REGULAR_SCHEDULE
        and gaps
        and regular_gaps / len(gaps) >= MIN_REGULAR_GAP_RATIO
    )


class RinseChannelSpider(scrapy.Spider):
    allowed_domains = ["rinse.fm"]
    source = SOURCE
    channel = "uk"
    station_timezone = LONDON


class RinseShowsSpider(RinseChannelSpider):
    name = "rinse_shows"
    custom_settings = {**RINSE_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def start_requests(self):
        self.excluded_names = existing_show_names(MySQL(), self.source)
        self.seen_slugs = set()
        yield self.directory_request(0)

    def directory_request(self, offset):
        return scrapy.Request(
            f"{DIRECTORY_URL}?channel={self.channel}&offset={offset}",
            callback=self.parse_directory, cb_kwargs={"offset": offset},
        )

    def parse_directory(self, response, offset):
        entries = response.json()["entries"]
        previous_count = len(self.seen_slugs)
        for entry in entries:
            slug = entry.get("slug")
            title = entry.get("title")
            if not slug or slug in self.seen_slugs or not SHOW_PATH.fullmatch(f"/shows/{slug}"):
                continue
            self.seen_slugs.add(slug)
            if not title or show_key(title) in self.excluded_names:
                continue
            if not any(channel.get("slug") == self.channel for channel in entry.get("channel") or []):
                continue
            yield scrapy.Request(f"{ORIGIN}/shows/{slug}", callback=self.parse, cb_kwargs={"slug": slug})

        if len(self.seen_slugs) > previous_count:
            yield self.directory_request(offset + 1)
        else:
            self.crawler.stats.set_value(f"{self.source}/directory_shows", len(self.seen_slugs))

    def parse(self, response, slug):
        show, episodes = show_archive(response, slug, self.channel, self.station_timezone)
        if not show or not episodes:
            self.logger.debug("No supported Rinse %s audio at %s", self.channel, response.url)
            return
        if not qualifies_as_ongoing(episodes):
            self.logger.info("Skipping inactive or irregular Rinse show: %s", show["title"])
            return
        if show_key(show["title"]) in self.excluded_names:
            self.logger.info("Skipping Rinse show already covered elsewhere: %s", show["title"])
            return
        duration = episodes[0][1].get("episodeLength")
        yield ShowItem(
            showName=show["title"],
            source=self.source,
            img=show_artwork(response),
            desc=show_description(response, show),
            host=show_hosts(show),
            internal_link=response.url,
            ext_link=None,
            email=None,
            duration=duration * 60 if isinstance(duration, int) and duration > 0 else 0,
        )


class RinseEpisodesSpider(RinseChannelSpider):
    name = "rinse_episodes"
    allowed_domains = ["rinse.fm"]
    custom_settings = {**RINSE_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def start_requests(self):
        db = MySQL()
        excluded_names = existing_show_names(db, self.source)
        recorded_dates = defaultdict(set)
        for episode in db.get_episode_dates_by_source(self.source):
            recorded_dates[episode["show_id"]].add(episode["ep_date"])
        candidates = []
        for show in db.get_shows_by_source(self.source):
            url = urlsplit(show["internal_link"] or "")
            path = SHOW_PATH.fullmatch(unquote(url.path))
            if (url.scheme, url.netloc) == ("https", "www.rinse.fm") and path and (
                show_key(show["showName"]) not in excluded_names
            ):
                request = scrapy.Request(
                    f"{ORIGIN}/shows/{path[1]}",
                    cb_kwargs={
                        "slug": path[1],
                        "show_id": show["id"],
                        "recorded_dates": recorded_dates[show["id"]],
                    },
                )
                candidates.append((show["id"], request))
        yield from episode_requests(self, self.source, candidates)

    def parse(self, response, slug, show_id, recorded_dates):
        show, episodes = show_archive(response, slug, self.channel, self.station_timezone)
        if not show or not episodes:
            self.logger.warning("Missing Rinse %s archive at %s", self.channel, response.url)
            if not show:
                invalid_archive(response)
            return
        if not qualifies_as_ongoing(episodes):
            self.logger.info("Skipping episodes for inactive or irregular Rinse show at %s", response.url)
            return
        for ep_date, episode in episodes:
            if ep_date in recorded_dates:
                continue
            yield scrapy.Request(
                episode["fileUrl"], method="HEAD", meta={"dont_redirect": True},
                callback=self.parse_audio,
                cb_kwargs={"show_id": show_id, "ep_date": ep_date, "source_title": episode.get("title")},
            )

    def parse_audio(self, response, show_id, ep_date, source_title=None):
        content_type = response.headers.get(b"Content-Type", b"").split(b";", 1)[0].strip().lower()
        length = response.headers.get(b"Content-Length", b"")
        if response.status != 200 or content_type != b"audio/mpeg" or not length.isdigit() or not 1 <= int(length) <= 2_147_483_647:
            self.logger.warning("Missing Rinse MP3 or byte length at %s", response.url)
            return
        yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url,
                          file_size=int(length), source_title=source_title)


def show_artwork(response):
    value = response.css('meta[property="og:image"]::attr(content)').get()
    if value and urlsplit(value).path != "/og-image.png":
        return value
    return None
