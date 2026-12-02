from datetime import datetime
import unittest
from unittest.mock import patch

from scrapy import Request
from scrapy.http import HtmlResponse

from radio_scrape.radio_scrape.scraper_MySQL import MySQL


class CfruEpisodeTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with (
            patch.object(MySQL, "get_shows_by_source", return_value=[]),
            patch.object(MySQL, "get_newest_ep_by_source", return_value=[]),
        ):
            from radio_scrape.radio_scrape.spiders.cfru_eps import CfruEps

        cls.spider = CfruEps()

    def test_trail_mix_search_results_belong_to_separate_feeds(self):
        body = """
            <div class="archiveList-post">
                <div class="archive-title">Trail Mix Radio – December 1, 2026 at 10:00</div>
                <a href="https://archive.cfru.ca/trail-mix-radio.mp3">play</a>
            </div>
            <div class="archiveList-post">
                <div class="archive-title">Trail Mix – October 2, 2024 at 20:00</div>
                <a href="https://archive.cfru.ca/trail-mix.mp3">play</a>
            </div>
        """
        url = "https://www.cfru.ca/?s=Trail%20Mix&posttype_search=mcm_recording"
        for show_name, show_id, date, audio_file in (
            ("Trail Mix", 106, datetime(2024, 10, 2, 20), "trail-mix.mp3"),
            ("Trail Mix Radio", 1592911, datetime(2026, 12, 1, 10), "trail-mix-radio.mp3"),
        ):
            with self.subTest(show=show_name):
                request = Request(url, meta={
                    "id": show_id, "show_name": show_name, "original_show_id": None,
                })
                response = HtmlResponse(url, body=body, encoding="utf-8", request=request)
                episode, = self.spider.parse(response)
                self.assertEqual(episode["show_id"], show_id)
                self.assertEqual(episode["ep_date"], date)
                self.assertEqual(episode["mp3"], f"https://archive.cfru.ca/{audio_file}")
