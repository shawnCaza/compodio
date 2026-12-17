from collections import defaultdict
from datetime import datetime
import re
from urllib.parse import urlsplit
from zoneinfo import ZoneInfo

import scrapy
from slugify import slugify

from radio_scrape.radio_scrape.description_format import format_description
from radio_scrape.radio_scrape.episode_rotation import episode_requests, invalid_archive
from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL


SOURCE = "cjlo"
ARCHIVE_URL = "https://www.cjlo.com/episode-archive"
CJLO_SETTINGS = {
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 10,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
    "TELNETCONSOLE_ENABLED": False,
}
TORONTO = ZoneInfo("America/Toronto")
AIRTIME = re.compile(r"(\d{1,2})(?::([0-5]\d))?\s*(AM|PM)", re.IGNORECASE)


def show_key(title):
    return slugify(title, replacements=[("’", ""), ("'", "")]).removesuffix("-syndicated")


def excluded_show_names(db):
    return {
        show_key(row["showName"])
        for row in db.get_show_names_from_other_sources(SOURCE)
        if row["showName"]
    }


def show_duration(schedule):
    times = AIRTIME.findall(schedule)
    if len(times) != 2 or any(not 1 <= int(hour) <= 12 for hour, _, _ in times):
        return 0

    start, end = (
        (int(hour) % 12 + (12 if meridiem.upper() == "PM" else 0)) * 60
        + int(minute or 0)
        for hour, minute, meridiem in times
    )
    return (end - start) % (24 * 60) * 60


class CjloShowsSpider(scrapy.Spider):
    name = "cjlo_shows"
    allowed_domains = ["cjlo.com"]
    custom_settings = {**CJLO_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def start_requests(self):
        self.excluded_names = excluded_show_names(MySQL())
        self.seen_show_urls = set()
        yield scrapy.Request(ARCHIVE_URL, callback=self.parse_archive)

    def parse_archive(self, response):
        archive = response.css("#block-system-main .view-episode-archive")
        show_links = archive.css("td.views-field-field-episode-show a[href]")
        if not show_links:
            self.logger.warning("No CJLO show links in the archive at %s", response.url)

        for link in show_links:
            title = link.xpath("normalize-space(.)").get()
            show_url = response.urljoin(link.attrib["href"])
            if not title or show_key(title) in self.excluded_names or show_url in self.seen_show_urls:
                continue

            self.seen_show_urls.add(show_url)
            yield scrapy.Request(show_url, callback=self.parse, cb_kwargs={"show_url": show_url})

        next_page = archive.css(".pager-next a::attr(href)").get()
        if next_page:
            yield response.follow(next_page, callback=self.parse_archive)

    def parse(self, response, show_url):
        page = response.css("#block-system-main .node-show")
        title = page.css('[property="dc:title"]::attr(content)').get()
        if not title or not page.css(".view-show-episode-archive"):
            self.logger.warning("Missing CJLO show metadata or archive at %s", response.url)
            return
        if show_key(title) in self.excluded_names:
            self.logger.info("Skipping CJLO show already covered elsewhere: %s", title)
            return

        host = page.xpath(
            'normalize-space(.//strong[normalize-space(.)="HOSTED BY:"]/following-sibling::text()[1])'
        ).get()
        schedule = page.xpath(
            'normalize-space(.//strong[normalize-space(.)="AIRS ON:"]/following-sibling::text()[1])'
        ).get(default="")
        description = page.css(".field-name-field-show-description .field-item")
        desc = format_description(description.xpath("./p | ./div") or description)
        image = page.css(".show-image img::attr(src)").get()
        external = page.css("a.show-external-link::attr(href)").get()
        email = page.css('a[href^="mailto:"]::attr(href)').get()

        yield ShowItem(
            showName=title.strip(),
            source=SOURCE,
            img=response.urljoin(image) if image else None,
            desc=desc,
            host=host or None,
            internal_link=show_url,
            ext_link=response.urljoin(external) if external else None,
            email=email.removeprefix("mailto:") if email else None,
            duration=show_duration(schedule),
        )


class CjloEpisodesSpider(scrapy.Spider):
    name = "cjlo_episodes"
    allowed_domains = ["cjlo.com"]
    custom_settings = {**CJLO_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def start_requests(self):
        db = MySQL()
        excluded_names = excluded_show_names(db)
        recorded_dates = defaultdict(set)
        for episode in db.get_episode_dates_by_source(SOURCE):
            recorded_dates[episode["show_id"]].add(episode["ep_date"])

        candidates = []
        for show in db.get_shows_by_source(SOURCE):
            if show["internal_link"] and show_key(show["showName"] or "") not in excluded_names:
                request = scrapy.Request(
                    show["internal_link"],
                    cb_kwargs={
                        "show_id": show["id"],
                        "recorded_dates": recorded_dates[show["id"]],
                    },
                )
                candidates.append((show["id"], request))
        yield from episode_requests(self, SOURCE, candidates)

    def parse(self, response, show_id, recorded_dates):
        archive = response.css(".node-show .view-show-episode-archive")
        if not archive:
            invalid_archive(response)
        for row in archive.css("tbody tr"):
            if not row.css("td.views-field-field-episode-audio img"):
                continue

            episode = row.css("td.views-field-title a")
            episode_link = episode.attrib.get("href")
            air_date = row.css(".date-display-single::attr(content)").get()
            if not episode_link or not air_date:
                continue

            try:
                broadcast = datetime.fromisoformat(air_date)
                if broadcast.tzinfo is None:
                    raise ValueError("Missing broadcast offset")
                # The database and feed reader use Toronto wall time.
                ep_date = broadcast.astimezone(TORONTO).replace(tzinfo=None)
            except ValueError:
                self.logger.warning("Invalid CJLO air date %r at %s", air_date, response.url)
                continue

            if ep_date not in recorded_dates:
                yield response.follow(
                    episode_link,
                    callback=self.parse_episode,
                    cb_kwargs={"show_id": show_id, "ep_date": ep_date,
                               "source_title": episode.xpath("normalize-space(.)").get()},
                )

        next_page = archive.css(".pager-next a::attr(href)").get()
        if next_page:
            yield response.follow(
                next_page,
                cb_kwargs={"show_id": show_id, "recorded_dates": recorded_dates},
            )

    def parse_episode(self, response, show_id, ep_date, source_title=None):
        audio_links = response.css(".node-episode .field-name-field-episode-audio a::attr(href)")
        for href in audio_links.getall():
            audio_url = response.urljoin(href)
            parts = urlsplit(audio_url)
            if parts.scheme not in {"http", "https"} or parts.hostname not in {
                "cjlo.com", "www.cjlo.com"
            }:
                continue
            if not parts.path.lower().endswith(".mp3"):
                continue

            yield scrapy.Request(
                audio_url,
                method="HEAD",
                callback=self.parse_audio,
                cb_kwargs={"show_id": show_id, "ep_date": ep_date, "source_title": source_title},
            )
            return

    def parse_audio(self, response, show_id, ep_date, source_title=None):
        content_type = response.headers.get(b"Content-Type", b"").split(b";", 1)[0].strip().lower()
        if content_type != b"audio/mpeg":
            self.logger.warning("CJLO MP3 returned %r at %s", content_type, response.url)
            return

        length = response.headers.get(b"Content-Length", b"")
        yield EpisodeItem(
            show_id=show_id,
            ep_date=ep_date,
            source_title=source_title,
            mp3=response.url,
            file_size=int(length) if length.isdigit() else 0,
        )
