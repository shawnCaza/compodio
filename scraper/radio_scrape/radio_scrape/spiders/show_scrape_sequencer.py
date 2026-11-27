import argparse

from dotenv import load_dotenv
from scrapy.crawler import CrawlerProcess
from scrapy.utils.project import get_project_settings
from twisted.internet.defer import inlineCallbacks
from twisted.internet.task import deferLater

from radio_scrape.radio_scrape.spiders.cjlo import (
    CJLO_SETTINGS,
    CjloEpisodesSpider,
    CjloShowsSpider,
)


@inlineCallbacks
def crawl_stations(process, cjlo_only):
    if not cjlo_only:
        from radio_scrape.radio_scrape.spiders.cfru_shows import CfruShowsSpider
        from radio_scrape.radio_scrape.spiders.ciut_shows import CiutShowsSpider
        from radio_scrape.radio_scrape.spiders.ckut_shows import CkutShowsSpider

        for spider in (CiutShowsSpider, CfruShowsSpider, CkutShowsSpider):
            yield process.crawl(spider)

        # These spiders read their show lists at import time.
        from radio_scrape.radio_scrape.spiders.cfru_eps import CfruEps
        from radio_scrape.radio_scrape.spiders.ciut_eps import CiutEps
        from radio_scrape.radio_scrape.spiders.ckut_eps import CkutEps

        for spider in (CiutEps, CkutEps, CfruEps):
            yield process.crawl(spider)

    yield process.crawl(CjloShowsSpider)

    from twisted.internet import reactor

    # Each spider creates a fresh downloader, so preserve CJLO's delay at the handoff.
    yield deferLater(reactor, CJLO_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
    yield process.crawl(CjloEpisodesSpider)


def main():
    parser = argparse.ArgumentParser(description="Update Compodio show and episode archives.")
    parser.add_argument("--cjlo-only", action="store_true", help="Scrape the CJLO episode archive only.")
    args = parser.parse_args()

    load_dotenv()
    process = CrawlerProcess(get_project_settings())
    failures = []
    crawl = crawl_stations(process, args.cjlo_only).addErrback(failures.append)
    if not crawl.called:
        from twisted.internet import reactor

        # The handoff has no active crawler, so wait for the whole sequence to finish.
        crawl.addBoth(lambda _: reactor.callWhenRunning(reactor.stop))
        process.start(stop_after_crawl=False)
    if failures:
        failures[0].raiseException()


if __name__ == "__main__":
    main()
