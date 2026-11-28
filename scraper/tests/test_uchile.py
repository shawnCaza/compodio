from datetime import datetime
import unittest

from scrapy.http import HtmlResponse

from radio_scrape.radio_scrape.spiders.uchile import ARCHIVE, AUDIO_HOST, chapter_recordings


class UchileTests(unittest.TestCase):
    def test_archive_preserves_station_dates_and_only_accepts_direct_station_mp3s(self):
        def row(label, source):
            return f"""
                <li class="vae-chapter-item">
                    <div class="vae-chapter-date">{label}</div>
                    <audio><source src="{source}" type="audio/mpeg"></audio>
                </li>
            """

        mp3 = f"https://{AUDIO_HOST}/wp-content/uploads/2026/11/educación.mp3"
        response = HtmlResponse(ARCHIVE, encoding="utf-8", body="".join([
            row("Miércoles 18 Noviembre 2026 · 15:00 hrs", mp3),
            row("Miércoles 31 Noviembre 2026", mp3),
            row("Martes 24 Noviembre 2026", mp3 + "?expires=17"),
            row("Martes 24 Noviembre 2026", "https://other.example/podcast.mp3"),
        ]))
        self.assertEqual(list(chapter_recordings(response)), [
            (datetime(2026, 11, 18), mp3.replace("ó", "%C3%B3")),
        ])
