from datetime import datetime
import unittest

from scrapy.http import HtmlResponse

from radio_scrape.radio_scrape.spiders.rdl import ARCHIVE, ORIGIN, archive_recording, broadcast_date


class RdlTests(unittest.TestCase):
    def test_uses_first_airtime_and_skips_listen_only_or_expiring_recordings(self):
        url = f"{ORIGIN}/sites/default/files/audio/2026/11/20261127-otonplayback-a27387.mp3"

        def page(download, expiration=""):
            return HtmlResponse(ARCHIVE, encoding="utf-8", body=f"""
                <article>
                    <h2 class="node-title">O-Ton Playback 27.11.2026</h2>
                    <div class="field-name-field-series">
                        <div class="field-item"><a href="/sendung/o-ton-playback">O-Ton Playback</a></div>
                    </div>
                    <div class="field-name-field-showtime">
                        <span class="date-display-single" content="2026-12-01T14:00:00+01:00"></span>
                        <span class="date-display-single" content="2026-11-27T19:00:00+01:00"></span>
                    </div>
                    <div class="rdl-audio-playbutton">{download}{expiration}</div>
                    <div class="rdl-audio-meta"><a class="audio" href="{url}">Audio</a></div>
                </article>
            """)

        download = f'<a class="download" href="{url}">Download</a>'
        response = page(download)
        article = response.css("article")
        aired = broadcast_date(article)
        self.assertEqual(archive_recording(response, article, aired), (
            f"{ORIGIN}/sendung/o-ton-playback", "O-Ton Playback",
            datetime(2026, 11, 27, 13), url, None,
        ))
        expired = page(download, '<span class="expiration">Noch 6 Tage verfügbar</span>')
        self.assertIsNone(archive_recording(expired, expired.css("article"), aired))
        listen_only = page("")
        self.assertIsNone(archive_recording(listen_only, listen_only.css("article"), aired))
