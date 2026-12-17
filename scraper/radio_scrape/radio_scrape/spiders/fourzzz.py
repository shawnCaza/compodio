from collections import defaultdict
from datetime import datetime, timedelta
import json
import re
from urllib.parse import urlsplit
from zoneinfo import ZoneInfo

import scrapy
from scrapy import Selector

from radio_scrape.radio_scrape.archive_audio import mp3_range_request, mp3_range_size
from radio_scrape.radio_scrape.description_format import format_description
from radio_scrape.radio_scrape.episode_rotation import episode_requests, invalid_archive
from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_key


SOURCE = "4zzz"
STATION = "www.4zzz.org.au"
ORIGIN = f"https://{STATION}"
DIRECTORY = f"{ORIGIN}/programs"
AUDIO_HOST = "undead.4zzz.fm"
BRISBANE = ZoneInfo("Australia/Brisbane")
TORONTO = ZoneInfo("America/Toronto")
PROGRAM_PATH = re.compile(r"/program/([a-z0-9][a-z0-9-]*)/?")
STATE_ASSIGNMENT = re.compile(r"\bwindow\.__STATE__\s*=\s*")
FOURZZZ_SETTINGS = {
    "USER_AGENT": "Compodio (https://www.compodio.com)",
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 2,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "COOKIES_ENABLED": False,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
    "TELNETCONSOLE_ENABLED": False,
}


def page_state(response):
    for script in response.xpath('//script[contains(text(), "window.__STATE__")]/text()').getall():
        assignment = STATE_ASSIGNMENT.search(script)
        if assignment:
            try:
                state, _ = json.JSONDecoder().raw_decode(script[assignment.end():])
            except ValueError:
                continue
            if isinstance(state, dict):
                return state
    return {}


def program_url(value):
    parts = urlsplit(value)
    path = PROGRAM_PATH.fullmatch(parts.path)
    if (parts.scheme, parts.netloc) == ("https", STATION) and path:
        return f"{ORIGIN}/program/{path[1]}"
    return None


def program_details(response, slug):
    page = (page_state(response).get("programs") or {}).get(slug) or {}
    program = page.get("program") or {}
    title = program.get("name") or ""
    if title and program.get("defaultFirstAiredGuide") == "fm" and not any(
        marker in title.casefold() for marker in ("syndicated", "(encore)", "rebroadcast")
    ):
        return program, page.get("episodes") or {}
    return {}, {}


def recordings(episodes, now):
    seen = set()
    for episode in episodes.values():
        if not isinstance(episode, dict):
            continue
        duration = episode.get("duration")
        try:
            start = datetime.strptime(episode.get("start", ""), "%Y-%m-%d %H:%M:%S").replace(tzinfo=BRISBANE)
        except (TypeError, ValueError):
            continue
        if (
            start.minute or start.second or not isinstance(duration, int) or duration <= 0
            or start + timedelta(seconds=duration) > now or start in seen
        ):
            continue
        local = start.astimezone(TORONTO)
        if local.fold:
            continue
        seen.add(start)
        # The station's public player uses the local start hour for FM replay filenames.
        yield local.replace(tzinfo=None), f"https://{AUDIO_HOST}/4zzz/{start:%Y-%m-%d-%H}-00.mp3"


def excluded_names(db):
    return {
        show_key(row["showName"])
        for row in db.get_show_names_from_other_sources(SOURCE)
        if row["showName"]
    }


class FourzzzShowsSpider(scrapy.Spider):
    name = "fourzzz_shows"
    allowed_domains = [STATION]
    start_urls = [DIRECTORY]
    custom_settings = {**FOURZZZ_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def parse(self, response):
        db = MySQL()
        self.now = datetime.now(BRISBANE)
        self.excluded = excluded_names(db)
        self.existing = {
            program_url(row["internal_link"] or ""): row for row in db.get_shows_by_source(SOURCE)
        }
        guide = (page_state(response).get("programsFM") or {}).get("items") or []
        if not guide:
            self.logger.warning("No programs found in 4ZZZ's FM guide")
        seen = set()
        for entry in guide:
            slug = entry.get("slug") or ""
            url = program_url(f"{ORIGIN}/program/{slug}")
            if url and url not in seen and show_key(entry.get("name") or "") not in self.excluded:
                seen.add(url)
                yield scrapy.Request(url, self.parse_show, cb_kwargs={"slug": slug})

    def parse_show(self, response, slug):
        program, episodes = program_details(response, slug)
        if not program or show_key(program["name"]) in self.excluded or not next(recordings(episodes, self.now), None):
            return
        url = program_url(response.url)
        if not url:
            return
        description = Selector(text=program.get("description") or "")
        text = format_description(description.css("body"))
        email = description.css('a[href^="mailto:"]::attr(href)').get()
        image = program.get("profileImageUrl") or program.get("bannerImageUrl")
        if image:
            parts = urlsplit(image)
            if (parts.scheme, parts.netloc) != ("https", "amrap-pages-image.s3.amazonaws.com") or len(image) > 200:
                image = None
        website = program.get("url") or ""
        durations = {
            slot.get("duration") for slot in program.get("schedule") or []
            if slot.get("guideId") == "fm" and isinstance(slot.get("duration"), int) and slot["duration"] > 0
        }
        title = self.existing.get(url, {}).get("showName", program["name"])
        yield ShowItem(
            showName=title[:250], source=SOURCE, img=image, desc=text,
            host=(program.get("broadcasters") or "").strip()[:150] or None, internal_link=url,
            ext_link=website if urlsplit(website).scheme in {"http", "https"} and len(website) <= 250 else None,
            email=email.removeprefix("mailto:").partition("?")[0][:150] if email else None,
            duration=next(iter(durations)) if len(durations) == 1 else 0,
        )


class FourzzzEpisodesSpider(scrapy.Spider):
    name = "fourzzz_episodes"
    allowed_domains = [STATION, AUDIO_HOST]
    custom_settings = {**FOURZZZ_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def start_requests(self):
        db = MySQL()
        self.now = datetime.now(BRISBANE)
        self.excluded = excluded_names(db)
        known = defaultdict(set)
        for row in db.get_episode_dates_by_source(SOURCE):
            known[row["show_id"]].add(row["ep_date"])
        candidates = []
        for show in db.get_shows_by_source(SOURCE):
            url = program_url(show["internal_link"] or "")
            if url and show_key(show["showName"]) not in self.excluded:
                request = scrapy.Request(url, self.parse, cb_kwargs={
                    "slug": url.rsplit("/", 1)[-1],
                    "show_id": show["id"],
                    "known_dates": known[show["id"]],
                })
                candidates.append((show["id"], request))
        yield from episode_requests(self, SOURCE, candidates)

    def parse(self, response, slug, show_id, known_dates):
        program, episodes = program_details(response, slug)
        if not program or show_key(program["name"]) in self.excluded:
            if not program:
                invalid_archive(response)
            return
        for ep_date, url in recordings(episodes, self.now):
            if ep_date not in known_dates:
                yield mp3_range_request(url, self.parse_audio, show_id=show_id, ep_date=ep_date)

    def parse_audio(self, response, show_id, ep_date):
        file_size = mp3_range_size(response)
        if file_size is not None:
            yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url, file_size=file_size)
