from collections import defaultdict
from datetime import datetime, timedelta, timezone
import re
from urllib.parse import urlsplit
from zoneinfo import ZoneInfo

import scrapy
from w3lib.url import safe_url_string

from radio_scrape.radio_scrape.archive_audio import mp3_range_request, mp3_range_size
from radio_scrape.radio_scrape.description_format import format_description, plain_description
from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_key


SOURCE = "refuge"
STATION = "refugeworldwide.com"
DIRECTORY = f"https://{STATION}/radio"
API = f"https://{STATION}/api/shows"
AUDIO_HOST = "downloads.ctfassets.net"
IMAGE_HOST = "images.ctfassets.net"
CONTENTFUL_SPACE = "/taoiy3h84mql/"
PAGE_SIZE = 20
MAX_PAGES = 80
RECENT_DAYS = 90
DESCRIPTION_SAMPLE_SIZE = 3
TORONTO = ZoneInfo("America/Toronto")
REFUGE_SETTINGS = {
    "USER_AGENT": "Compodio (https://www.compodio.com)",
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 2,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "COOKIES_ENABLED": False,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
    "TELNETCONSOLE_ENABLED": False,
}


def episode_time(row):
    try:
        published = datetime.fromisoformat(row.get("date", "").replace("Z", "+00:00"))
    except (AttributeError, ValueError):
        return None
    return published if published.tzinfo is not None else None


def asset_url(value, host, limit):
    if value:
        parts = urlsplit(value)
        if (
            (parts.scheme, parts.netloc) == ("https", host)
            and parts.path.startswith(CONTENTFUL_SPACE) and not (parts.query or parts.fragment)
        ):
            url = safe_url_string(value)
            if len(url) <= limit:
                return url
    return None


def recording(row, published):
    label, delimiter, host = (row.get("title") or "").partition("|")
    title = " ".join(label.split())
    key = show_key(title)
    audio = asset_url(row.get("audioFile"), AUDIO_HOST, 300)
    if not delimiter or not key or "rebroadcast" in key or not audio or not audio.lower().endswith(".mp3"):
        return None
    local_time = published.astimezone(TORONTO)
    if local_time.fold:
        return None
    image = asset_url(row.get("coverImage"), IMAGE_HOST, 200)
    return key, title, host.strip(), local_time.replace(tzinfo=None), audio, image


def recording_page(row):
    """Use the station-provided URL or slug, never guess one from a title."""
    value = row.get("url") or row.get("slug")
    if not isinstance(value, str) or not value:
        return None
    if not value.startswith(("/", "https://")):
        value = "/radio/" + value
    if value.startswith("/"):
        value = f"https://{STATION}" + value
    url = urlsplit(value)
    if (url.scheme, url.netloc) == ("https", STATION) and re.fullmatch(
        r"/radio/[^/?#]+/?", url.path
    ) and not (url.query or url.fragment):
        return safe_url_string(value)
    return None


def prose_paragraphs(value):
    # The archive may include ordinary text/HTML or Contentful rich text.
    if isinstance(value, dict) and value.get("nodeType") == "document":
        return tuple(
            text for paragraph in value.get("content", [])
            if paragraph.get("nodeType") == "paragraph"
            for text in [plain_description("".join(
                child.get("value", "") for child in paragraph.get("content", [])
                if child.get("nodeType") == "text"
            ))] if text
        )
    if isinstance(value, str):
        return tuple(p.strip() for p in (plain_description(value) or "").split("\n\n") if p.strip())
    return ()


def page_paragraphs(response, key):
    # The programme/episode prose precedes the Related Shows heading.
    # Never fall back to the entire page or to its genre/artist links.
    main = response.css("main")
    if len(main) != 1:
        return ()
    paragraphs = []
    started = False
    for element in main.xpath(".//*[self::h1 or self::h2 or self::h3 or self::p]"):
        tag = element.root.tag
        if tag == "h1":
            title = element.xpath("string(.)").get(default="").partition("|")[0]
            started = show_key(title) == key
        elif started and tag in {"h2", "h3"}:
            if "related shows" in element.xpath("string(.)").get(default="").casefold():
                return tuple(paragraphs)
            # Stop at other sections too, rather than taking their content.
            return ()
        elif started and tag == "p" and not element.xpath("ancestor::nav | ancestor::footer | ancestor::aside"):
            text = format_description([element])
            if text:
                paragraphs.append(text)
    return ()  # No confirmed end boundary.


