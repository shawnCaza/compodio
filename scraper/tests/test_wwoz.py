from datetime import datetime
import unittest

from scrapy import Request
from scrapy.http import HtmlResponse, Response

from radio_scrape.radio_scrape.spiders.wwoz import (
    ARCHIVE_URL,
    AUDIO_HOST,
    SCHEDULE_URL,
    TORONTO,
    WwozEpisodesSpider,
    WwozShowsSpider,
    program_description,
    recording_start,
)


SWAMP_PATH = "/programs/r-b-with-dj-swamp-boogie"
CROSSROAD_PATH = "/programs/sittin-crossroad-with-big-d"
GOSPEL_PATH = "/programs/gospel-show-with-lauren-mastro"


def archive_row(title, timestamp, share_time):
    return f"""
        <li class="list-group-item">
            <div class="show" data-stream="https://{AUDIO_HOST}/wwoz/{timestamp}-1-show.mp3">
                <div class="show-title">{title}</div>
            </div>
            <a class="copy-show-url-link" href="?date=2026-11-{timestamp[6:8]}&amp;time={share_time}"></a>
        </li>
    """


class MemoryDatabase:
    def __init__(self):
        self.excluded = []
        self.recorded = []
        self.shows = [{"id": 12, "internal_link": f"https://www.wwoz.org{SWAMP_PATH}",
                       "showName": "R & B with DJ Swamp Boogie"}]

    def get_shows_by_source(self, source):
        return self.shows

    def get_show_names_from_other_sources(self, source):
        return self.excluded

    def get_episode_dates_by_source(self, source):
        return self.recorded


