import unittest
from datetime import datetime
from unittest.mock import patch

from scrapy import Request
from scrapy.http import HtmlResponse, XmlResponse

from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.spiders.ciut_shows import desc


class CiutDescriptionTests(unittest.TestCase):
    def test_preserves_description_blocks_and_skips_station_metadata(self):
        response = HtmlResponse("https://ciut.fm/example/", encoding="utf-8", body="""
            <meta name="description" content="Intro">
            <div class="column_attr">
                <h1>Example</h1>
                <p><strong>Friday 11:00am-12:00pm</strong></p>
                <p>Example!</p>
                <p>Intro</p>
                <p>Contact: <a href="mailto:host@example.com">email us</a></p>
                <div><p>More about the show<br>and its guests.</p></div>
                <p>&nbsp;<strong>Hosts:</strong></p>
                <p>A host biography.</p>
            </div>
        """)
        self.assertEqual(desc(response), "Intro\n\nMore about the show\nand its guests.")

    def test_escapes_meta_fallback(self):
        response = HtmlResponse("https://ciut.fm/example/", encoding="utf-8", body="""
            <meta name="description" content="Jazz &amp; &lt;b&gt;more&lt;/b&gt;">
        """)
        self.assertEqual(desc(response), "Jazz & more")

    def test_podbean_keeps_publication_time_and_the_original_title(self):
        with (
            patch.object(MySQL, "get_shows_by_source", return_value=[]),
            patch.object(MySQL, "get_newest_ep_by_source", return_value=[]),
        ):
            from radio_scrape.radio_scrape.spiders.ciut_eps import CiutEps

        url = "https://feed.podbean.com/example/feed.xml"
        response = XmlResponse(url, request=Request(url, meta={"show_id": 42, "most_recent_ep_date": None}),
                               body=b"""<rss><channel>
            <item><title>November 28, 2026 - Groove Concept Radio</title>
            <pubDate>Sun, 06 Dec 2026 17:15:00 -0500</pubDate>
            <enclosure url="https://example.org/recording.mp3" length="12345"/></item>
        </channel></rss>""")
        episode, = CiutEps().parse_podbean_feed(response)
        self.assertEqual(episode["source_title"], "November 28, 2026 - Groove Concept Radio")
        self.assertEqual(episode["published_at"], datetime(2026, 12, 6, 22, 15))
        self.assertEqual(episode["ep_date"], episode["published_at"])
