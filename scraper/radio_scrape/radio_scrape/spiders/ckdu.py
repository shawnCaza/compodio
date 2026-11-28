from collections import defaultdict
from datetime import date, datetime, time, timedelta
from urllib.parse import quote, urlencode, urlsplit
from zoneinfo import ZoneInfo

import scrapy

from radio_scrape.radio_scrape.archive_audio import mp3_range_request, mp3_range_size
from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_key


SOURCE = "ckdu"
API_HOST = "api.ckdu.ca"
API_URL = f"https://{API_HOST}/api/graphql/v1"
AUDIO_HOST = "ckdu-production.s3.amazonaws.com"
SHOW_ORIGIN = "https://www.ckdu.ca"
HALIFAX = ZoneInfo("America/Halifax")
RECENT_DAYS = 90
DIRECTORY_FIELDS = "id name syndicated mostRecentAudioAirDate"
DETAIL_FIELDS = "id name description imageUrl website email audioEpisodes{id airDate audioUrl}"
GENERIC_ARTWORK = {"ckduboard_square.jpg", "ckduboard2_square.jpg", "mic_headphones_square.jpg"}
CKDU_SETTINGS = {
    "USER_AGENT": "Compodio (https://www.compodio.com)",
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 2,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "COOKIES_ENABLED": False,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
    "TELNETCONSOLE_ENABLED": False,
}


def api_request(query, callback, **kwargs):
    return scrapy.Request(f"{API_URL}?{urlencode({'query': query})}", callback, **kwargs)


def calendar_date(value):
    try:
        return date.fromisoformat(value)
    except (TypeError, ValueError):
        return None


def audio_url(value):
    if not value or len(value) > 300:
        return None
    parts = urlsplit(value)
    if (parts.scheme, parts.netloc) != ("https", AUDIO_HOST) or parts.query or parts.fragment:
        return None
    if parts.path.startswith("/uploads/") and parts.path.lower().endswith(".mp3"):
        encoded = quote(value, safe=":/%+")
        if len(encoded) <= 300:
            return encoded
    return None


def recordings(detail, today):
    seen_dates = set()
    seen_urls = set()
    for episode in detail.get("audioEpisodes") or []:
        airing = calendar_date(episode.get("airDate"))
        url = audio_url(episode.get("audioUrl"))
        if airing and airing <= today and url and airing not in seen_dates and url not in seen_urls:
            seen_dates.add(airing)
            seen_urls.add(url)
            # The station supplies a calendar date only. Preserve that date in the RSS.
            yield datetime.combine(airing, time.min), url


def web_url(value, limit):
    if value and len(value) <= limit and urlsplit(value).scheme in {"https", "http"}:
        return value
    return None


class CkduArchiveSpider(scrapy.Spider):
    def start_requests(self):
        db = MySQL()
        self.today = datetime.now(HALIFAX).date()
        self.cutoff = self.today - timedelta(days=RECENT_DAYS)
        self.excluded = {
            show_key(show["showName"])
            for show in db.get_show_names_from_other_sources(SOURCE)
            if show["showName"]
        }
        self.shows = {
            show_key(show["showName"]): show for show in db.get_shows_by_source(SOURCE)
        }
        self.load_episodes(db)
        yield api_request(f"{{shows{{{DIRECTORY_FIELDS}}}}}", self.parse)

    def load_episodes(self, db):
        pass

    def parse(self, response):
        payload = response.json()
        directory = (payload.get("data") or {}).get("shows")
        if not isinstance(directory, list):
            self.logger.warning("CKDU returned an invalid show directory")
            return
        candidates = []
        for show in directory:
            title = show.get("name") or ""
            key = show_key(title)
            identifier = str(show.get("id") or "")
            latest = calendar_date(show.get("mostRecentAudioAirDate"))
            if (
                key and key not in self.excluded and show.get("syndicated") is False
                and identifier.isascii() and identifier.isdecimal()
                and self.should_fetch(key, latest)
            ):
                candidates.append(identifier)
        # Keep the read-only GraphQL GET URLs short while avoiding one request per show.
        for index in range(0, len(candidates), 10):
            fields = " ".join(
                f'show{id_}:show(id:"{id_}"){{{DETAIL_FIELDS}}}'
                for id_ in candidates[index:index + 10]
            )
            yield api_request("{" + fields + "}", self.parse_details)

    def parse_details(self, response):
        payload = response.json()
        if payload.get("errors"):
            self.logger.warning("CKDU returned partial show details for %s", response.url)
        for detail in (payload.get("data") or {}).values():
            if detail:
                key = show_key(detail.get("name") or "")
                if key and key not in self.excluded:
                    yield from self.parse_show(detail, key)


class CkduShowsSpider(CkduArchiveSpider):
    name = "ckdu_shows"
    allowed_domains = [API_HOST]
    custom_settings = {**CKDU_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def should_fetch(self, key, latest):
        return latest is not None and self.cutoff <= latest <= self.today

    def parse_show(self, detail, key):
        recent = [ep_date for ep_date, _ in recordings(detail, self.today) if ep_date.date() >= self.cutoff]
        if len(recent) < 2 and key not in self.shows:
            return
        identifier = str(detail.get("id") or "")
        if not identifier.isascii() or not identifier.isdecimal():
            return
        image = web_url(detail.get("imageUrl"), 200)
        if image and (urlsplit(image).path.rsplit("/", 1)[-1].casefold() in GENERIC_ARTWORK or "/missing/" in image):
            image = None
        title = self.shows.get(key, {}).get("showName", detail["name"])
        description = detail.get("description") or ""
        email = (detail.get("email") or "").strip()
        yield ShowItem(
            showName=title[:250], source=SOURCE, img=image, desc=description[:4000],
            host=None, internal_link=f"{SHOW_ORIGIN}/shows/{identifier}",
            ext_link=web_url(detail.get("website"), 250),
            email=email[:150] if "@" in email else None, duration=0,
        )


class CkduEpisodesSpider(CkduArchiveSpider):
    name = "ckdu_episodes"
    allowed_domains = [API_HOST, AUDIO_HOST]
    custom_settings = {**CKDU_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def load_episodes(self, db):
        self.known = defaultdict(set)
        for row in db.get_episode_dates_by_source(SOURCE):
            self.known[row["show_id"]].add(row["ep_date"])

    def should_fetch(self, key, latest):
        return key in self.shows and latest is not None

    def parse_show(self, detail, key):
        if key not in self.shows:
            return
        show_id = self.shows[key]["id"]
        for ep_date, url in recordings(detail, self.today):
            if ep_date not in self.known[show_id]:
                yield mp3_range_request(url, self.parse_audio, show_id=show_id, ep_date=ep_date)

    def parse_audio(self, response, show_id, ep_date):
        file_size = mp3_range_size(response)
        if file_size is not None:
            yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url, file_size=file_size)
