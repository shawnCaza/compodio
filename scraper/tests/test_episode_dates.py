from datetime import datetime, date, time
import unittest

from radio_scrape.radio_scrape.episode_dates import broadcast_calendar


class EpisodeDateTests(unittest.TestCase):
    def test_broadcast_date_uses_the_stations_calendar(self):
        self.assertEqual(
            broadcast_calendar("4zzz_episodes", datetime(2026, 12, 6, 16)),
            (date(2026, 12, 7), time(7)),
        )

    def test_date_only_and_ambiguous_sources_keep_their_precision(self):
        value = datetime(2026, 12, 6)
        self.assertEqual(broadcast_calendar("ckdu_episodes", value), (value.date(), None))
        self.assertEqual(broadcast_calendar("ciut_episodes", value), (None, None))
        self.assertEqual(broadcast_calendar("blau_episodes", value), (None, None))
