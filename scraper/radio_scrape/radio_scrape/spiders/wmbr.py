from datetime import datetime
import re
from urllib.parse import quote, unquote, urlsplit
from zoneinfo import ZoneInfo

import scrapy

from radio_scrape.radio_scrape.description_format import format_description
from radio_scrape.radio_scrape.items import EpisodeItem, ShowItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines, show_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.cjlo import show_duration, show_key


SOURCE = "wmbr"
ORIGIN = "https://wmbr.org"
SCHEDULE_URL = f"{ORIGIN}/www/sched"
ARCHIVE_URL = f"{ORIGIN}/cgi-bin/arch"
WMBR_SETTINGS = {
    "USER_AGENT": "Compodio (https://www.compodio.com)",
    "ROBOTSTXT_OBEY": True,
    "DOWNLOAD_DELAY": 2,
    "RANDOMIZE_DOWNLOAD_DELAY": False,
    "CONCURRENT_REQUESTS_PER_DOMAIN": 1,
    "REQUEST_FINGERPRINTER_IMPLEMENTATION": "2.7",
    "TELNETCONSOLE_ENABLED": False,
}
BOSTON = ZoneInfo("America/New_York")
TORONTO = ZoneInfo("America/Toronto")
RECORDING = re.compile(r"listen2\('((?:\\.|[^'\\])+)','")
ARCHIVE_SLOT = re.compile(r"_(\d{8}_\d{4})\.m3u$")
AIRTIME = re.compile(r"\b(\d{1,2}(?::\d{2})?)\s*(am|pm)?\s*[-–]\s*(\d{1,2}(?::\d{2})?)\s*(am|pm)\b", re.I)
SHOW_ARTWORK = {
    "breakfast-of-champions": f"{ORIGIN}/images/BoCShirt2018_sm.png",
}


def archive_recordings(response, now):
    now_timestamp = now.timestamp()
    cutoff = now_timestamp - 14 * 24 * 60 * 60
    for row in response.xpath('//a[starts-with(@onclick,"listen2(")]/ancestor::tr[1]'):
        title = row.xpath("normalize-space(./td[1])").get(default="")
        if not title or "(rebroadcast)" in title.casefold():
            continue
        player = RECORDING.match(row.css("a::attr(onclick)").get(default=""))
        playlist = row.css('a[href$=".m3u"]::attr(href)').get(default="")
        slot = ARCHIVE_SLOT.search(playlist)
        if not player or not slot:
            continue
        try:
            start = datetime.strptime(slot[1], "%Y%m%d_%H%M").replace(tzinfo=BOSTON)
        except ValueError:
            continue
        # These local timestamps have no offset to distinguish repeated hours.
        if start.utcoffset() != start.replace(fold=1).utcoffset():
            continue
        if not cutoff < start.timestamp() <= now_timestamp:
            continue
        filename = unquote(player[1].replace(r"\'", "'"))
        if not filename.lower().endswith(".mp3") or any(char in filename for char in "/\\\r\n"):
            continue
        audio_url = f"{ORIGIN}/archive/{quote(filename, safe='')}"
        if len(audio_url) <= 300:
            yield title, start.astimezone(TORONTO).replace(tzinfo=None), audio_url


def schedule_duration(airtime):
    times = AIRTIME.search(airtime.replace("Noon", "12pm").replace("Midnight", "12am"))
    if not times:
        return 0
    start, start_period, end, end_period = times.groups()
    duration = show_duration(f"{start}{start_period or end_period} - {end}{end_period}")
    return duration if start_period else duration % (12 * 60 * 60)


class WmbrArchiveSpider(scrapy.Spider):
    allowed_domains = ["wmbr.org"]

    def load_shows(self):
        db = MySQL()
        self.now = datetime.now(BOSTON)
        self.excluded_names = {
            show_key(row["showName"])
            for row in db.get_show_names_from_other_sources(SOURCE)
            if row["showName"]
        }
        self.shows = {
            show_key(row["showName"]): row for row in db.get_shows_by_source(SOURCE)
        }
        return db