def recurring_prose(samples, title):
    """Only keep prose independently repeated on different broadcast dates."""
    if len(samples) < 2:
        return ""
    ordered = {}
    for date, paragraphs in samples:
        for paragraph in paragraphs:
            normalized = " ".join(paragraph.split())
            if len(normalized) >= 50 and not re.match(
                r"^(?:listen back|listen now|tune in|follow us|contact|support|donate|refuge began|"
                r"genres?|themes?|tags?|categor(?:y|ies)|hosted by|presented by)\b",
                normalized, re.IGNORECASE,
            ):
                ordered.setdefault(normalized, set()).add(date.date())
    repeated = [
        paragraph for paragraph, dates in ordered.items()
        if len(dates) >= 2 and (max(dates) - min(dates)).days >= 7
    ]
    # A repeated promotional notice or artist biography isn't automatically
    # a programme description. Require an explicit series reference.
    title_pattern = re.compile(r"(?<!\w)" + re.escape(title.strip()) + r"(?!\w)", re.I) if len(title.strip()) >= 3 else None
    return "\n\n".join(
        paragraph for paragraph in repeated
        if (title_pattern and title_pattern.search(paragraph)) or re.search(
            r"\b(?:each|every) (?:episode|week|month|show)\b|\b(?:radio|monthly|weekly) (?:show|series)\b",
            paragraph, re.IGNORECASE,
        )
    )


class RefugeArchiveSpider(scrapy.Spider):
    def start_requests(self):
        db = MySQL()
        self.now = datetime.now(timezone.utc)
        self.cutoff = self.now - timedelta(days=RECENT_DAYS)
        self.shows = {
            show_key(row["showName"]): row for row in db.get_shows_by_source(SOURCE)
        }
        self.excluded = {
            show_key(row["showName"])
            for row in db.get_show_names_from_other_sources(SOURCE)
            if row["showName"]
        }
        self.recording_ids = set()
        self.prepare(db)
        yield self.page_request(0)

    def page_request(self, page):
        return scrapy.Request(
            f"{API}?take={PAGE_SIZE}&skip={page * PAGE_SIZE}&filter=",
            self.parse,
            cb_kwargs={"page": page},
        )

    def parse(self, response, page):
        payload = response.json()
        if not isinstance(payload, list):
            self.logger.warning("Invalid Refuge Worldwide archive page %d", page)
            return

        reached_cutoff = True
        any_new = False
        for row in payload:
            published = episode_time(row)
            if published is None:
                continue
            reached_cutoff = reached_cutoff and published < self.cutoff
            identifier = row.get("id")
            if not identifier or identifier in self.recording_ids:
                continue
            self.recording_ids.add(identifier)
            any_new = True
            if self.cutoff <= published <= self.now:
                episode = recording(row, published)
                if episode and episode[0] not in self.excluded:
                    yield from self.accept_recording(*episode, row=row)

        if len(payload) < PAGE_SIZE or reached_cutoff:
            yield from self.finish_archive()
        elif any_new and page + 1 < MAX_PAGES:
            yield self.page_request(page + 1)
        else:
            self.logger.warning("Refuge Worldwide pagination stopped at page %d", page + 1)
            yield from self.finish_archive()

    def finish_archive(self):
        return ()


