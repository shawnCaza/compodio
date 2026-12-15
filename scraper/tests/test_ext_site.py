import unittest
from unittest.mock import Mock

from scrapy import Request
from scrapy.http import HtmlResponse, XmlResponse

from radio_scrape.radio_scrape.spiders.ext_site import ExtSiteSpider, podcast_page


SHOW = {"id": 79, "showName": "Breezy Breakfast Radio"}
PODBEAN = "https://breezybreakfastradiohour.podbean.com/"
SOUNDCLOUD = "https://soundcloud.com/program/sets/breezy-breakfast"


def page(url, markup):
    return HtmlResponse(url, request=Request(url), body=markup, encoding="utf-8")


class ExtSiteTests(unittest.TestCase):
    def setUp(self):
        self.spider = ExtSiteSpider()
        self.spider.database = Mock()

    def test_identifies_platform_show_pages_without_accepting_feeds_or_tracks(self):
        self.assertEqual(podcast_page(PODBEAN + "?ref=station"), ("podbean", PODBEAN))
        self.assertEqual(podcast_page(SOUNDCLOUD), ("soundcloud", SOUNDCLOUD))
        for url in (
            "https://feed.podbean.com/show/feed.xml",
            PODBEAN + "e/sample-episode/",
            "https://feeds.soundcloud.com/users/soundcloud:users:123/sounds.rss",
            "https://soundcloud.com/program/track",
            "https://soundcloud.com/discover",
            "https://soundcloud.com.example.org/program",
        ):
            with self.subTest(url=url):
                self.assertIsNone(podcast_page(url))

    def test_direct_podbean_page_matches_the_full_show_title(self):
        response = page(PODBEAN, '<meta property="og:title" content="Breezy Breakfast Radio Hour">')
        items = list(self.spider.parse(response, SHOW))
        self.assertEqual([dict(item) for item in items], [{"show_id": 79, "link": PODBEAN, "feed_type": "podbean"}])

    def test_station_page_discovers_and_verifies_an_explicit_show_website(self):
        website = "https://breezy.example/"
        station = page(
            "https://cfru.ca/program/breezy-breakfast",
            f'<h1>Breezy Breakfast Radio</h1><a href="{website}">Show website</a><a href="{SOUNDCLOUD}">Listen</a>',
        )
        site_request, platform_request = list(self.spider.parse_station(station, SHOW))
        self.assertTrue(site_request.cb_kwargs["save_website"])
        self.assertFalse(platform_request.cb_kwargs["save_website"])
        list(site_request.callback(page(website, "<title>Breezy Breakfast Radio Hour</title>"), **site_request.cb_kwargs))
        self.spider.database.fill_show_website.assert_called_once_with(79, website)

        items = list(platform_request.callback(
            page(SOUNDCLOUD, "<title>Breezy Breakfast Radio Hour</title>"), **platform_request.cb_kwargs,
        ))
        self.assertEqual([item["feed_type"] for item in items], ["soundcloud"])

    def test_platform_website_fallback_requires_a_verified_show_page(self):
        station = page("https://cfru.ca/program/breezy-breakfast", f'<h1>Breezy Breakfast Radio</h1><a href="{PODBEAN}">Podcast</a>')
        request, = self.spider.parse_station(station, SHOW)
        self.assertEqual(list(request.callback(page(PODBEAN, "<title>Unrelated podcast</title>"), **request.cb_kwargs)), [])
        self.spider.database.fill_show_website.assert_not_called()
        self.assertEqual(len(list(request.callback(page(PODBEAN, "<h1>Breezy Breakfast Radio Hour</h1>"), **request.cb_kwargs))), 1)
        self.spider.database.fill_show_website.assert_called_once_with(79, PODBEAN)

    def test_raw_rss_cannot_be_saved_as_a_show_website(self):
        response = XmlResponse("https://example.org/feed.xml", body="<rss><channel><title>Breezy Breakfast Radio</title></channel></rss>", encoding="utf-8")
        self.assertEqual(list(self.spider.parse(response, SHOW, save_website=True)), [])
        self.spider.database.fill_show_website.assert_not_called()
