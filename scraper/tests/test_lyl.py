from datetime import datetime
import unittest

from radio_scrape.radio_scrape.spiders.lyl import MEDIA_HOST, episode_time, recording


class LylTests(unittest.TestCase):
    def test_uses_archive_show_slug_and_timestamp_for_direct_mp3(self):
        audio = f"https://{MEDIA_HOST}/uploads/émission.mp3"
        row = {
            "title": "6 Feet Deep – November",
            "show": {"title": "6 Feet Deep", "slug": "6-Feet-Deep"},
            "audio": {"url": audio, "mime": "audio/mpeg"},
        }
        aired = episode_time("2026-11-26T20:00:00.000Z")
        self.assertEqual(recording(row, aired), (
            "https://lyl.live/show/6-Feet-Deep",
            datetime(2026, 11, 26, 15),
            audio.replace("é", "%C3%A9"),
        ))
        self.assertIsNone(recording({**row, "title": "6 Feet Deep (rediffusion)"}, aired))
        self.assertIsNone(recording({
            **row, "audio": {"url": audio + "?expires=60", "mime": "audio/mpeg"},
        }, aired))
        self.assertIsNone(episode_time("2026-11-26T20:00:00"))
