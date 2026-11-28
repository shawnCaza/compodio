from datetime import datetime
import unittest

from radio_scrape.radio_scrape.spiders.fourzzz import BRISBANE, recordings


class FourzzzTests(unittest.TestCase):
    def test_brisbane_airs_map_to_the_exact_hourly_replay(self):
        original = {"start": "2026-11-23 12:00:00", "duration": 3600}
        episodes = {
            "first": original,
            "duplicate": original,
            "partial_hour": {"start": "2026-11-24 12:30:00", "duration": 3600},
            "still_live": {"start": "2026-11-29 12:00:00", "duration": 7200},
            "status": "FETCHED",
        }
        self.assertEqual(
            list(recordings(episodes, datetime(2026, 11, 29, 12, 30, tzinfo=BRISBANE))),
            [(datetime(2026, 11, 22, 21), "https://undead.4zzz.fm/4zzz/2026-11-23-12-00.mp3")],
        )
