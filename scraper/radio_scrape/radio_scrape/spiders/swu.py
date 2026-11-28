from radio_scrape.radio_scrape.spiders.rinse import RinseEpisodesSpider, RinseShowsSpider


class SwuShowsSpider(RinseShowsSpider):
    name = "swu_shows"
    source = "swu"
    channel = "swu"


class SwuEpisodesSpider(RinseEpisodesSpider):
    name = "swu_episodes"
    source = "swu"
    channel = "swu"
