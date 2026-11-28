from datetime import datetime
import unittest

from scrapy.http import HtmlResponse

from radio_scrape.radio_scrape.spiders.kgnu import (
    ARCHIVE_ENDPOINT,
    DENVER,
    SCHEDULE,
    archive_recordings,
    schedule_shows,
)


class KgnuTests(unittest.TestCase):
    program = "https://kgnu.org/shows/blues-legacy/"

    def test_schedule_ignores_syndicated_shows_and_aggregates_duration(self):
        response = HtmlResponse(SCHEDULE, encoding="utf-8", body=f"""
            <article class="type-shows show_type-music">
              <h3><a href="{self.program}">Blues Legacy</a></h3>
              <p class="proradio-itemmetas">6:30 pm - 9:00 pm</p>
            </article>
            <article class="type-shows show_type-syndicated-music">
              <h3><a href="/shows/etown/">eTown</a></h3>
            </article>
        """)
        self.assertEqual(schedule_shows(response), {
            self.program: {"title": "Blues Legacy", "durations": {9000}},
        })

    def test_archive_uses_actual_airtime_and_keeps_only_audios_for_matching_show(self):
        audio = "https://aa.kgnu.net/audioarchives/BluesLegacy/2026/BluesLegacy_2026-11-27.mp3"
        def row(path, date, url):
            return f"""
                <div class="archiveItem"><h5><span class="archiveTitle">
                  <a href="{path}">Blues Legacy</a> - <a href="{path}2026">{date}</a>
                </span></h5><p>6:30pm-9:00pm<a href="/dj/example/">Host</a></p>
                <span data-qtmplayer-file="{url}"></span></div>
            """
        response = HtmlResponse(ARCHIVE_ENDPOINT, encoding="utf-8", body="".join([
            row(self.program, "November 27, 2026", audio),
            row(self.program, "November 27, 2026", audio),
            row(self.program, "November 12, 2026", audio),
            row("/shows/other/", "November 26, 2026", audio),
        ]))
        self.assertEqual(
            list(archive_recordings(response, self.program, datetime(2026, 11, 28, 10, tzinfo=DENVER))),
            [(datetime(2026, 11, 27, 20, 30), audio)],
        )
