from datetime import datetime
import unittest

from scrapy.http import HtmlResponse

from radio_scrape.radio_scrape.spiders.cfrc import TORONTO, archive_recordings


def recording(label, filename):
    return f"""
        <div class="audio-wrapper">
          {label}<br>
          <audio><source type="audio/mpeg" src="https://audio.cfrc.ca/archives/{filename}.mp3"></audio>
        </div>
    """


class CfrcTests(unittest.TestCase):
    def test_imports_complete_program_hours_and_skips_partial_or_unrelated_files(self):
        rows = [
            recording("November 23 2026 at 6:00 pm", "2026-11-23-18"),
            recording("November 23 2026 Hour 2", "2026-11-23-19"),
            recording("November 23 2026 Hour 3", "2026-11-23-20"),
            recording("November 28 2026 at 8:00 am", "2026-11-28-08"),
            recording("November 28 2026 Hour 2", "2026-11-28-09"),
            recording("November 28 2026 Hour 3", "2026-11-28-10"),
            recording("November 26 2026 at 1:00 pm", "2026-11-26-13"),
            recording("November 26 2026 Hour 2", "2026-11-26-14"),
            recording("November 16 2026 at 6:00 pm", "2026-11-15-18"),
            recording("October 12 2026 at 6:00 pm", "2026-10-12-18"),
        ]
        response = HtmlResponse("https://radio.cfrc.ca/programs/15", encoding="utf-8", body=f"""
            <h3>Timeslot(s)</h3>
            <p>Monday, 6:00 pm for 120 minutes.</p>
            <p>Thursday, 1:00 pm for 90 minutes.</p>
            <p>Saturday, 8:00 am for 180 minutes.</p>
            <h3>Genre: Rock</h3>
            <div id="programArchivesContainer">{''.join(rows)}</div>
        """)
        actual = list(archive_recordings(response, datetime(2026, 11, 28, 10, tzinfo=TORONTO)))
        self.assertEqual([item[0] for item in actual], [
            datetime(2026, 11, 23, 18),
            datetime(2026, 11, 23, 19),
            datetime(2026, 11, 28, 8),
        ])
