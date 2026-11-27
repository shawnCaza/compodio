import argparse

from dotenv import load_dotenv
from scrapy.crawler import CrawlerProcess
from scrapy.utils.project import get_project_settings
from twisted.internet.defer import inlineCallbacks
from twisted.internet.task import deferLater

from radio_scrape.radio_scrape.spiders.cfro import (
    CFRO_SETTINGS,
    CfroEpisodesSpider,
    CfroShowsSpider,
)
from radio_scrape.radio_scrape.spiders.cjlo import (
    CJLO_SETTINGS,
    CjloEpisodesSpider,
    CjloShowsSpider,
)
from radio_scrape.radio_scrape.spiders.rinse import (
    RINSE_SETTINGS,
    RinseEpisodesSpider,
    RinseShowsSpider,
)
from radio_scrape.radio_scrape.spiders.wmbr import (
    WMBR_SETTINGS,
    WmbrEpisodesSpider,
    WmbrShowsSpider,
)
from radio_scrape.radio_scrape.spiders.wwoz import (
    WWOZ_SETTINGS,
    WwozEpisodesSpider,
    WwozShowsSpider,
)


@inlineCallbacks
def crawl_stations(process, cjlo_only, wwoz_only=False, wwoz_programs=None):
    if not (cjlo_only or wwoz_only):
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

    from twisted.internet import reactor

    # Each spider creates a fresh downloader. Preserve each station's delay at handoff.
    if not wwoz_only:
        yield process.crawl(CjloShowsSpider)
        yield deferLater(reactor, CJLO_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(CjloEpisodesSpider)
    if not cjlo_only:
        yield process.crawl(WwozShowsSpider, programs=wwoz_programs)
        yield deferLater(reactor, WWOZ_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(WwozEpisodesSpider, programs=wwoz_programs)
    if not (cjlo_only or wwoz_only):
        yield process.crawl(RinseShowsSpider)
        yield deferLater(reactor, RINSE_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(RinseEpisodesSpider)
        yield process.crawl(WmbrShowsSpider)
        yield deferLater(reactor, WMBR_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(WmbrEpisodesSpider)
        yield process.crawl(CfroShowsSpider)
        yield deferLater(reactor, CFRO_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(CfroEpisodesSpider)


def main():
    parser = argparse.ArgumentParser(description="Update Compodio show and episode archives.")
    station = parser.add_mutually_exclusive_group()
    station.add_argument("--cjlo-only", action="store_true", help="Scrape the CJLO episode archive only.")
    station.add_argument("--wwoz-only", action="store_true", help="Scrape the WWOZ episode archive only.")
    parser.add_argument("--wwoz-program", action="append", metavar="SLUG",
                        help="With --wwoz-only, limit the crawl to a WWOZ program URL slug. Repeat as needed.")
    args = parser.parse_args()
    if args.wwoz_program and not args.wwoz_only:
        parser.error("--wwoz-program requires --wwoz-only")

    load_dotenv()
    process = CrawlerProcess(get_project_settings())
    failures = []
    crawl = crawl_stations(process, args.cjlo_only, args.wwoz_only, args.wwoz_program).addErrback(failures.append)
    if not crawl.called:
        from twisted.internet import reactor

        # The handoff has no active crawler, so wait for the whole sequence to finish.
        crawl.addBoth(lambda _: reactor.callWhenRunning(reactor.stop))
        process.start(stop_after_crawl=False)
    if failures:
        failures[0].raiseException()


if __name__ == "__main__":
    main()
