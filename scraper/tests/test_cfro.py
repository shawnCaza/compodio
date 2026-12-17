from datetime import datetime
import unittest

from scrapy.http import HtmlResponse, Response, TextResponse

from radio_scrape.radio_scrape.spiders.cfro import (
    CfroEpisodesSpider,
    CfroShowsSpider,
    DIRECTORY,
    archive_recordings,
    show_description,
)


SHOW_URL = "https://coopradio.org/shows/example/"
AUDIO_URL = "https://coopradio.net/example/example%20recording.mp3"


def recording(date, url=AUDIO_URL, title="Example broadcast"):
    return f"""
        <article class="cfro-episode">
            <h3 class="cfro-episode__title">{title}</h3>
            <time datetime="{date}"></time>
            <audio><source src="{url}" type="audio/mpeg"></audio>
        </article>
    """


def show_page(episodes, genre="Music", description="<p>Local programming</p>"):
    return HtmlResponse(SHOW_URL, encoding="utf-8", body=f"""
        <h1 class="cfro-show-header__title">Example</h1>
        <div class="cfro-show-header__genres"><span class="cfro-genre-tag">{genre}</span></div>
        <div class="cfro-show-header__meta-item">Hosted by CFRO Host</div>
        <div class="cfro-show-about__card">{description}</div>
        <div class="cfro-show-connect__item"><div>Website</div><a href="https://example.com">Show site</a></div>
        <div class="cfro-show-header__image"><img src="data:image/svg+xml,placeholder"></div>
        {episodes}
    """)


class CfroTests(unittest.TestCase):
    def test_show_description_preserves_paragraphs_and_line_breaks(self):
        spider = CfroShowsSpider()
        spider.excluded = set()
        page = show_page(
            recording("2026-11-26T23:00:00"),
            description=(
                'Intro text <p>First <em>paragraph</em>.</p><p>&nbsp;</p>'
                '<div><p onclick="alert(1)">Second<br>line &amp; &lt;b&gt;.</p></div>'
                '<script>discard me</script><h2>Website</h2>'
            ),
        )
        show, = spider.parse(page)
        self.assertEqual(
            show["desc"],
            "Intro text\n\nFirst paragraph.\n\n"
            "Second\nline & .\n\nWebsite",
        )

    def test_long_description_respects_the_storage_limit(self):
        paragraph = "a" * 3998
        page = show_page("", description=f"<p>{paragraph}<br>&amp; more</p>")
        self.assertEqual(show_description(page), f"{paragraph}\n&")

    def test_follows_more_catalogue_pages(self):
        spider = CfroShowsSpider()
        response = TextResponse(f"{DIRECTORY}1", encoding="utf-8",
                                body=f'[{{"link":"{SHOW_URL}"}}]', headers={"X-WP-TotalPages": "2"})
        show, next_page = spider.parse_directory(response, page=1)
        self.assertEqual(show.url, SHOW_URL)
        self.assertEqual(next_page.url, f"{DIRECTORY}2")

    def test_filters_syndicated_and_cross_station_shows_without_adding_placeholder_art(self):
        spider = CfroShowsSpider()
        spider.excluded = set()
        episode = recording("2026-11-26T23:00:00")
        self.assertEqual(list(spider.parse(show_page(episode, "Syndicated"))), [])
        show, = spider.parse(show_page(episode))
        self.assertIsNone(show["img"])
        self.assertEqual(show["host"], "CFRO Host")
        self.assertEqual(show["ext_link"], "https://example.com")
        spider.excluded.add("example")
        self.assertEqual(list(spider.parse(show_page(episode))), [])
        episodes = CfroEpisodesSpider()
        episodes.excluded = set()
        self.assertEqual(list(episodes.parse(show_page(episode, "Syndicated"), 7, set())), [])

    def test_deduplicates_recordings_and_uses_toronto_time(self):
        first = recording("2026-11-26T23:00:00")
        page = show_page(first + first + recording("2026-11-27T01:00:00", title="Rebroadcast")
                         + recording("2026-11-27T04:00:00", "https://example.com/fake.mp3")
                         + recording("2025-11-02T01:30:00"))
        date = datetime(2026, 11, 27, 1)
        self.assertEqual(list(archive_recordings(page)), [(date, AUDIO_URL, "Example broadcast")])
        spider = CfroEpisodesSpider()
        spider.excluded = set()
        self.assertEqual(list(spider.parse(page, 7, {date})), [])
        request, = spider.parse(page, 7, set())
        self.assertEqual(request.headers["Range"], b"bytes=0-1")
        response = Response(request.url, status=206, body=b"ID",
                            headers={"Content-Type": "audio/mpeg", "Content-Range": "bytes 0-1/123456"})
        episode, = spider.parse_audio(response, **request.cb_kwargs)
        self.assertEqual(episode["mp3"], AUDIO_URL)
        self.assertEqual(episode["source_title"], "Example broadcast")
        self.assertEqual(episode["file_size"], 123456)
        with self.assertLogs("cfro_episodes", level="WARNING"):
            self.assertEqual(list(spider.parse_audio(response.replace(status=200), **request.cb_kwargs)), [])
