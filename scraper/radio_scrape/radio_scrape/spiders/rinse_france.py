from radio_scrape.radio_scrape.spiders.rinse import PARIS, RinseEpisodesSpider, RinseShowsSpider


class RinseFranceShowsSpider(RinseShowsSpider):
    name = "rinse_france_shows"
    source = "rinse-france"
    channel = "france"
    station_timezone = PARIS


class RinseFranceEpisodesSpider(RinseEpisodesSpider):
    name = "rinse_france_episodes"
    source = "rinse-france"
    channel = "france"
    station_timezone = PARIS
