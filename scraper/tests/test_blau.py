from datetime import datetime, timezone
import unittest

from scrapy.http import HtmlResponse, Response

from radio_scrape.radio_scrape.spiders.blau import BlauEpisodesSpider, archive_groups, programme_info


def document(body):
    return HtmlResponse("https://www.radioblau.de/nachhoeren/", body=body.encode(), encoding="utf-8")


def entry(title="Local Show", editorial="local-show", slug="freier-sendeplatz-123", content=""):
    return f'''<article class="mediathek-entry" id="{slug}">
    <span class="mediathek-entry-title">Guest episode title</span>
    <time datetime="2026-12-09T19:00:00+00:00"></time>
    <div class="mediathek-entry-more"><a href="https://www.radioblau.de/redaktion/{editorial}/">{title}</a></div>
    <a class="mediathek-entry-player-download-link" href="https://www.radioblau.de/media/2026-12-09/Local%20Show.mp3">Download</a>
    <div class="mediathek-entry-content">{content}</div></article>'''


class BlauTests(unittest.TestCase):
    def test_shared_slots_use_the_editorial_programme_identity(self):
        now = datetime(2026, 12, 10, 16, tzinfo=timezone.utc)
        groups = archive_groups(document(entry()), now)
        key, title, link = next(iter(groups))
        self.assertEqual((key, title), ("local-show", "Local Show"))
        self.assertEqual(groups[(key, title, link)][0][0], datetime(2026, 12, 9, 14))
        self.assertEqual(archive_groups(document(entry(title="Admin", editorial="blauadmin")), now), {})
        self.assertEqual(archive_groups(document(entry(content="Wiederholung vom Sonntag")), now), {})
        self.assertEqual(archive_groups(document(entry()), datetime(2027, 1, 1, tzinfo=timezone.utc)), {})

    def test_syndicated_programmes_and_generic_art_are_excluded(self):
        body = '<main><h1 class="entry-title">Local Show</h1><div class="entry-content">Local music</div><div class="header-thumbnail"><img src="https://www.radioblau.de/content/logo.png"></div></main>'
        self.assertIsNone(programme_info(document(body))[2])
        self.assertIsNone(programme_info(document(body.replace("Local music", "Eine Sendungsübernahme von Radio Elsewhere"))))

    def test_recent_files_need_an_unchanging_last_modified_header(self):
        spider = BlauEpisodesSpider()
        spider.now = datetime(2026, 12, 10, 16, tzinfo=timezone.utc)
        response = Response("https://www.radioblau.de/media/file.mp3", status=206, body=b"xx", headers={
            "Content-Type": "audio/mpeg", "Content-Range": "bytes 0-1/12345", "Last-Modified": "Thu, 10 Dec 2026 15:59:00 GMT"})
        self.assertEqual(list(spider.parse_audio(response, 1, datetime(2026, 12, 10), True)), [])
        response.headers["Last-Modified"] = "Thu, 10 Dec 2026 14:00:00 GMT"
        self.assertEqual(len(list(spider.parse_audio(response, 1, datetime(2026, 12, 10), True))), 1)
