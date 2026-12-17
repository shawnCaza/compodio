from datetime import datetime, timedelta
from types import SimpleNamespace
from unittest import TestCase
from unittest.mock import Mock

from scrapy import Request
from scrapy.http import HtmlResponse

from radio_scrape.radio_scrape.episode_rotation import (
    CHECK,
    EpisodeRotation,
    episode_requests,
    invalid_archive,
    prioritise_episode_shows,
)


class EpisodeRotationTests(TestCase):
    def test_each_station_uses_its_own_rounded_up_quarter(self):
        self.assertEqual(prioritise_episode_shows(range(1, 32), {}), list(range(1, 9)))
        self.assertEqual(prioritise_episode_shows(range(100, 169), {}), list(range(100, 118)))
        self.assertEqual(prioritise_episode_shows([1], {}), [1])
        self.assertEqual(prioritise_episode_shows([], {}), [])

    def test_four_successful_runs_reach_every_show(self):
        show_ids = list(range(1, 32))
        checks = {}
        for run in range(4):
            batch = prioritise_episode_shows(show_ids, checks)
            for show_id in batch:
                checks[show_id] = {"last_success_at": datetime(2026, 12, 16, run)}
        self.assertEqual(set(checks), set(show_ids))

    def test_waiting_failure_is_skipped_and_then_rotated_behind_older_checks(self):
        now = datetime(2026, 12, 16, 10)
        checks = {
            1: {"last_success_at": now - timedelta(days=1)},
            2: {"last_success_at": now - timedelta(days=2)},
            3: {"last_attempt_at": now, "retry_after": now + timedelta(hours=1), "waiting_to_retry": True},
        }
        self.assertEqual(prioritise_episode_shows(range(1, 9), checks), [4, 5])
        for show_id in range(4, 9):
            checks[show_id] = {"last_success_at": now - timedelta(hours=1)}
        checks[3]["waiting_to_retry"] = False
        self.assertEqual(prioritise_episode_shows(range(1, 9), checks), [2, 1])

    def test_only_completed_checks_advance_success_date(self):
        rotation = EpisodeRotation(SimpleNamespace(stats=Mock()))
        rotation.db = Mock()
        conn, cursor = Mock(), Mock()
        rotation.db.connect.return_value = conn, cursor

        def response(show_id):
            request = rotation.track(Request(f"https://example.com/{show_id}"), show_id)
            return HtmlResponse(request.url, request=request)

        # A valid empty archive is successful.
        list(rotation.process_spider_output(response(1), [], None))
        # A paginated archive is incomplete when its next page never arrives.
        first = response(2)
        [next_page] = rotation.process_spider_output(
            first, [first.follow("/next", meta=first.meta.copy())], None,
        )
        self.assertEqual(next_page.meta[CHECK][0], 2)
        self.assertNotEqual(next_page.meta[CHECK], first.meta[CHECK])
        invalid = response(3)
        invalid_archive(invalid)
        list(rotation.process_spider_output(invalid, [], None))
        unsaved = response(4)
        list(rotation.process_spider_output(unsaved, [{"show_id": 4}], None))
        rotation.item_error(unsaved)

        rotation.spider_closed("finished")
        self.assertEqual(cursor.executemany.call_args.args[1], [
            (1, True, True), (2, False, False), (3, False, False), (4, False, False),
        ])
        conn.commit.assert_called_once()

    def test_standalone_episode_spiders_keep_all_requests(self):
        requests = [(show_id, Request(f"https://example.com/{show_id}")) for show_id in range(5)]
        self.assertEqual(list(episode_requests(SimpleNamespace(), "ciut", requests)),
                         [request for _, request in requests])
