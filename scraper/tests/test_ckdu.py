from datetime import date, datetime
import unittest

from radio_scrape.radio_scrape.spiders.ckdu import AUDIO_HOST, CkduShowsSpider, recordings


class CkduTests(unittest.TestCase):
    def test_only_dated_direct_mp3s_are_used_and_urls_stay_encoded(self):
        url = f"https://{AUDIO_HOST}/uploads/a/Show+One%2C+2026.mp3"
        detail = {"audioEpisodes": [
            {"airDate": "2026-11-26", "audioUrl": url},
            {"airDate": "2026-11-25", "audioUrl": url},
            {"airDate": "2026-11-24", "audioUrl": url.replace(".mp3", ".m4a")},
            {"airDate": "2026-11-23", "audioUrl": url + "?temporary=true"},
            {"airDate": "2026-11-29", "audioUrl": url.replace("/a/", "/b/")},
        ]}
        self.assertEqual(list(recordings(detail, date(2026, 11, 28))), [(datetime(2026, 11, 26), url)])

    def test_new_shows_require_two_recent_air_dates(self):
        spider = CkduShowsSpider()
        spider.today = date(2026, 11, 28)
        spider.cutoff = date(2026, 8, 30)
        spider.shows = {}
        detail = {
            "id": "42", "name": "Big City Beats",
            "imageUrl": "https://s3.amazonaws.com/example/Mic_headphones_square.jpg",
            "audioEpisodes": [
                {"airDate": "2026-11-26", "audioUrl": f"https://{AUDIO_HOST}/uploads/1.mp3"},
                {"airDate": "2026-08-29", "audioUrl": f"https://{AUDIO_HOST}/uploads/2.mp3"},
            ],
        }
        self.assertFalse(list(spider.parse_show(detail, "big-city-beats")))
        detail["audioEpisodes"][1]["airDate"] = "2026-11-19"
        item, = spider.parse_show(detail, "big-city-beats")
        self.assertEqual(item["internal_link"], "https://www.ckdu.ca/shows/42")
        self.assertIsNone(item["img"])
