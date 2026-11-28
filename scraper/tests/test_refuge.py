from collections import defaultdict
from datetime import datetime, timezone
import unittest

from radio_scrape.radio_scrape.spiders.refuge import (
    AUDIO_HOST,
    CONTENTFUL_SPACE,
    RefugeShowsSpider,
    episode_time,
    recording,
)


class RefugeTests(unittest.TestCase):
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
