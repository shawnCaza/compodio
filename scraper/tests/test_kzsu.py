from datetime import date, datetime
import unittest

from radio_scrape.radio_scrape.spiders.kzsu import PACIFIC, SEGMENT, logged_recordings


class KzsuTests(unittest.TestCase):
    def test_only_publishes_unambiguous_finished_hours_from_the_broadcast_log(self):
        def playlist(name, day, airtime, rebroadcast=False):
            return {"id": name, "attributes": {
                "name": name, "date": day, "time": airtime, "rebroadcast": rebroadcast,
            }}

        day = date(2026, 11, 27)
        rows = [
            playlist("After Hours", "2026-11-26", "2300-0100"),
            playlist("Soul Street", "2026-11-27", "1800-2200"),
            playlist("Added Segment", "2026-11-27", "1915-1930"),
            playlist("Encore", "2026-11-27", "1000-1100", rebroadcast=True),
            playlist("Zootopia", "2026-11-27", "1100-1200"),
        ]
        now = datetime(2026, 11, 27, 21, 30, tzinfo=PACIFIC)
        result = [(key, airtime, url) for key, _, airtime, url in logged_recordings(rows, day, now)]
        self.assertEqual(result, [
            ("after-hours", datetime(2026, 11, 27, 3), f"{SEGMENT}?showtime=2026-11-27T0000"),
            ("soul-street", datetime(2026, 11, 27, 21), f"{SEGMENT}?showtime=2026-11-27T1800"),
            ("soul-street", datetime(2026, 11, 27, 23), f"{SEGMENT}?showtime=2026-11-27T2000"),
        ])