class WwozTests(unittest.TestCase):
    def setUp(self):
        self.db = MemoryDatabase()
        self.schedule = HtmlResponse(SCHEDULE_URL, body=f"""
            <table class="table-condensed"><tbody>
                <tr><td>8:30am</td><td></td><td></td><td></td><td></td><td></td><td></td>
                    <td><a href="{GOSPEL_PATH}">The Gospel Show with Lauren Mastro</a></td></tr>
                <tr><td>2:00pm</td><td></td><td></td>
                    <td><a href="{CROSSROAD_PATH}">Sittin' at the Crossroad with Big D</a></td></tr>
                <tr><td>7:00pm</td><td><a href="{SWAMP_PATH}">R &amp; B with DJ Swamp Boogie</a></td></tr>
            </tbody></table>
            """, encoding="utf-8")
        tribute = "DJ Swamp Boogie's Centennial Tribute to RL Burnside"
        self.archive = HtmlResponse(ARCHIVE_URL, body='<ul id="archive-list">' + "".join([
            archive_row(tribute, "20261123190006", "7PM"),
            archive_row(tribute, "20261116190006", "7PM"),
            archive_row("BROTHER CYRIL: Cyril Neville In His Own Words", "20261125140006", "2PM"),
            archive_row("The Gospel Show with Lauren Mastro", "20261122083006", "8AM"),
        ]) + "</ul>", encoding="utf-8")

    def make_spider(self, spider_type):
        spider = spider_type()
        spider.db = self.db
        list(spider.parse(self.schedule))
        return spider

    def test_matches_verified_tribute_and_preserves_half_hour(self):
        spider = self.make_spider(WwozShowsSpider)
        recordings = list(spider.archive_recordings(self.archive))
        self.assertEqual([(r.program_url.removeprefix("https://www.wwoz.org"), r.ep_date) for r in recordings], [
            (SWAMP_PATH, datetime(2026, 11, 23, 20)),
            (GOSPEL_PATH, datetime(2026, 11, 22, 9, 30)),
        ])
        self.assertEqual(len(list(spider.parse_archive(self.archive))), 2)

    def test_uses_toronto_time_across_daylight_saving(self):
        for timestamp, date, expected in [
            ("20260308003005", "2026-03-08", "2026-03-08T01:30:00-05:00"),
            ("20260308013005", "2026-03-08", "2026-03-08T03:30:00-04:00"),
        ]:
            url = f"https://{AUDIO_HOST}/wwoz/{timestamp}-1-show.mp3"
            broadcast = recording_start(url, f"?date={date}")
            self.assertEqual(broadcast.astimezone(TORONTO).isoformat(), expected)
        with self.assertRaisesRegex(ValueError, "Ambiguous"):
            recording_start(f"https://{AUDIO_HOST}/wwoz/20261101010005-1-show.mp3", "?date=2026-11-01")

    def test_removes_archive_footer_from_program_description(self):
        footer = "Two-Week Archive: hear recent episodes of this show on demand Support WWOZ | Listen Live"
        self.assertEqual(program_description(footer), "")
        self.assertEqual(program_description(f"Contemporary jazz. {footer}"), "Contemporary jazz.")
        self.assertEqual(program_description(
            "Two-Week Archive: hear recent episodes of this show on demand Recent playlists from this show"
        ), "")
        self.assertEqual(program_description("An hour of New Orleans jazz."), "An hour of New Orleans jazz.")

    def test_skips_ingested_and_cross_station_matches(self):
        spider = self.make_spider(WwozEpisodesSpider)
        self.assertEqual(len(list(spider.parse_archive(self.archive))), 1)
        self.db.recorded = [{"show_id": 12, "ep_date": datetime(2026, 11, 23, 20)}]
        self.assertEqual(list(spider.parse_archive(self.archive)), [])
        self.db.recorded = []
        self.db.excluded = [{"showName": "R & B with DJ Swamp Boogie (Syndicated)"}]
        spider = self.make_spider(WwozEpisodesSpider)
        self.assertEqual(list(spider.parse_archive(self.archive)), [])

    def test_weekday_editions_share_one_feed_with_host_per_episode(self):
        programs = [
            ("jazz-jax-brewery-with-al-colon", "Jazz from Jax Brewery with Al Colón", "20261125160006"),
            ("jazz-jax-brewery-with-keith-hill", "Jazz from Jax Brewery with Keith Hill", "20261126160006"),
            ("traditional-jazz-with-big-pete", "Traditional Jazz with Big Pete", "20261121080006"),
        ]
        self.schedule = HtmlResponse(SCHEDULE_URL, body="".join(
            f'<a href="/programs/{slug}">{title}</a>' for slug, title, _ in programs
        ), encoding="utf-8")
        archive = HtmlResponse(ARCHIVE_URL, body='<ul id="archive-list">' + "".join(
            archive_row(title, timestamp, "4PM") for _, title, timestamp in programs
        ) + "</ul>", encoding="utf-8")
        series, weekend = self.make_spider(WwozShowsSpider).parse_archive(archive)
        self.assertEqual(series["showName"], "Jazz from Jax Brewery")
        self.assertTrue(weekend.url.endswith("/traditional-jazz-with-big-pete"))

        self.db.shows = [{"id": 50, "internal_link": SCHEDULE_URL, "showName": series["showName"]}]
        spider = self.make_spider(WwozEpisodesSpider)
        episodes = []
        for request in spider.parse_archive(archive):
            response = Response(request.url, status=206, body=b"ID", headers={
                "Content-Type": "audio/mpeg", "Content-Range": "bytes 0-1/123456",
            })
            episodes.extend(spider.parse_audio(response, **request.cb_kwargs))
        self.assertEqual(
            [(ep["show_id"], ep["broadcast_host"]) for ep in episodes],
            [(50, "Al Colón"), (50, "Keith Hill")],
        )

    def test_keeps_original_url_after_verified_redirect(self):
        spider = self.make_spider(WwozEpisodesSpider)
        request, = spider.parse_archive(self.archive)
        source_url = request.url
        session_url = source_url.replace(AUDIO_HOST, f"{AUDIO_HOST}:443") + "?listeningSessionID=temporary"
        redirect = Response(source_url, status=302, request=request,
                            headers={"Location": session_url})
        redirected, = spider.parse_audio(redirect, **request.cb_kwargs)
        self.assertIsInstance(redirected, Request)
        self.assertEqual(redirected.url, f"{source_url}?listeningSessionID=temporary")
        self.assertEqual(redirected.headers["Range"], b"bytes=0-1")
        response = Response(redirected.url, status=206, body=b"ID",
                            headers={"Content-Type": "audio/mpeg", "Content-Range": "bytes 0-1/123456"})
        episode, = spider.parse_audio(response, **redirected.cb_kwargs)
        self.assertEqual(episode["mp3"], source_url)
        self.assertEqual(episode["file_size"], 123456)
        bad_response = response.replace(status=200)
        with self.assertLogs("wwoz_episodes", level="WARNING"):
            self.assertEqual(list(spider.parse_audio(bad_response, **request.cb_kwargs)), [])
        self.assertEqual(len(list(spider.parse_archive(self.archive))), 1)


if __name__ == "__main__":
    unittest.main()
