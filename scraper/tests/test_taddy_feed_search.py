from datetime import datetime
import unittest
from unittest.mock import Mock, patch

from radio_scrape.radio_scrape import taddy_feed_search as taddy


SPOTIFY = "https://open.spotify.com/show/1234567890ABCDEFGHIJKL"
APPLE = "https://podcasts.apple.com/ca/podcast/example-show/id12345"
SHOW = {
    "id": 1, "showName": "Example Show!", "source": "cfru", "host": "Avery Jones",
    "desc": "A show about music", "missing_apple": True, "missing_spotify": True,
}
CANDIDATE = {
    "name": "Example Show", "authorName": "Avery Jones", "description": "Weekly music",
    "itunesId": 12345.0, "websiteUrl": None,
}


class TaddyDiscoveryTests(unittest.TestCase):
    def test_resolves_apple_and_uses_explicit_spotify_link(self):
        candidate = {**CANDIDATE, "description": f'<a href="{SPOTIFY}?si=123">Example Show on Spotify</a>'}
        session = Mock()
        session.request.return_value.status_code = 200
        session.request.return_value.json.side_effect = [
            {"data": {"search": {"podcastSeries": [candidate]}}},
            {"results": [{"kind": "podcast", "collectionId": 12345, "collectionViewUrl": APPLE}]},
        ]
        headers = {"X-USER-ID": "123", "X-API-KEY": "key"}

        self.assertEqual(taddy.discover_links(session, headers, SHOW), {"apple": APPLE, "spotify": SPOTIFY})
        taddy_request, apple_request = session.request.call_args_list
        self.assertEqual(taddy_request.args, ("POST", "https://api.taddy.org"))
        self.assertEqual(taddy_request.kwargs["headers"], headers)
        self.assertIn("searchId", taddy_request.kwargs["json"]["query"])
        self.assertIn("uuid", taddy_request.kwargs["json"]["query"])
        self.assertFalse(taddy_request.kwargs["allow_redirects"])
        self.assertEqual(apple_request.kwargs["params"]["id"], 12345)
        self.assertNotIn("headers", apple_request.kwargs)

    def test_empty_corroboration_and_ambiguous_shows_are_rejected(self):
        empty = {**CANDIDATE, "authorName": "", "description": ""}
        show = {**SHOW, "source": None, "desc": "<p></p>"}
        session = Mock()
        for candidates in ([empty], [CANDIDATE, {**CANDIDATE, "itunesId": 67890}]):
            with self.subTest(candidates=candidates), patch.object(taddy, "search_taddy", return_value=candidates):
                self.assertEqual(taddy.discover_links(session, {}, show), {})
        session.request.assert_not_called()

    def test_spotify_requires_a_show_link_associated_with_the_candidate(self):
        for description in (
            SPOTIFY,
            f'<a href="{SPOTIFY}">Another Show on Spotify</a>',
            f"Example Show on Spotify: {SPOTIFY.replace('/show/', '/episode/')}",
            "Example Show on Spotify: https://publisher.example/feed.xml",
            "Example Show on Spotify: https://podcasts.google.com/feed/old",
        ):
            with self.subTest(description=description):
                self.assertIsNone(taddy.spotify_link({**CANDIDATE, "description": description}))
        self.assertEqual(taddy.spotify_link({**CANDIDATE, "websiteUrl": SPOTIFY}), SPOTIFY)
        self.assertEqual(taddy.spotify_link({**CANDIDATE, "description": f"Example Show on Spotify: {SPOTIFY}"}), SPOTIFY)

    def test_runner_records_misses_and_stops_on_quota_without_advancing_failed_show(self):
        database = Mock()
        database.connect.return_value = connection, cursor = Mock(), Mock()
        cursor.fetchone.return_value = {"acquired": 1}
        cursor.fetchall.return_value = [SHOW, {**SHOW, "id": 2}, {**SHOW, "id": 3}]
        session = Mock()
        miss = Mock(status_code=200)
        miss.json.return_value = {"data": {"search": {"podcastSeries": []}}}
        session.request.side_effect = [miss, Mock(status_code=429)]

        window = (datetime(2026, 12, 8), datetime(2026, 12, 15))
        with patch.object(taddy, "podcast_lookup_episode_window", return_value=window):
            self.assertEqual(taddy.run(database, session, {}), 1)
        self.assertEqual(session.request.call_count, 2)
        self.assertEqual(cursor.execute.call_args_list[1].args, (taddy.SELECT_SHOWS, (*window, 16)))
        self.assertEqual(cursor.execute.call_args.args[1], (1,))
        self.assertIn("INSERT INTO taddy_show_checks", cursor.execute.call_args.args[0])
        self.assertEqual(connection.commit.call_count, 2)
        database.close.assert_called_once_with(cursor, connection)

    def test_lock_contention_and_missing_credentials_use_no_api_calls(self):
        database = Mock()
        database.connect.return_value = _, cursor = Mock(), Mock()
        cursor.fetchone.return_value = {"acquired": 0}
        session = Mock()
        self.assertEqual(taddy.run(database, session, {}), 0)
        cursor.execute.assert_called_once()
        session.request.assert_not_called()

        with patch.dict(taddy.os.environ, {}, clear=True), patch.object(taddy, "dotenv_values", return_value={}), \
                patch.object(taddy, "run") as run, self.assertLogs(taddy.LOGGER, level="ERROR") as logs:
            self.assertEqual(taddy.main(), 1)
        run.assert_not_called()
        self.assertIn("TADDY_USER_ID, TADDY_API_KEY", logs.output[0])
