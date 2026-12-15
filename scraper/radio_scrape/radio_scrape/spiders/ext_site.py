import re

import scrapy
from radio_scrape.radio_scrape.items import ExtFeedItem
from radio_scrape.radio_scrape.pipeline_definitions import external_feed_pipelines
from scrapy.crawler import CrawlerProcess
from scrapy.exceptions import IgnoreRequest

from scrapy.http import HtmlResponse
from scrapy.linkextractors import LinkExtractor

from urllib.parse import urlparse, urlunparse

from radio_scrape.radio_scrape.scraper_MySQL import MySQL


# function to seperate any camel case words in string to seperate words, use full words for variable names
def camel_case_split(str):
    split_words = [[str[0]]]
    for character in str[1:]:
        if split_words[-1][-1].islower() and character.isupper():
            split_words.append(list(character))
        else:
            split_words[-1].append(character)
    return " ".join(["".join(word) for word in split_words])


def get_domain(url):
    return (urlparse(url).hostname or "").rstrip(".")


# Don't want to crawl all of twitter
do_not_crawl = [
    "x.com",
    "twitter",
    "facebook",
    "podomatic",
    "mixcloud",
    "soundcloud",
    "linktr.ee",
    "anchor.fm",
    "tumblr",
    "instagram",
    "youtube",
    "itunes",
    "podbay",
    "blogspot",
    "tripod.com",
    "wordpress.com",
    "stitcher",
    "tunein",
    "overcast",
    "player.fm",
    "podbean",
    "pca.st",
    "podcastaddict",
    "podcastrepublic",
    "podcasts.apple.com",
    "spotify.com",
    "google.com",
    "podcastone.com",
    "podcastindex.org",
    "podcastland.com",
    "podcastpedia.org",
    "podcastalley.com",
    "podcast411.com",
    "podcastdirectory.com",
    "podcast.net",
    "podcast.com",
]


# Station websites and dedicated archive hosts already handled by station spiders.
STATION_DOMAINS = (
    "4zzz.org.au",
    "4zzz.fm",
    "cfrc.ca",
    "cfru.ca",
    "ciut.fm",
    "cjlo.com",
    "ckdu.ca",
    "ckut.ca",
    "coopradio.net",
    "coopradio.org",
    "kfai.org",
    "kgnu.net",
    "kgnu.org",
    "kzsu.stanford.edu",
    "zookeeper.stanford.edu",
    "lyl.live",
    "radio.uchile.cl",
    "rdl.de",
    "refugeworldwide.com",
    "rinse.fm",
    "wcbn.org",
    "wmbr.org",
    "wwoz.org",
    "wwoz-od.streamguys1.com",
    "ckdu-production.s3.amazonaws.com",
    "uchile-media-storage.nyc3.digitaloceanspaces.com",
)


def matches_domain(host, domain):
    return host == domain or host.endswith("." + domain)


def is_station_url(url):
    host = get_domain(url)
    if any(matches_domain(host, domain) for domain in STATION_DOMAINS):
        return True

    # WCBN's schedule shares a host with other stations and publishers.
    return matches_domain(host, "spinitron.com") and (
        urlparse(url).path.lower().split("/", 2)[1:2] == ["wcbn"]
    )


def is_blocked_domain(domain):
    labels = domain.split(".")
    return any(
        matches_domain(domain, entry)
        if "." in entry
        else entry in labels
        for entry in do_not_crawl
    )


def web_url(url):
    try:
        parts = urlparse((url or "").strip())
        if parts.scheme in ("http", "https") and parts.hostname and parts.username is None:
            return parts._replace(fragment="").geturl()
    except ValueError:
        pass
    return None


def podcast_page(url):
    """Identify a public show page from its platform and path."""
    url = web_url(url)
    if not url:
        return None
    parts = urlparse(url)
    host = parts.hostname.removeprefix("www.")
    path = parts.path.rstrip("/")
    if host in {"podcasts.apple.com", "itunes.apple.com"} and "/podcast/" in path:
        return "apple", url
    if ((host == "podcasts.google.com" and path.startswith("/feed/"))
            or (host == "google.com" and path == "/podcasts")):
        return "google", url
    if host == "open.spotify.com" and re.fullmatch(r"/(?:intl-[a-z-]+/)?show/[a-zA-Z0-9]{22}", path):
        platform = "spotify"
    elif host == "podbean.com" and re.fullmatch(r"/podcast-detail/[^/]+", path):
        platform = "podbean"
    elif re.fullmatch(r"[a-z0-9-]+\.podbean\.com", host) and not path:
        reserved = {"api", "blog", "dashboard", "feed", "help", "login", "m", "player", "support"}
        if host.split(".")[0] in reserved:
            return None
        platform = "podbean"
    elif host == "soundcloud.com" and re.fullmatch(r"/[a-z0-9_-]+(?:/sets/[a-z0-9_-]+)?", path):
        reserved = {"discover", "search", "charts", "upload", "stream", "you", "terms-of-use", "privacy", "settings"}
        if path.split("/")[1] in reserved:
            return None
        platform = "soundcloud"
    else:
        return None
    return platform, urlunparse(("https", host, path or "/", "", "", ""))


