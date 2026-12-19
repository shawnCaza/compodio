from collections import defaultdict
from datetime import datetime, timezone
import unittest
from scrapy.http import HtmlResponse

from radio_scrape.radio_scrape.spiders.refuge import (
    AUDIO_HOST,
    CONTENTFUL_SPACE,
    RefugeShowsSpider,
    episode_time,
    recording,
    recording_page,
    page_paragraphs,
    recurring_prose,
)


class RefugeTests(unittest.TestCase):
    def test_series_description_must_be_confirmed_on_distinct_broadcasts(self):
        a = datetime(2026, 11, 1)
        b = datetime(2026, 11, 15)
        repeated = "Example is a monthly radio show featuring interviews with musicians."
        self.assertEqual(recurring_prose([
            (a, (repeated, "This week we speak with a guest about their latest release.")),
            (b, (repeated, "An exclusive set for this special edition of the show.")),
        ], "Example"), repeated)
        self.assertEqual(recurring_prose([(a, (repeated,))], "Example"), "")
        self.assertEqual(recurring_prose([(a, (repeated,)), (a, (repeated,))], "Example"), "")
        generic = "The station supports local music and community organisations across Berlin."
        self.assertEqual(recurring_prose([(a, (generic,)), (b, (generic,))], "Example"), "")
        self.assertEqual(recurring_prose([
            (a, (repeated, generic)), (b, (repeated, generic)),
        ], "Example"), repeated)

    def test_episode_page_only_extracts_matched_prose_before_related_shows(self):
        url = "https://refugeworldwide.com/radio/example-1-nov-2026"
        page = HtmlResponse(url, encoding="utf-8", body="""
            <main><h1>Example | DJ A</h1><ul><li>Genre</li></ul>
            <div><p>Example is a monthly radio show featuring interviews with musicians.</p></div>
            <h2>Related Shows</h2><p>Not part of the description.</p>
            </main><footer><p>Station boilerplate.</p></footer>
        """)
        self.assertEqual(recording_page({"slug": "example-1-nov-2026"}), url)
        self.assertIsNone(recording_page({"url": "https://other-site.example/radio/example"}))
        self.assertEqual(page_paragraphs(page, "example"), (
            "Example is a monthly radio show featuring interviews with musicians.",
        ))
        self.assertEqual(page_paragraphs(page, "wrong-show"), ())

    def test_archive_requests_only_station_episode_pages_and_emits_shared_prose(self):
        spider = RefugeShowsSpider()
        spider.now = datetime(2026, 11, 28, 11, tzinfo=timezone.utc)
        spider.shows = {}
        spider.prepare(None)
        for day in (1, 15):
            spider.accept_recording("example", "Example", "DJ", datetime(2026, 11, day),
                                    str(day), None, row={"slug": f"example-{day}"})
        request, = spider.finish_archive()
        def page(request):
            return HtmlResponse(request.url, encoding="utf-8", body="""
                <main><h1>Example | DJ</h1><p>Example is a monthly radio show featuring interviews with musicians.</p>
                <h2>Related Shows</h2></main>
            """)
        next_request, = spider.parse_description(page(request), **request.cb_kwargs)
        item, = spider.parse_description(page(next_request), **next_request.cb_kwargs)
        self.assertEqual(item["desc"], "Example is a monthly radio show featuring interviews with musicians.")
        self.assertEqual(item["host"], "DJ")

    def test_direct_mp3s_are_grouped_by_station_title_and_timestamps_are_converted(self):
        audio = f"https://{AUDIO_HOST}{CONTENTFUL_SPACE}a%20b.mp3"
        row = {"title": "The Breakfast Show  | Nadia Wise", "date": "2026-11-27T15:00:00.000Z", "audioFile": audio}
        item = recording(row, episode_time(row))
        self.assertEqual(item[:5], ("the-breakfast-show", "The Breakfast Show", "Nadia Wise", datetime(2026, 11, 27, 10), audio))
        row["audioFile"] = "https://soundcloud.com/refugeworldwide/file.mp3"
        self.assertIsNone(recording(row, episode_time(row)))

    def test_series_eligibility_requires_distinct_recordings_at_least_a_week_apart(self):
        spider = RefugeShowsSpider()
        spider.now = datetime(2026, 11, 28, 11, tzinfo=timezone.utc)
        spider.shows = {}
        spider.series = defaultdict(dict)
        spider.accept_recording("example", "Example", "A", datetime(2026, 11, 28), "same", None)
        spider.accept_recording("example", "Example", "A", datetime(2026, 11, 8), "same", None)
        spider.accept_recording("example", "Example", "B", datetime(2026, 11, 27), "different", None)
        self.assertEqual(list(spider.finish_archive()), [])
        spider.accept_recording("example", "Example", "A", datetime(2026, 11, 10), "another", None)
        result, = spider.finish_archive()
        self.assertEqual(result["showName"], "Example")
        self.assertIsNone(result["host"])
        self.assertIsNone(result["img"])
