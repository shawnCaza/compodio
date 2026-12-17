import argparse
import logging

from dotenv import load_dotenv
from radio_scrape.radio_scrape.episode_rotation import MIDDLEWARE
from radio_scrape.radio_scrape.show_categories import refresh
from scrapy.crawler import CrawlerProcess
from scrapy.utils.project import get_project_settings
from twisted.internet.defer import inlineCallbacks
from twisted.internet.task import deferLater

from radio_scrape.radio_scrape.spiders.cfro import (
    CFRO_SETTINGS,
    CfroEpisodesSpider,
    CfroShowsSpider,
)
from radio_scrape.radio_scrape.spiders.cfrc import (
    CFRC_SETTINGS,
    CfrcEpisodesSpider,
    CfrcShowsSpider,
)
from radio_scrape.radio_scrape.spiders.cjlo import (
    CJLO_SETTINGS,
    CjloEpisodesSpider,
    CjloShowsSpider,
)
from radio_scrape.radio_scrape.spiders.ckdu import (
    CKDU_SETTINGS,
    CkduEpisodesSpider,
    CkduShowsSpider,
)
from radio_scrape.radio_scrape.spiders.fourzzz import (
    FOURZZZ_SETTINGS,
    FourzzzEpisodesSpider,
    FourzzzShowsSpider,
)
from radio_scrape.radio_scrape.spiders.kgnu import (
    KGNU_SETTINGS,
    KgnuEpisodesSpider,
    KgnuShowsSpider,
)
from radio_scrape.radio_scrape.spiders.kfai import (
    KFAI_SETTINGS,
    KfaiEpisodesSpider,
    KfaiShowsSpider,
)
from radio_scrape.radio_scrape.spiders.blau import BLAU_SETTINGS, BlauShowsSpider, BlauEpisodesSpider
from radio_scrape.radio_scrape.spiders.radioz import RADIOZ_SETTINGS, RadiozShowsSpider, RadiozEpisodesSpider
from radio_scrape.radio_scrape.spiders.radiox import RADIOX_SETTINGS, RadioxShowsSpider, RadioxEpisodesSpider
from radio_scrape.radio_scrape.spiders.kool import KOOL_SETTINGS, KoolShowsSpider, KoolEpisodesSpider
from radio_scrape.radio_scrape.spiders.bermudafunk import BERMUDAFUNK_SETTINGS, BermudafunkShowsSpider, BermudafunkEpisodesSpider
from radio_scrape.radio_scrape.spiders.wfmu import WFMU_SETTINGS, WfmuShowsSpider, WfmuEpisodesSpider
from radio_scrape.radio_scrape.spiders.threed import THREED_SETTINGS, ThreedShowsSpider, ThreedEpisodesSpider
from radio_scrape.radio_scrape.spiders.wzbc import WZBC_SETTINGS, WzbcShowsSpider, WzbcEpisodesSpider
from radio_scrape.radio_scrape.spiders.kzsu import (
    KZSU_SETTINGS,
    KzsuEpisodesSpider,
    KzsuShowsSpider,
)
from radio_scrape.radio_scrape.spiders.lyl import (
    LYL_SETTINGS,
    LylEpisodesSpider,
    LylShowsSpider,
)
from radio_scrape.radio_scrape.spiders.rdl import (
    RDL_SETTINGS,
    RdlEpisodesSpider,
    RdlShowsSpider,
)
from radio_scrape.radio_scrape.spiders.refuge import (
    REFUGE_SETTINGS,
    RefugeEpisodesSpider,
    RefugeShowsSpider,
)
from radio_scrape.radio_scrape.spiders.rinse import (
    RINSE_SETTINGS,
    RinseEpisodesSpider,
    RinseShowsSpider,
)
from radio_scrape.radio_scrape.spiders.rinse_france import (
    RinseFranceEpisodesSpider,
    RinseFranceShowsSpider,
)
from radio_scrape.radio_scrape.spiders.swu import SwuEpisodesSpider, SwuShowsSpider
from radio_scrape.radio_scrape.spiders.uchile import (
    UC_SETTINGS,
    UchileEpisodesSpider,
    UchileShowsSpider,
)
from radio_scrape.radio_scrape.spiders.wcbn import (
    WCBN_SETTINGS,
    WcbnEpisodesSpider,
    WcbnShowsSpider,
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
from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.group_wwoz_editions import group_editions
from radio_scrape.radio_scrape.wwoz_series import OVERNIGHT


SEQUENCER_LOCK = "community-podcast-show-scrape"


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
        yield deferLater(reactor, RINSE_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(RinseFranceShowsSpider)
        yield deferLater(reactor, RINSE_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(RinseFranceEpisodesSpider)
        yield deferLater(reactor, RINSE_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(SwuShowsSpider)
        yield deferLater(reactor, RINSE_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(SwuEpisodesSpider)
        yield deferLater(reactor, RINSE_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(KoolShowsSpider)
        yield deferLater(reactor, KOOL_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(KoolEpisodesSpider)
        yield process.crawl(WmbrShowsSpider)
        yield deferLater(reactor, WMBR_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(WmbrEpisodesSpider)
        yield process.crawl(CfroShowsSpider)
        yield deferLater(reactor, CFRO_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(CfroEpisodesSpider)
        yield process.crawl(WcbnShowsSpider)
        yield deferLater(reactor, WCBN_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(WcbnEpisodesSpider)
        yield process.crawl(CkduShowsSpider)
        yield deferLater(reactor, CKDU_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(CkduEpisodesSpider)
        yield process.crawl(KgnuShowsSpider)
        yield deferLater(reactor, KGNU_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(KgnuEpisodesSpider)
        yield process.crawl(RefugeShowsSpider)
        yield deferLater(reactor, REFUGE_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(RefugeEpisodesSpider)
        yield process.crawl(CfrcShowsSpider)
        yield deferLater(reactor, CFRC_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(CfrcEpisodesSpider)
        yield process.crawl(FourzzzShowsSpider)
        yield deferLater(reactor, FOURZZZ_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(FourzzzEpisodesSpider)
        yield process.crawl(KfaiShowsSpider)
        yield deferLater(reactor, KFAI_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(KfaiEpisodesSpider)
        yield process.crawl(UchileShowsSpider)
        yield deferLater(reactor, UC_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(UchileEpisodesSpider)
        yield process.crawl(BlauShowsSpider)
        yield deferLater(reactor, BLAU_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(BlauEpisodesSpider)
        yield process.crawl(RadiozShowsSpider)
        yield deferLater(reactor, RADIOZ_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(RadiozEpisodesSpider)
        yield process.crawl(RadioxShowsSpider)
        yield deferLater(reactor, RADIOX_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(RadioxEpisodesSpider)
        yield process.crawl(BermudafunkShowsSpider)
        yield deferLater(reactor, BERMUDAFUNK_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(BermudafunkEpisodesSpider)
        yield process.crawl(WfmuShowsSpider)
        yield deferLater(reactor, WFMU_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(WfmuEpisodesSpider)
        yield process.crawl(ThreedShowsSpider)
        yield deferLater(reactor, THREED_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(ThreedEpisodesSpider)
        yield process.crawl(WzbcShowsSpider)
        yield deferLater(reactor, WZBC_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(WzbcEpisodesSpider)
        yield process.crawl(KzsuShowsSpider)
        yield deferLater(reactor, KZSU_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(KzsuEpisodesSpider)
        yield process.crawl(LylShowsSpider)
        yield deferLater(reactor, LYL_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(LylEpisodesSpider)
        yield process.crawl(RdlShowsSpider)
        yield deferLater(reactor, RDL_SETTINGS["DOWNLOAD_DELAY"], lambda: None)
        yield process.crawl(RdlEpisodesSpider)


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
    database = MySQL()
    connection, cursor = database.connect()
    lock_acquired = False
    try:
        cursor.execute("SELECT GET_LOCK(%s, 0) AS lock_acquired", (SEQUENCER_LOCK,))
        lock_acquired = cursor.fetchone()["lock_acquired"] == 1
        if not lock_acquired:
            logging.getLogger(__name__).warning(
                "A station scrape is already running. Skipping this scheduled run."
            )
            return

        database.use_compodio_DB(cursor)
        if not args.wwoz_only:
            # Check the migration before starting the crawl or updating archive data.
            cursor.execute("SELECT 1 FROM episode_show_checks LIMIT 0")
            cursor.fetchall()
        if not args.cjlo_only:
            group_editions(cursor, apply=True, series_name=OVERNIGHT.name)
            connection.commit()

        settings = get_project_settings()
        settings.set("DEFER_CATEGORY_REFRESH", True, priority="cmdline")
        spider_middlewares = settings.getdict("SPIDER_MIDDLEWARES")
        spider_middlewares[MIDDLEWARE] = 900
        settings.set("SPIDER_MIDDLEWARES", spider_middlewares, priority="cmdline")
        process = CrawlerProcess(settings)
        failures = []
        crawl = crawl_stations(
            process, args.cjlo_only, args.wwoz_only, args.wwoz_program
        ).addErrback(failures.append)
        if not crawl.called:
            from twisted.internet import reactor

            # The handoff has no active crawler, so wait for the whole sequence to finish.
            crawl.addBoth(lambda _: reactor.callWhenRunning(reactor.stop))
            process.start(stop_after_crawl=False)
        # Include newly eligible shows even if a later station failed.
        refresh()
        if failures:
            failures[0].raiseException()
    finally:
        try:
            if lock_acquired:
                cursor.execute("SELECT RELEASE_LOCK(%s)", (SEQUENCER_LOCK,))
        finally:
            database.close(cursor, connection)


if __name__ == "__main__":
    main()
