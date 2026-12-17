import scrapy
from scrapy.crawler import CrawlerProcess

from datetime import datetime
from urllib.parse import urlsplit
import requests
import time

from radio_scrape.radio_scrape.ckut_audio import (
    ARCHIVE_ORIGIN,
    EPISODE_DELAY,
    archive_filename,
    ready_audio_size,
)
from radio_scrape.radio_scrape.episode_rotation import episode_requests
from radio_scrape.radio_scrape.items import EpisodeItem
from radio_scrape.radio_scrape.pipeline_definitions import episode_pipelines
from radio_scrape.radio_scrape.scraper_MySQL import MySQL


class CkutEps(scrapy.Spider):
    name = "ckut"
    custom_settings = {"ITEM_PIPELINES": episode_pipelines()}

    mySQL = MySQL()
    show_results = mySQL.get_shows_by_source("ckut")

    newest_eps = mySQL.get_newest_ep_by_source("ckut")
    newest_ep_map = {
        ep["show_id"]: {"id": ep["id"], "ep_date": ep["ep_date"]} for ep in newest_eps
    }
    visited_pages = set()

    allowed_domains = ["ckut.ca"]

    def start_requests(self):

        candidates = []
        for show in self.show_results:
            if not show["internal_link"]:
                continue
            request = scrapy.Request(
                show["internal_link"],
                meta={"id": show["id"], "show_name": show["showName"]},
            )
            candidates.append((show["id"], request))
        yield from episode_requests(self, "ckut", candidates)

    def parse(self, response):

        show_id = response.meta["id"]
        self.visited_pages.add(
            response.url,
        )

        for ep_element in response.xpath("//div[@class='playlist-archive']/ul/li"):

            # because many other elements are in the same li tag, we need to extract the text from the li tag
            ep_txt = ep_element.xpath("string(.)").extract()[0].strip()

            # example ep_txt: "June 16, 2024:" There is *sometimes* an actual title after the date in <b> tag, but this won't included in ep_txt since it's not a direct child of the li tag

            date_str = ep_txt.split(":")[0].strip()
            print(date_str)
            ep_date = datetime.strptime(date_str, "%B %d, %Y")

            if show_id in self.newest_ep_map.keys():
                most_recent_ep_date = self.newest_ep_map[show_id]["ep_date"]
            else:
                most_recent_ep_date = None

            if not most_recent_ep_date or ep_date > most_recent_ep_date:

                download_link = ep_element.xpath('./a[normalize-space()="Download"]/@href').get()
                if not download_link:
                    continue
                episode = self.read_archive_episode(show_id, download_link)
                if episode is not None:
                    yield episode

            else:
                break

        else:
            # Reached the end of the page. Check for pagination links.
            for page_relative_link in response.xpath("//div[@class='playlist-year']/a"):

                potential_next_page = page_relative_link.xpath("./@href").get()
                if (
                    potential_next_page
                    and potential_next_page not in self.visited_pages
                ):
                    # use urljoin to get the full url from relative path
                    next_page = response.urljoin(potential_next_page)
                    yield scrapy.Request(next_page, callback=self.parse, meta=response.meta.copy())
                    break
        time.sleep(2)

    def read_archive_episode(self, show_id, download_link):
        filename = archive_filename(download_link)
        if filename is None:
            download_url = urlsplit(download_link)
            if download_url.netloc or download_url.scheme or download_url.path != "/listen.php":
                return None
            time.sleep(EPISODE_DELAY)
            try:
                with requests.head(f"https://ckut.ca{download_link}", allow_redirects=False, timeout=(1.5, 4)) as response:
                    filename = archive_filename(response.headers.get("Location")) if response.is_redirect else None
            except requests.RequestException as error:
                self.logger.warning("Unable to resolve CKUT download %s: %s", download_link, error)
                return None
        else:
            time.sleep(EPISODE_DELAY)

        if filename is None:
            self.logger.warning("Unrecognized CKUT archive link for %s", download_link)
            return None

        broadcast = filename.split("-", 1)[0]
        date_format = "%Y%m%d.%H.%M.%S" if broadcast.count(".") == 3 else "%Y%m%d.%H.%M"
        try:
            broadcast_time = datetime.strptime(broadcast, date_format)
        except ValueError:
            self.logger.warning("Unrecognized CKUT broadcast time in %s", filename)
            return None

        size = ready_audio_size(filename)
        if size is None:
            self.logger.warning("CKUT archive audio is unavailable for %s", filename)
            return None

        return EpisodeItem(
            show_id=show_id,
            mp3=f"{ARCHIVE_ORIGIN}/128/{filename}",
            ep_date=broadcast_time,
            file_size=size,
        )


if __name__ == "__main__":

    process = CrawlerProcess(
        {"USER_AGENT": "Mozilla/4.0 (compatible; MSIE 7.0; Windows NT 5.1)"}
    )

    process.crawl(CkutEps)
    process.start()
