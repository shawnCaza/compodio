from datetime import datetime
import unittest
from unittest.mock import patch

from scrapy.http import HtmlResponse

from radio_scrape.radio_scrape.spiders.wmbr import (
    ARCHIVE_URL,
    BOSTON,
    WmbrEpisodesSpider,
    WmbrShowsSpider,
    archive_recordings,
    schedule_duration,
)


def archive_row(title, slot, filename):
    return f"""
        <tr><td>{title}</td><td></td><td>
            <a href="#" onclick="listen2('{filename}','Title','Airtime');">Listen</a>
            <a href="https://wmbr.org/m3u/Title_{slot}.m3u">m3u</a>
        </td></tr>
    """


class WmbrTests(unittest.TestCase):
    now = datetime(2026, 11, 27, 16, tzinfo=BOSTON)
    filename = "Late_Risers%27_Club____11_27_26_9%3A58_AM.mp3"
    title = "Late Risers’ Club"

    def response(self, *rows):
        return HtmlResponse(ARCHIVE_URL, body="<table>" + "".join(rows) + "</table>", encoding="utf-8")

    def test_uses_scheduled_airtime_and_preserves_encoded_audio_url(self):
        archive = self.response(
            archive_row(self.title, "20261127_1000", self.filename),
            archive_row(self.title + " (rebroadcast)", "20261126_1000", self.filename),
            archive_row("Expired show", "20261113_1600", "Expired.mp3"),
            archive_row("Future show", "20261127_1700", "Future.mp3"),
            archive_row("Invalid link", "20261127_1100", "subdir%2FRecording.mp3"),
        )
        self.assertEqual(list(archive_recordings(archive, self.now)), [
            (self.title, datetime(2026, 11, 27, 10), f"https://wmbr.org/archive/{self.filename}"),
        ])

    def test_episode_items_skip_duplicates_and_do_not_request_media(self):
        row = archive_row(self.title, "20261127_1000", self.filename)
        archive = self.response(row, row)
        with patch("radio_scrape.radio_scrape.spiders.wmbr.MySQL") as database:
            db = database.return_value
            db.get_shows_by_source.return_value = [{"id": 12, "showName": "Late Risers' Club"}]
            db.get_show_names_from_other_sources.return_value = []
            db.get_episode_dates_by_source.return_value = []
            spider = WmbrEpisodesSpider()
            spider_time = patch("radio_scrape.radio_scrape.spiders.wmbr.datetime", wraps=datetime)
            with spider_time as clock:
                clock.now.return_value = self.now
                episode, = spider.parse(archive)
                self.assertEqual(episode["show_id"], 12)
                self.assertEqual(episode["file_size"], 0)
                db.get_show_names_from_other_sources.return_value = [{"showName": self.title}]
                self.assertEqual(list(spider.parse(archive)), [])
                db.get_show_names_from_other_sources.return_value = []
                db.get_episode_dates_by_source.return_value = [
                    {"show_id": 12, "ep_date": datetime(2026, 11, 27, 10)}
                ]
                self.assertEqual(list(spider.parse(archive)), [])

    def test_show_metadata_omits_station_and_contact_images(self):
        spider = WmbrShowsSpider()
        spider.shows = {}
        response = HtmlResponse("https://wmbr.org/cgi-bin/show?id=9548", body="""
            <meta property="og:image" content="https://wmbr.org/images/moonman.m.gif">
            <table><tr><td class="mainbody"><div>
                <h1>Coffeetime</h1><h3>Fridays 2-4pm</h3>
                <p><b>Hosted by: Angelynn Grant</b></p>
                Hard bop and bebop.
                <p>Jazz from Boston<br>and beyond.</p>
                <p><b>Website:</b><a href="https://coffeetime.blogspot.com/">Blog</a></p>
                <p><b>Email:</b><img src="/addr/coffee.gif"></p>
                <p><b>Twitter:</b> @example</p>
                <div><b>Listen to past shows:</b><table><tr><td>Playlist</td></tr></table></div>
            </div></td></tr></table>
            """, encoding="utf-8")
        item, = spider.parse_show(response, "Coffeetime")
        self.assertIsNone(item["img"])
        self.assertEqual(item["desc"], "Hard bop and bebop.\n\nJazz from Boston\nand beyond.")
        self.assertEqual(item["host"], "Angelynn Grant")
        self.assertEqual(item["duration"], 7200)
        self.assertEqual(schedule_duration("Tuesdays 11-1pm"), 7200)
        self.assertTrue(spider.show_item("Breakfast of Champions", ARCHIVE_URL)["img"].endswith(
            "/BoCShirt2018_sm.png"
        ))
