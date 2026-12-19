from datetime import datetime
import json
import unittest

from scrapy.http import HtmlResponse

from radio_scrape.radio_scrape.spiders.rinse import PARIS, broadcast_date, show_archive, show_artwork, show_description, show_hosts
from radio_scrape.radio_scrape.spiders.rinse_france import RinseFranceShowsSpider
from radio_scrape.radio_scrape.spiders.swu import SwuEpisodesSpider, SwuShowsSpider


class RinseTests(unittest.TestCase):
    def test_later_matching_flight_record_can_supply_missing_description_and_hosts(self):
        records = [
            {"__typename": "show_Entry", "slug": "example", "title": "Example", "extract": ""},
            {"__typename": "show_Entry", "slug": "unrelated", "title": "Other", "extract": "Wrong"},
            {"__typename": "show_Entry", "slug": "example", "title": "Example", "extract": "<p>Music and interviews.</p>",
             "hosts": [{"title": "DJ A"}, {"name": "DJ B"}]},
        ]
        chunk = json.dumps([1, "a:" + json.dumps(records)])
        page = HtmlResponse("https://www.rinse.fm/shows/example", encoding="utf-8",
                            body=f"<script>self.__next_f.push({chunk})</script>")
        show, _ = show_archive(page, "example")
        self.assertEqual(show_description(page, show), "Music and interviews.")
        self.assertEqual(show_hosts(show), "DJ A, DJ B")

    def test_about_fallback_is_scoped_to_prose_and_not_genres_or_episodes(self):
        page = HtmlResponse("https://www.rinse.fm/shows/example", encoding="utf-8", body="""
            <h1>Example</h1><a href="/genres/jazz">Jazz</a>
            <section><h3>About</h3><div><p>A radio show exploring new records.</p>
            <p>Interviews with musicians.</p>
            <p>Genre: Jazz</p><p>Theme: Culture</p><p><a href="/genres/jazz">Jazz</a></p>
            <div class="genres"><p>Jazz</p></div><p>Hosted by DJ A</p>
            <aside><p>Promotional material.</p></aside></div>
            <h3>Episodes</h3><p>Guest this week.</p></section>
            <footer><p>Station boilerplate.</p></footer>
        """)
        show = {"title": "Example", "genres": [{"title": "Jazz"}]}
        self.assertEqual(show_description(page, show), "A radio show exploring new records.\n\nInterviews with musicians.")
        self.assertIsNone(show_hosts(show))
        self.assertEqual(show_description(page, {"extract": "Station-provided blurb."}), "Station-provided blurb.")

    def test_swu_uses_its_own_catalogue_and_archive_path(self):
        slug = "ben-daley-27-11-2026-1200"
        recording = {
            "__typename": "episode_Entry", "slug": slug,
            "fileUrl": "https://replay.rinse.fm/swu/BenDaley271126.mp3",
        }
        chunk = json.dumps([1, "a:" + json.dumps([recording])])
        response = HtmlResponse("https://www.rinse.fm/shows/ben-daley", encoding="utf-8", body=f"""
            <a href="/episodes/{slug}">Listen</a>
            <script>self.__next_f.push({chunk})</script>
        """)
        spider = SwuEpisodesSpider()
        self.assertEqual(show_archive(response, "ben-daley", spider.channel, spider.station_timezone)[1], [
            (datetime(2026, 11, 27, 7), recording),
        ])
        self.assertEqual(show_archive(response, "ben-daley")[1], [])
        self.assertIn("channel=swu", SwuShowsSpider().directory_request(0).url)
        self.assertEqual(spider.source, "swu")

    def test_station_fallback_image_is_not_used_as_show_artwork(self):
        def page(image):
            return HtmlResponse("https://www.rinse.fm/shows/example", encoding="utf-8", body=f"""
                <meta property="og:image" content="{image}">
            """)

        self.assertIsNone(show_artwork(page("https://www.rinse.fm/og-image.png?w=1200")))
        cover = "https://image.rinse.fm/_/dedicated-cover.jpg?w=1200"
        self.assertEqual(show_artwork(page(cover)), cover)

    def test_france_archive_preserves_accented_slugs_and_uses_paris_time(self):
        slug = "baïle-avec-maïa-20-11-2026-1800"
        audio = "https://replay.rinse.fm/france/Baïle.mp3"
        episode = {"__typename": "episode_Entry", "slug": slug, "fileUrl": audio}
        show = {"__typename": "show_Entry", "slug": "baïle", "title": "BAÏLE avec MAÏA"}
        flight = json.dumps([1, "a:" + json.dumps([show, episode])], ensure_ascii=False)
        page = HtmlResponse("https://www.rinse.fm/shows/ba%C3%AFle", encoding="utf-8", body=f"""
            <a href="/episodes/ba%C3%AFle-avec-ma%C3%AFa-20-11-2026-1800">Listen</a>
            <script>self.__next_f.push({flight})</script>
        """)
        self.assertEqual(show_archive(page, "baïle", "france", PARIS), (show, [
            (datetime(2026, 11, 20, 12), episode),
        ]))
        self.assertEqual(show_archive(page, "baïle"), (show, []))
        self.assertEqual(broadcast_date(episode), datetime(2026, 11, 20, 13))
        self.assertIn("channel=france", RinseFranceShowsSpider().directory_request(0).url)
