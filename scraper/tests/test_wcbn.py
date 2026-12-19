from datetime import datetime
import unittest

from scrapy.http import HtmlResponse, Response

from radio_scrape.radio_scrape.spiders.wcbn import (
    ARCHIVE_URL,
    LOCAL_TIME,
    WcbnEpisodesSpider,
    WcbnShowsSpider,
    archive_recordings,
)


class WcbnTests(unittest.TestCase):
    def test_archive_keeps_hourly_parts_and_ignores_expired_or_mixed_recordings(self):
        def source(label, start):
            return f'<source src="wcbn-{label}-{start}.mp3">'

        rows = [
            source("Jazz_with_Fava_Beans_with_DJ_Lambchop", "2026-11-27-1500"),
            source("Jazz_with_Fava_Beans_with_DJ_Lambchop", "2026-11-27-1400"),
            source("Jazz_with_Fava_Beans_with_DJ_Lambchop", "2026-11-27-1400"),
            source("Jazz_with_Fava_Beans_with_DJ_Lambchop", "2026-11-14-1200"),
            source("Jazz_with_Fava_Beans_with_DJ_Lambchop", "2026-11-29-0200"),
            source("Overnight_Service_with_exec", "2026-11-28-0400"),
            source("Daily_Sports_Report_with_WCBN_Sports_and_Jazz_with_DJ", "2026-11-27-1800"),
            source("Daily_Sports_Report_with_WCBN_Sports_and_Audio_Fireplace", "2026-11-26-1800"),
        ]
        response = HtmlResponse(ARCHIVE_URL, body='<audio id="mejs">' + "".join(rows) + "</audio>", encoding="utf-8")
        recordings = list(archive_recordings(response, datetime(2026, 11, 28, 12, tzinfo=LOCAL_TIME)))
        self.assertEqual([row[3] for row in recordings], [datetime(2026, 11, 27, 15), datetime(2026, 11, 27, 14)])
        self.assertEqual(recordings[0][:3], ("jazz-with-fava-beans", "Jazz with Fava Beans", "DJ Lambchop"))

    def test_schedule_preserves_names_and_excludes_automation(self):
        shows = {"just-folkin-around": ("Just Folkin Around", {"rotating hosts"}), "automation": ("Automation", set())}
        events = [
            {"title": "Just Folkin' Around", "url": "/WCBN/show/248608/Just-Folkin-Around", "text": "rotating hosts"},
            {"title": "Automation", "data": {"category": "Robot"}},
        ]
        spider = WcbnShowsSpider()
        request, = spider.show_items(shows, {}, events)
        item, = spider.parse_show(HtmlResponse(request.url, encoding="utf-8", body="""
            <div class="head show">
              <h3>Just Folkin' Around</h3>
              <div class="category">Specialty</div>
              <div class="with">With <a href="/WCBN/dj/3/A">A</a> and <a href="/WCBN/dj/4/B">B</a></div>
              <div class="description"><p>Folk music and interviews.</p>
                <div class="genre">Folk</div><div class="with"><a href="/WCBN/dj/6/Guest">Guest</a></div>
              </div>
            </div>
            <div class="head playlist"><div class="description">Episode notes</div>
              <a href="/WCBN/dj/5/Guest">Guest</a>
            </div>
        """), **request.cb_kwargs)
        self.assertEqual(item["showName"], "Just Folkin' Around")
        self.assertEqual(item["internal_link"], "https://spinitron.com/WCBN/show/248608/Just-Folkin-Around")
        self.assertIsNone(item["img"])
        self.assertEqual(item["desc"], "Folk music and interviews.")
        self.assertEqual(item["host"], "A, B")

    def test_missing_show_description_falls_back_without_using_episode_notes(self):
        spider = WcbnShowsSpider()
        shows = {"example": ("Example", {"DJ"})}
        events = [{"title": "Example", "url": "/WCBN/show/123/Example", "text": "DJ"}]
        request, = spider.show_items(shows, {}, events)
        item, = spider.parse_show(HtmlResponse(request.url, body="""
            <div class="head show"><h3>Example</h3><div class="category">Jazz</div></div>
            <div class="head playlist"><div class="description">Today's guest</div></div>
        """, encoding="utf-8"), **request.cb_kwargs)
        self.assertEqual(item["desc"], "")
        self.assertEqual(item["host"], "DJ")
        existing, = spider.show_items(shows, {"example": {"desc": "Existing prose", "host": "A, B"}}, events)
        self.assertEqual(existing["desc"], "Existing prose")
        self.assertEqual(existing["host"], "A, B")
        missing_host, = spider.show_items(shows, {"example": {"desc": "Existing prose"}}, events)
        self.assertEqual(missing_host.url, request.url)

    def test_only_verified_range_response_sets_enclosure_length(self):
        url = "https://floyd.wcbn.org/listen/test.mp3"
        args = (123, datetime(2026, 11, 27, 15))
        response = Response(url, status=206, headers={
            "Content-Type": "audio/mpeg", "Content-Range": "bytes 0-1/136802304",
        }, body=b"ID")
        spider = WcbnEpisodesSpider()
        item, = spider.parse_audio(response, *args)
        self.assertEqual(item["file_size"], 136802304)
        self.assertEqual(item["mp3"], url)
        self.assertFalse(list(spider.parse_audio(response.replace(status=200), *args)))
        self.assertFalse(list(spider.parse_audio(response.replace(body=b"I"), *args)))
