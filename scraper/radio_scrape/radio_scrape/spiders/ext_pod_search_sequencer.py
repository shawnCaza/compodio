from scrapy.crawler import CrawlerProcess
from scrapy.utils.project import get_project_settings

from radio_scrape.radio_scrape.podcast_service_search import (
    search_external_podcast_services,
)
from radio_scrape.radio_scrape.spiders.ext_site import ExtSiteSpider


def main():
    process = CrawlerProcess(get_project_settings())
    failures = []
    process.crawl(ExtSiteSpider).addErrback(failures.append)
    process.start()  # Wait for the crawl and its pipelines to finish.
    if failures:
        failures[0].raiseException()

    search_external_podcast_services()
    print("done")


if __name__ == "__main__":
    main()
