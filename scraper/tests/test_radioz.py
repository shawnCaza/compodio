from datetime import datetime, timezone
from html import escape
import json
import unittest

from scrapy.http import Response

from radio_scrape.radio_scrape.archive_audio import audio_range_size, mp3_range_size
from radio_scrape.radio_scrape.spiders.radioz import programme_info, programme_links, recordings


class RadiozTests(unittest.TestCase):
    def test_only_real_programmes_from_the_programme_menu(self):
        menus = {"primary": [{"label": "Programm", "items": [
            {"label": "Musik", "items": [{"label": "Zosh", "url": "https://www.radio-z.net/redaktionen/zosh/"}]},
            {"label": "Was läuft", "items": [{"label": "Mediathek", "url": "https://www.radio-z.net/mediathek/podcast"}]},
        ]}]}
        self.assertEqual(set(programme_links(menus)), {"zosh"})

    def test_direct_aac_only_and_retention_local_time_and_future_guard(self):
        url = "https://radio-z.s3-cdn.welocal.cloud/media/abc/def/audios/123.m4a"
        def podcast(src=url, date=None):
            setup = {"sources": [{"src": "https://example.org/hls.m3u8", "type": "application/vnd.apple.mpegurl"},
                                 {"src": src, "type": "audio/mp4"}]}
            return {"episodes": [{"type": "audio", "duration_seconds": 3600,
                                  "date": date or dict(y=2026, m=12, d=10, h=0, i=0, s=3),
                                  "player": {"html": f'<video data-vjs_setup="{escape(json.dumps(setup), quote=True)}"></video>'}}]}
        now = datetime(2026, 12, 10, 17, tzinfo=timezone.utc)
        self.assertEqual(list(recordings(podcast(), now)), [(datetime(2026, 12, 9, 18, 0, 3), url)])
        api_podcast = podcast()
        api_podcast["episodes"][0]["player"] = None
        api_podcast["episodes"][0]["sources"] = [{"src": url, "type": "audio/mp4"}]
        self.assertEqual(list(recordings(api_podcast, now)), [(datetime(2026, 12, 9, 18, 0, 3), url)])
        self.assertEqual(list(recordings(podcast(url + "?token=expiring"), now)), [])
        self.assertEqual(list(recordings(podcast(url.replace("radio-z.s3-cdn.welocal.cloud", "other.example")), now)), [])
        self.assertEqual(list(recordings(podcast(date=dict(y=2026,m=12,d=1,h=0,i=0,s=0)), now)), [])
        self.assertEqual(list(recordings(podcast(date=dict(y=2026,m=12,d=11,h=0,i=0,s=0)), now)), [])

    def test_description_is_from_profile_and_art_is_from_the_programme(self):
        page = {"blocks": [{"elements": [
            {"subtype": "html", "data": {"text": "<p>Recurring programme description</p>"}},
            {"subtype": "postGrid", "data": {"text": "Episode or news article"}},
        ]}]}
        description, image = programme_info(page, {"image": {"media_id": "abc123"}})
        self.assertEqual(description, "<p>Recurring programme description</p>")
        self.assertTrue(image.endswith("/abc123.webp"))
        self.assertIsNone(programme_info({"blocks": []}, {}))

    def test_aac_validation_does_not_relax_mp3_validation(self):
        response = Response("https://example.org/file.m4a", status=206, body=b"xx", headers={
            "Content-Type": "audio/mp4", "Content-Range": "bytes 0-1/349345640"})
        self.assertEqual(audio_range_size(response, b"audio/mp4"), 349345640)
        self.assertIsNone(mp3_range_size(response))
        self.assertIsNone(audio_range_size(response.replace(status=200), b"audio/mp4"))
