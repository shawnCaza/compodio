from collections import defaultdict
from datetime import datetime
import json
import re
from urllib.parse import urlsplit
from zoneinfo import ZoneInfo

import scrapy

from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_key


SOURCE = "rinse"
ORIGIN = "https://www.rinse.fm"
DIRECTORY_URL = f"{ORIGIN}/api/query/v1/shows/filter?channel=uk&offset="
RINSE_SETTINGS = {
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 2,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
    "TELNETCONSOLE_ENABLED": False,
}
LONDON = ZoneInfo("Europe/London")
TORONTO = ZoneInfo("America/Toronto")
SHOW_PATH = re.compile(r"/shows/([a-z0-9][a-z0-9-]*)/?\Z")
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


def broadcast_date(episode):
    # The date portion of episodeTime is unrelated to the original broadcast.
    # Prefer the local date and time in the public URL or episode title.
    slug_date = BROADCAST_SLUG.search(episode["slug"])
    title_date = BROADCAST_TITLE.search(episode.get("title") or "")
    try:
        if slug_date:
            local_time = datetime.strptime(slug_date[1], "%d-%m-%Y-%H%M").replace(tzinfo=LONDON)
        elif title_date:
            local_time = datetime.strptime(
                f"{title_date[1]} {title_date[2]}", "%d/%m/%Y %H:%M"
            ).replace(tzinfo=LONDON)
        else:
            date = datetime.fromisoformat(episode["episodeDate"])
            time = datetime.fromisoformat(episode["episodeTime"])
            if date.tzinfo is None or time.tzinfo is None:
                return None
            local_time = datetime.combine(
                date.astimezone(LONDON).date(), time.astimezone(LONDON).time(), tzinfo=LONDON
            )
    except (KeyError, TypeError, ValueError):
        return None
    return local_time.astimezone(TORONTO).replace(tzinfo=None)


def show_archive(response, slug):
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
        urlsplit(href).path.removeprefix("/episodes/").strip("/")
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
                show = show or entry
            if entry["__typename"] != "episode_Entry" or entry_slug not in visible_episodes:
                continue
            if entry.get("isRebroadcast") or not entry.get("fileUrl"):
                continue
            audio = urlsplit(entry["fileUrl"])
            if (audio.scheme, audio.netloc) != ("https", "replay.rinse.fm"):
                continue
            if not audio.path.startswith("/uk/") or not audio.path.lower().endswith(".mp3"):
                continue
            ep_date = broadcast_date(entry)
            if ep_date is not None:
                episodes.setdefault(ep_date, entry)

    return show, sorted(episodes.items(), reverse=True)


def existing_show_names(db):
    return {
        show_key(row["showName"])
        for row in db.get_show_names_from_other_sources(SOURCE)
        if row["showName"]
    }


class RinseShowsSpider(scrapy.Spider):
    name = "rinse_shows"
    allowed_domains = ["rinse.fm"]
    custom_settings = {**RINSE_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def start_requests(self):
        self.excluded_names = existing_show_names(MySQL())
        self.seen_slugs = set()
        yield scrapy.Request(f"{DIRECTORY_URL}0", callback=self.parse_directory, cb_kwargs={"offset": 0})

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
            if not any(channel.get("slug") == "uk" for channel in entry.get("channel") or []):
                continue
            yield scrapy.Request(f"{ORIGIN}/shows/{slug}", callback=self.parse, cb_kwargs={"slug": slug})

        if len(self.seen_slugs) > previous_count:
            yield scrapy.Request(
                f"{DIRECTORY_URL}{offset + 1}", callback=self.parse_directory, cb_kwargs={"offset": offset + 1}
            )
        else:
            self.crawler.stats.set_value("rinse/directory_shows", len(self.seen_slugs))

    def parse(self, response, slug):
        show, episodes = show_archive(response, slug)
        if not show or not episodes:
            self.logger.debug("No supported Rinse UK audio at %s", response.url)
            return
        if show_key(show["title"]) in self.excluded_names:
            self.logger.info("Skipping Rinse show already covered elsewhere: %s", show["title"])
            return
        duration = episodes[0][1].get("episodeLength")
        yield ShowItem(
            showName=show["title"],
            source=SOURCE,
            img=response.css('meta[property="og:image"]::attr(content)').get(),
            desc=show.get("extract") or "",
            host=None,
            internal_link=response.url,
            ext_link=None,
            email=None,
            duration=duration * 60 if isinstance(duration, int) and duration > 0 else 0,
        )


class RinseEpisodesSpider(scrapy.Spider):
    name = "rinse_episodes"
    allowed_domains = ["rinse.fm"]
    custom_settings = {**RINSE_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def start_requests(self):
        db = MySQL()
        excluded_names = existing_show_names(db)
        recorded_dates = defaultdict(set)
        for episode in db.get_episode_dates_by_source(SOURCE):
            recorded_dates[episode["show_id"]].add(episode["ep_date"])
        for show in db.get_shows_by_source(SOURCE):
            url = urlsplit(show["internal_link"] or "")
            path = SHOW_PATH.fullmatch(url.path)
            if (url.scheme, url.netloc) == ("https", "www.rinse.fm") and path and (
                show_key(show["showName"]) not in excluded_names
            ):
                yield scrapy.Request(
                    f"{ORIGIN}/shows/{path[1]}",
                    cb_kwargs={
                        "slug": path[1],
                        "show_id": show["id"],
                        "recorded_dates": recorded_dates[show["id"]],
                    },
                )

    def parse(self, response, slug, show_id, recorded_dates):
        show, episodes = show_archive(response, slug)
        if not show or not episodes:
            self.logger.warning("Missing Rinse UK archive at %s", response.url)
            return
        for ep_date, episode in episodes:
            if ep_date in recorded_dates:
                continue
            yield scrapy.Request(
                episode["fileUrl"], method="HEAD", meta={"dont_redirect": True},
                callback=self.parse_audio, cb_kwargs={"show_id": show_id, "ep_date": ep_date},
            )

    def parse_audio(self, response, show_id, ep_date):
        content_type = response.headers.get(b"Content-Type", b"").split(b";", 1)[0].strip().lower()
        length = response.headers.get(b"Content-Length", b"")
        if response.status != 200 or content_type != b"audio/mpeg" or not length.isdigit() or int(length) < 1:
            self.logger.warning("Missing Rinse MP3 or byte length at %s", response.url)
            return
        yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url, file_size=int(length))
