"""Kool FM's London archive uses the same public platform as Rinse and SWU."""
from radio_scrape.radio_scrape.spiders.rinse import RINSE_SETTINGS, RinseEpisodesSpider, RinseShowsSpider


KOOL_SETTINGS = {**RINSE_SETTINGS, "USER_AGENT": "Compodio (https://www.compodio.com)"}


class KoolShowsSpider(RinseShowsSpider):
    name = "kool_shows"
    source = "kool"
    channel = "kool"
    custom_settings = {**RinseShowsSpider.custom_settings, **KOOL_SETTINGS}


class KoolEpisodesSpider(RinseEpisodesSpider):
    name = "kool_episodes"
    source = "kool"
    channel = "kool"
    custom_settings = {**RinseEpisodesSpider.custom_settings, **KOOL_SETTINGS}
