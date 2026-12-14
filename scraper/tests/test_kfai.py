from datetime import date, datetime
import unittest

from scrapy.http import HtmlResponse

from radio_scrape.radio_scrape.spiders.kfai import (
    ARCHIVE,
    CHICAGO,
    KfaiShowsSpider,
    PLAYER,
    archive_recordings,
    player_audio_url,
)


class KfaiTests(unittest.TestCase):
    def test_description_omits_placeholder_sentences_and_split_contact_lines(self):
        spider = KfaiShowsSpider()
        spider.excluded = set()
        spider.shows = {}
        response = HtmlResponse("https://kfai.org/program/example/", encoding="utf-8", body="""
            <h1>Example</h1>
            <div class="col-program-desc">
                <p>Music from around the world. Email us at <a>[email protected]</a>. Tune in weekly.</p>
                <p>Contact the host at:</p>
                <p>[EMAIL PROTECTED]</p>
                <p>Featuring live performances.<br>Friday nights.</p>
            </div>
        """)
        show, = spider.parse_show(response, "example")
        self.assertEqual(show["desc"], "Music from around the world. Tune in weekly.\n\n"
                                      "Featuring live performances.\nFriday nights.")

    def test_archive_uses_local_airtime_and_excludes_old_airings_and_rebroadcasts(self):
        def row(title, airtime, player):
            return f"""
                <div class="archive-item">
                  <h3>{title}</h3><span>{airtime}</span>
                  <div class="ep-btns"><a onclick="APSAP_PlayFile('{player}')">Play</a></div>
                </div>
            """

        response = HtmlResponse(ARCHIVE, encoding="utf-8", body="".join([
            row("11/28/2026 Weekend on Demand", "November 28, 2026 at 08:00 AM", 123),
            row("Weekend on Demand", "November 13, 2026 at 08:00 AM", 456),
            row("Weekend on Demand (Rebroadcast)", "November 27, 2026 at 08:00 AM", 789),
        ]))
        now = datetime(2026, 11, 28, 10, tzinfo=CHICAGO)
        self.assertEqual(list(archive_recordings(response, now)), [
            ("weekend-on-demand", datetime(2026, 11, 28, 9), date(2026, 11, 28), "123"),
        ])

    def test_player_requires_a_dated_station_mp3(self):
        def player(url):
            return HtmlResponse(PLAYER, encoding="utf-8", body=f"""
                <script>const inputAudio = {{mp3: '{url}'}};</script>
            """)

        day = date(2026, 11, 28)
        path = "/archive/WeekendOnDemand/WeekendOnDemand_2026-11-28.mp3"
        self.assertEqual(
            player_audio_url(player("http://archive.kfai.org" + path), day),
            "https://archive.kfai.org" + path,
        )
        self.assertIsNone(player_audio_url(player("https://other.example" + path), day))
        self.assertIsNone(player_audio_url(player("http://archive.kfai.org" + path), date(2026, 11, 21)))
