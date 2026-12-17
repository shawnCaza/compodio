"""Radio Z's public seven-day replay library and editorial programme profiles."""
from collections import defaultdict
from datetime import datetime, timedelta, timezone
import json
import re
from urllib.parse import urlsplit
from zoneinfo import ZoneInfo

import scrapy
from scrapy import Selector
from w3lib.html import remove_tags

from radio_scrape.radio_scrape.archive_audio import audio_range_size, mp3_range_request
from radio_scrape.radio_scrape.episode_rotation import episode_requests, invalid_archive
from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_key

SOURCE = "radioz"
BASE = "https://www.radio-z.net"
MEDIA_HOST = "radio-z.s3-cdn.welocal.cloud"
ZONE = ZoneInfo("Europe/Berlin")
TORONTO = ZoneInfo("America/Toronto")
ARCHIVE_DAYS = 7
RADIOZ_SETTINGS = {
    "USER_AGENT": "Compodio (https://www.compodio.com)",
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 2,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "COOKIES_ENABLED": False,
    "TELNETCONSOLE_ENABLED": False,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
}


def inline_data(response, name, following):
    match = re.search(r"var " + name + r"=(.*?);\s*var " + following, response.text, re.S)
    return json.loads(match[1]) if match else {}


def elements(page):
    for block in page.get("blocks", []):
        yield from block.get("elements", [])


def programme_links(menus):
    result = {}
    for section in menus.get("primary", []):
        if section.get("label") != "Programm":
            continue
        for category in section.get("items", []):
            if category.get("label") not in {"International", "Wort", "Musik"}:
                continue
            for programme in category.get("items", []):
                url = programme.get("url", "")
                parts = urlsplit(url)
                if (parts.scheme, parts.netloc) == ("https", "www.radio-z.net") and not parts.query:
                    result[show_key(programme["label"])] = (programme["label"], url)
    return result


def recordings(podcast, now):
    for episode in podcast.get("episodes", []):
        if episode.get("type") != "audio" or episode.get("duration_seconds", 0) <= 0:
            continue
        try:
            date = episode["date"]
            published = datetime(*(int(date[k]) for k in ("y", "m", "d", "h", "i", "s")),
                                 tzinfo=timezone.utc if date.get("utc") else ZONE)
            if published.fold or not now - timedelta(days=ARCHIVE_DAYS) < published < now - timedelta(minutes=15):
                continue
            sources = episode.get("sources")
            if sources is None:
                player = Selector(text=episode["player"]["html"])
                sources = json.loads(player.css("[data-vjs_setup]::attr(data-vjs_setup)").get(default="{}")).get("sources", [])
        except (KeyError, ValueError, TypeError):
            continue
        for source in sources:
            audio = source.get("src", "")
            parts = urlsplit(audio)
            if (source.get("type") != "audio/mp4" or (parts.scheme, parts.netloc) != ("https", MEDIA_HOST)
                    or not re.fullmatch(r"/media/[a-z0-9]+/[a-z0-9]+/audios/[0-9]+\.m4a", parts.path)
                    or parts.query or parts.fragment or len(audio) > 300):
                continue
            local = published.astimezone(TORONTO)
            if not local.fold:
                yield local.replace(tzinfo=None), audio
            break


def programme_info(page, podcast):
    description = "\n".join(el.get("data", {}).get("text", "") for el in elements(page)
                            if el.get("subtype") == "html")
    if not remove_tags(description).strip():
        return None
    image = podcast.get("image") or {}
    media_id = image.get("media_id", "")
    # The programme's own player cover, rather than the generic og:image station logo.
    artwork = (f"{BASE}/storage/thumbs/600x600c/{media_id}.webp"
               if re.fullmatch(r"[a-z0-9]+", media_id) else None)
    return description[:4000], artwork


class RadiozArchiveSpider(scrapy.Spider):
    allowed_domains = ["www.radio-z.net", MEDIA_HOST]

    def start_requests(self):
        db = MySQL()
        self.now = datetime.now(timezone.utc)
        self.shows = {show_key(r["showName"]): r for r in db.get_shows_by_source(SOURCE)}
        self.excluded = {show_key(r["showName"]) for r in db.get_show_names_from_other_sources(SOURCE) if r["showName"]}
        self.known = defaultdict(set)
        for row in db.get_episode_dates_by_source(SOURCE):
            self.known[row["show_id"]].add(row["ep_date"])
        self.seen_audio = set()
        yield scrapy.Request(f"{BASE}/mediathek/podcast", self.parse)

    def parse(self, response):
        links = programme_links(inline_data(response, "soylent_menus", "soylent_features"))
        page = inline_data(response, "soylent_page_data", "soylent_footer")
        seen = set()
        candidates = []
        for el in elements(page):
            if el.get("subtype") != "podcastGrid":
                continue
            for podcast in el.get("data", {}).get("podcasts", []):
                key = show_key(podcast.get("title", ""))
                api = podcast.get("api_url", "")
                if (key not in links or key in self.excluded or key in seen
                        or not re.fullmatch(r"/data/soylent/podcast_data_[0-9]+\.json", api)):
                    continue
                seen.add(key)
                request = scrapy.Request(BASE + api, self.parse_library, cb_kwargs={"key": key, "profile": links[key]})
                if isinstance(self, RadiozEpisodesSpider):
                    if key in self.shows:
                        candidates.append((self.shows[key]["id"], request))
                else:
                    yield request
        yield from episode_requests(self, SOURCE, candidates)

    def parse_library(self, response, key, profile):
        data = response.json()
        podcast = data.get("podcast", {})
        if data.get("success") is not True or show_key(podcast.get("title", "")) != key:
            invalid_archive(response)
            return
        available = list(recordings(podcast, self.now))
        if available:
            yield from self.accept_programme(key, profile, podcast, available)


class RadiozShowsSpider(RadiozArchiveSpider):
    name = "radioz_shows"
    custom_settings = {**RADIOZ_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def accept_programme(self, key, profile, podcast, available):
        yield scrapy.Request(profile[1], self.parse_programme,
                             cb_kwargs={"key": key, "title": profile[0], "podcast": podcast})

    def parse_programme(self, response, key, title, podcast):
        page = inline_data(response, "soylent_page_data", "soylent_footer")
        details = programme_info(page, podcast)
        if details is None or show_key(page.get("title", "")) != key:
            return
        description, image = details
        yield ShowItem(showName=self.shows.get(key, {}).get("showName", title)[:250], source=SOURCE,
                       img=image, desc=description, internal_link=response.url, host=None,
                       ext_link=None, email=None, duration=None)


class RadiozEpisodesSpider(RadiozArchiveSpider):
    name = "radioz_episodes"
    custom_settings = {**RADIOZ_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def accept_programme(self, key, profile, podcast, available):
        show = self.shows.get(key)
        if show is None:
            return
        for ep_date, audio in available:
            if ep_date in self.known[show["id"]] or audio in self.seen_audio:
                continue
            self.known[show["id"]].add(ep_date)
            self.seen_audio.add(audio)
            yield mp3_range_request(audio, self.parse_audio, show_id=show["id"], ep_date=ep_date)

    def parse_audio(self, response, show_id, ep_date):
        size = audio_range_size(response, b"audio/mp4")
        if size is not None:
            yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url, file_size=size)
