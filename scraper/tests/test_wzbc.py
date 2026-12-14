from collections import defaultdict
from datetime import datetime
import unittest

from scrapy.http import HtmlResponse

from radio_scrape.radio_scrape.spiders.wzbc import ZONE, logged_hours, WzbcShowsSpider, WzbcEpisodesSpider


def log(identifier, name, start, end, flags="spin-cal-pl"):
    return dict(id=identifier, title=name, text="DJ", start=start, end=end,
                className=flags, url=f"/WZBC/pl/{identifier}/show")


class WzbcTests(unittest.TestCase):
    def test_overlaps_partial_hours_automation_and_in_progress_files_are_excluded(self):
        rows = [
            log(1, "Night Music", "2026-12-02T23:00:00-0500", "2026-12-03T02:00:00-0500"),
            log(2, "Overlap", "2026-12-03T00:15:00-0500", "2026-12-03T00:30:00-0500"),
            log(3, "Robot", "2026-12-03T03:00:00-0500", "2026-12-03T04:00:00-0500", "spin-cal-pl automated"),
            log(4, "Future", "2026-12-03T04:00:00-0500", "2026-12-03T06:00:00-0500"),
            log(5, "Schedule", "2026-12-03T02:00:00-0500", "2026-12-03T03:00:00-0500", "spin-cal-show"),
        ]
        result = list(logged_hours(rows, datetime(2026, 12, 3, 5, 2, tzinfo=ZONE)))
        self.assertEqual([r[2].hour for r in result], [23, 1])
        self.assertTrue(result[1][3].endswith("thu_dec_3_2026/1am.mp3"))

    def test_artwork_and_description_come_from_the_show_header(self):
        spider = WzbcShowsSpider()
        spider.shows = {}
        spider.excluded = set()
        body = b'''<div class="head playlist"><h3 class="show-title"><a href="/WZBC/show/123/Test">Test</a></h3>
        <div class="description"><p>Programme description</p><p>More about the show</p></div>
        <div class="image"><img src="/images/Show/123.jpg"></div></div>
        <img src="https://example.com/album.jpg">'''
        response = HtmlResponse("https://spinitron.com/WZBC/pl/1/Test", body=body, encoding="utf-8")
        item = next(spider.parse_show(response, "test", {"title": "Test special episode", "text": "DJ"}))
        self.assertEqual(item["showName"], "Test")
        self.assertEqual(item["img"], "https://spinitron.com/images/Show/123.jpg")
        self.assertEqual(item["desc"], "Programme description\n\nMore about the show")

    def test_episode_alias_reuses_the_canonical_show_and_deduplicates_audio(self):
        spider = WzbcEpisodesSpider()
        spider.shows = {"green-dabu": {"id": 12}}
        spider.excluded = set()
        spider.known = defaultdict(set)
        response = HtmlResponse("https://spinitron.com/WZBC/pl/1/dated-title", body=b'<div class="head playlist"><h3 class="show-title"><a>Green DABU</a></h3></div>', encoding="utf-8")
        recordings = [(None, datetime(2026, 12, 9, 10), "http://stream.wzbc.org:8080/archive/wzbc/wed_dec_9_2026/10am.mp3")]
        requests = list(spider.resolve_alias(response, recordings))
        self.assertEqual(requests[0].cb_kwargs["show_id"], 12)
        self.assertEqual(list(spider.resolve_alias(response, recordings)), [])
