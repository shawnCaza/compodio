import unittest

from scrapy.http import HtmlResponse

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