class RefugeShowsSpider(RefugeArchiveSpider):
    name = "refuge_shows"
    allowed_domains = [STATION]
    custom_settings = {**REFUGE_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def prepare(self, db):
        self.series = defaultdict(dict)
        self.metadata = {}

    def accept_recording(self, key, title, host, ep_date, audio, image, row=None):
        self.series[key].setdefault(audio, (ep_date, title, host, image))
        if row:
            self.metadata[audio] = (recording_page(row), prose_paragraphs(row.get("description")))
        return ()

    def finish_archive(self):
        recent = self.now.astimezone(TORONTO).date() - timedelta(days=60)
        for key, by_audio in self.series.items():
            newest, title, _, _ = max(by_audio.values(), key=lambda episode: episode[0])
            first = min(episode[0] for episode in by_audio.values())
            current = self.shows.get(key, {})
            if not current and ((newest.date() - first.date()).days < 7 or newest.date() < recent):
                continue
            images = {episode[3] for episode in by_audio.values()}
            hosts = {episode[2] for episode in by_audio.values()}
            host = hosts.pop()[:150] if len(hosts) == 1 else ""
            item = ShowItem(
                showName=current.get("showName", title)[:250],
                source=SOURCE,
                img=images.pop() if len(images) == 1 else None,
                desc=current.get("desc") or "",
                host=host or None,
                internal_link=DIRECTORY,
                ext_link=None,
                email=None,
                duration=0,
            )
            if item["desc"].strip():
                yield item
                continue
            # Sample up to three distinct broadcasts spanning the series, rather
            # than fetching every episode in its archive.
            ordered = sorted(by_audio, key=lambda audio: by_audio[audio][0])
            metadata = getattr(self, "metadata", {})
            samples = [(by_audio[audio][0], metadata.get(audio, (None, ()))[1])
                       for audio in ordered if metadata.get(audio, (None, ()))[1]]
            item["desc"] = recurring_prose(samples, title)
            if item["desc"]:
                yield item
                continue
            pages = {}
            seen_urls = set()
            for audio in ordered:
                url, paragraphs = metadata.get(audio, (None, ()))
                if url and not paragraphs and url not in seen_urls:
                    pages.setdefault(by_audio[audio][0].date(), (by_audio[audio][0], url))
                    seen_urls.add(url)
            candidates = list(pages.values())
            if len(candidates) > DESCRIPTION_SAMPLE_SIZE:
                candidates = [candidates[0], candidates[len(candidates) // 2], candidates[-1]]
            yield from self.description_request(item, key, title, candidates, samples)

    def description_request(self, item, key, title, candidates, samples):
        if not candidates:
            item["desc"] = recurring_prose(samples, title)
            yield item
            return
        date, url = candidates[0]
        yield scrapy.Request(url, self.parse_description, errback=self.description_failed,
                             cb_kwargs={"item": item, "key": key, "title": title,
                                        "candidates": candidates[1:], "samples": samples, "date": date})

    def parse_description(self, response, item, key, title, candidates, samples, date):
        if recording_page({"url": response.url}) is not None:
            samples = samples + [(date, page_paragraphs(response, key))]
        yield from self.description_request(item, key, title, candidates, samples)

    def description_failed(self, failure):
        kwargs = dict(failure.request.cb_kwargs)
        kwargs.pop("date")
        self.logger.warning("Unable to read Refuge episode description: %s", failure.value)
        yield from self.description_request(**kwargs)


class RefugeEpisodesSpider(RefugeArchiveSpider):
    name = "refuge_episodes"
    allowed_domains = [STATION, AUDIO_HOST]
    custom_settings = {**REFUGE_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def prepare(self, db):
        self.known = defaultdict(set)
        for row in db.get_episode_dates_by_source(SOURCE):
            self.known[row["show_id"]].add(row["ep_date"])
        self.seen_audio = set()

    def accept_recording(self, key, title, host, ep_date, audio, image, row=None):
        show = self.shows.get(key)
        if show and audio not in self.seen_audio:
            self.seen_audio.add(audio)
            if ep_date not in self.known[show["id"]]:
                self.known[show["id"]].add(ep_date)
                source_title = f"{title} | {host}" if host else title
                yield mp3_range_request(audio, self.parse_audio, show_id=show["id"], ep_date=ep_date,
                                        source_title=source_title)

    def parse_audio(self, response, show_id, ep_date, source_title):
        file_size = mp3_range_size(response)
        if file_size is not None:
            yield EpisodeItem(show_id=show_id, ep_date=ep_date, mp3=response.url,
                              file_size=file_size, source_title=source_title)