class WmbrShowsSpider(WmbrArchiveSpider):
    name = "wmbr_shows"
    start_urls = [SCHEDULE_URL]
    custom_settings = {**WMBR_SETTINGS, "ITEM_PIPELINES": show_pipelines()}

    def parse(self, response):
        self.load_shows()
        schedule = {}
        for entry in response.css('area[href^="/cgi-bin/show?id="][alt]'):
            schedule.setdefault(show_key(entry.attrib["alt"]), entry.attrib["href"])
        if not schedule:
            self.logger.warning("No WMBR show links found in the schedule")
        yield scrapy.Request(ARCHIVE_URL, callback=self.parse_archive, cb_kwargs={"schedule": schedule})

    def parse_archive(self, response, schedule):
        titles = {show_key(title): title for title, _, _ in archive_recordings(response, self.now)}
        if not titles:
            self.logger.warning("No current WMBR recordings found in the archive")
        for key, title in titles.items():
            if key in self.excluded_names:
                continue
            if key in schedule:
                yield response.follow(schedule[key], self.parse_show, cb_kwargs={"title": title})
            elif key not in self.shows:
                # The schedule image map can omit the other half of alternating-week slots.
                yield self.show_item(title, ARCHIVE_URL)

    def parse_show(self, response, title):
        details = response.xpath('//td[contains(@class,"mainbody")]//h1[normalize-space(.)]/parent::*')
        if not details:
            self.logger.warning("Missing WMBR show metadata at %s", response.url)
            if show_key(title) not in self.shows:
                yield self.show_item(title, response.url)
            return
        details = details[0]
        host = details.xpath('normalize-space(./p/b[starts-with(normalize-space(.),"Hosted by:")])').get()
        metadata = list(details.xpath("./*[not(self::p or self::br)]"))
        for paragraph in details.xpath("./p"):
            text = paragraph.xpath("normalize-space(.)").get(default="").casefold()
            if text.startswith((
                "hosted by:", "host:", "website:", "email:", "e-mail:",
                "twitter:", "instagram:", "facebook:", "listen to past shows:",
                "this is a rebroadcast",
            )):
                metadata.append(paragraph)
        description = format_description([details], omit=metadata)
        website = details.xpath('./p[b[normalize-space(.)="Website:"]]/a/@href').get()
        if website:
            website = response.urljoin(website)
            if urlsplit(website).scheme not in {"http", "https"} or len(website) > 250:
                website = None
        airtime = details.xpath("normalize-space(./h3[1])").get(default="")
        yield self.show_item(
            title, response.url, description, host.removeprefix("Hosted by:").strip(),
            website, schedule_duration(airtime)
        )

    def show_item(self, title, url, description="", host="", website=None, duration=0):
        key = show_key(title)
        return ShowItem(
            showName=self.shows.get(key, {}).get("showName", title)[:250],
            source=SOURCE,
            img=SHOW_ARTWORK.get(key),
            desc=description,
            host=host[:150] or None,
            internal_link=url,
            ext_link=website,
            email=None,
            duration=duration,
        )


class WmbrEpisodesSpider(WmbrArchiveSpider):
    name = "wmbr_episodes"
    start_urls = [ARCHIVE_URL]
    custom_settings = {**WMBR_SETTINGS, "ITEM_PIPELINES": episode_pipelines()}

    def parse(self, response):
        db = self.load_shows()
        known = {(row["show_id"], row["ep_date"]) for row in db.get_episode_dates_by_source(SOURCE)}
        for title, ep_date, audio_url in archive_recordings(response, self.now):
            key = show_key(title)
            show = self.shows.get(key)
            if not show or key in self.excluded_names or (show["id"], ep_date) in known:
                continue
            known.add((show["id"], ep_date))
            # The station lists these URLs for playback and excludes /archive from crawlers.
            yield EpisodeItem(show_id=show["id"], ep_date=ep_date, mp3=audio_url, file_size=0)