def page_matches_show(response, show_name):
    if not isinstance(response, HtmlResponse):
        return False

    def words(value):
        return " ".join(re.findall(r"[^\W_]+", value.casefold()))

    titles = response.css('meta[property="og:title"]::attr(content), title::text').getall()
    titles.extend(node.xpath("string(.)").get() for node in response.css("h1"))
    name = words(show_name or "")
    return bool(name) and any(f" {name} " in f" {words(title)} " for title in titles if title)


class SkipStationRequests:
    def process_request(self, request, spider):
        if is_station_url(request.url):
            host = get_domain(request.url).removeprefix("www.")
            if request.meta.get("station_seed_host") != host:
                raise IgnoreRequest(f"Station URL skipped: {request.url}")


class ExtSiteSpider(scrapy.Spider):
    name = "ext_site"

    custom_settings = {
        "ITEM_PIPELINES": external_feed_pipelines(),
        "DOWNLOADER_MIDDLEWARES": {SkipStationRequests: 50},
        "DOWNLOAD_TIMEOUT": 20,
        "CONCURRENT_REQUESTS_PER_DOMAIN": 2,
    }

    database = MySQL()

    def start_requests(self):
        for show in self.database.get_shows_ext_sites():
            external = web_url(show["ext_link"])
            station = web_url(show["internal_link"])
            if external and not is_station_url(external):
                yield scrapy.Request(external, cb_kwargs={"show": show}, dont_filter=True)
            elif not (show["ext_link"] or "").strip() and station and is_station_url(station):
                yield scrapy.Request(
                    station, callback=self.parse_station, cb_kwargs={"show": show},
                    meta={"station_seed_host": get_domain(station).removeprefix("www.")},
                    dont_filter=True,
                )

    def parse_station(self, response, show):
        # Read the known program page without crawling the rest of the station site.
        if not is_station_url(response.url) or not page_matches_show(response, show["showName"]):
            return

        websites = set()
        for anchor in response.css("a[href]"):
            label = " ".join(anchor.xpath("string(.)").get().lower().split())
            url = web_url(response.urljoin(anchor.attrib["href"]))
            if (label in {"website", "show website", "official website", "visit website"}
                    and url and not is_station_url(url) and not podcast_page(url)
                    and not is_blocked_domain(get_domain(url))):
                websites.add(url)

        if len(websites) == 1:
            yield scrapy.Request(
                next(iter(websites)), callback=self.parse, cb_kwargs={"show": show, "save_website": True},
                dont_filter=True,
            )
        yield from self.platform_requests(response, show, save_website=not websites)

    def platform_requests(self, response, show, save_website=False):
        pages = dict.fromkeys(
            page for href in response.css("a::attr(href)").getall()
            if (page := podcast_page(response.urljoin(href)))
        )
        website_candidates = [page for page in pages if page[0] in {"podbean", "soundcloud"}]
        fallback = website_candidates[0] if save_website and len(website_candidates) == 1 else None
        for platform, url in pages:
            yield scrapy.Request(
                url, callback=self.parse_platform,
                cb_kwargs={"show": show, "platform": platform, "save_website": (platform, url) == fallback},
                dont_filter=True,
            )

    def parse(self, response, show, save_website=False):
        page = podcast_page(response.url)
        if page:
            items = list(self.parse_platform(response, show, page[0], save_website))
            yield from items
            if items and page[0] in {"podbean", "soundcloud"}:
                yield from (request for request in self.platform_requests(response, show) if request.url != page[1])
            return

        if save_website:
            url = web_url(response.url)
            if (not url or len(url) > 250 or is_blocked_domain(get_domain(url))
                    or not page_matches_show(response, show["showName"])):
                return
            self.database.fill_show_website(show["id"], url)

        requests = list(self.platform_requests(response, show))
        yield from requests
        host = get_domain(response.url)
        if not requests and host and not is_blocked_domain(host) and response.meta.get("depth", 0) < 2:
            extractor = LinkExtractor(deny=r"/\w+/\w+", allow_domains=[host], unique=True)
            for link in extractor.extract_links(response):
                if not is_station_url(link.url) and not is_blocked_domain(get_domain(link.url)):
                    yield response.follow(link.url, callback=self.parse, cb_kwargs={"show": show})

    def parse_platform(self, response, show, platform, save_website=False):
        page = podcast_page(response.url)
        title = (show["showName"] or "").strip()
        if not page or page[0] != platform or not title or len(page[1]) > 300:
            return
        if platform in {"podbean", "soundcloud"}:
            if not page_matches_show(response, title):
                return
            if save_website and len(page[1]) <= 250:
                self.database.fill_show_website(show["id"], page[1])
        elif title.lower() not in response.text.lower() and camel_case_split(title).lower() not in response.text.lower():
            return

        if platform == "apple" and ".mp4" in response.text:
            platform = "apple_video"
        yield ExtFeedItem(show_id=show["id"], link=page[1], feed_type=platform)


if __name__ == "__main__":

    process = CrawlerProcess(
        {"USER_AGENT": "Mozilla/4.0 (compatible; MSIE 7.0; Windows NT 5.1)"}
    )

    process.crawl(ExtSiteSpider)
    process.start()
