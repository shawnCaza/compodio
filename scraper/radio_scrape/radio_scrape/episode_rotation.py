from collections import defaultdict
from datetime import datetime
from itertools import count

from scrapy import Request, signals

from radio_scrape.radio_scrape.scraper_MySQL import MySQL


CHECK = "episode_show_check"
INVALID_ARCHIVE = "invalid_episode_archive"
MIDDLEWARE = "radio_scrape.radio_scrape.episode_rotation.EpisodeRotation"


def episode_requests(spider, source, candidates):
    """Apply the scheduled rotation to (show ID, archive request) pairs."""
    rotation = getattr(getattr(spider, "crawler", None), "episode_rotation", None)
    if rotation is None:
        yield from (request for _, request in candidates)
    else:
        yield from rotation.select(source, dict(candidates))


def invalid_archive(response):
    if response.request is not None and CHECK in response.meta:
        response.meta[INVALID_ARCHIVE] = True


def episode_fallback(spider, failed_request, replacement):
    rotation = getattr(getattr(spider, "crawler", None), "episode_rotation", None)
    if rotation is not None:
        return rotation.recovered_request(failed_request, replacement)
    return replacement


def prioritise_episode_shows(show_ids, checks):
    limit = (len(show_ids) + 3) // 4

    def priority(show_id):
        check = checks.get(show_id, {})
        # Rotate a failed attempt behind older work when its retry delay expires.
        attempted = check.get("last_attempt_at") if check.get("retry_after") else None
        return attempted or check.get("last_success_at") or datetime.min, show_id

    return sorted(
        (show_id for show_id in show_ids if not checks.get(show_id, {}).get("waiting_to_retry")),
        key=priority,
    )[:limit]


class EpisodeRotation:
    def __init__(self, crawler):
        self.crawler = crawler
        self.db = MySQL()
        self.pending = defaultdict(set)
        self.failed = set()
        self.request_ids = count()

    @classmethod
    def from_crawler(cls, crawler):
        rotation = cls(crawler)
        crawler.episode_rotation = rotation
        crawler.signals.connect(rotation.spider_closed, signal=signals.spider_closed)
        crawler.signals.connect(rotation.item_error, signal=signals.item_error)
        crawler.signals.connect(rotation.item_error, signal=signals.item_dropped)
        crawler.signals.connect(rotation.item_scraped, signal=signals.item_scraped)
        return rotation

    def select(self, source, requests):
        if not requests:
            return
        conn, cursor = self.db.connect()
        try:
            self.db.use_compodio_DB(cursor)
            cursor.execute(
                """SELECT checks.*, checks.retry_after > UTC_TIMESTAMP(6) AS waiting_to_retry
                   FROM episode_show_checks checks JOIN shows ON shows.id = checks.show_id
                   WHERE shows.source = %s""", (source,),
            )
            checks = {row["show_id"]: row for row in cursor.fetchall()}
        finally:
            self.db.close(cursor, conn)

        selected = prioritise_episode_shows(requests, checks)
        self.crawler.stats.set_value(f"{source}/episode_checks/eligible", len(requests))
        self.crawler.stats.set_value(f"{source}/episode_checks/selected", len(selected))
        for show_id in selected:
            yield self.track(requests[show_id], show_id)

    def track(self, request, show_id):
        token = next(self.request_ids)
        self.pending[show_id].add(token)
        request.meta[CHECK] = (show_id, token)
        request.meta.pop(INVALID_ARCHIVE, None)
        return request

    def process_spider_output(self, response, result, spider):
        check = response.meta.get(CHECK)
        if check is None:
            yield from result
            return

        show_id, token = check
        for output in result:
            if isinstance(output, Request):
                child_check = output.meta.get(CHECK)
                if child_check is None or child_check == check:
                    output = self.track(output, show_id)
            yield output

        if token in self.pending[show_id] and (
            not 200 <= response.status < 300 or response.meta.get(INVALID_ARCHIVE)
        ):
            self.failed.add(show_id)
        self.pending[show_id].discard(token)

    def item_error(self, response):
        if response is not None and (check := response.meta.get(CHECK)):
            self.failed.add(check[0])

    def item_scraped(self, item, response):
        if item is None:
            self.item_error(response)

    def recovered_request(self, failed_request, replacement):
        """Continue a checked show when the spider supplies an explicit fallback."""
        if check := failed_request.meta.get(CHECK):
            show_id, token = check
            self.pending[show_id].discard(token)
            return self.track(replacement, show_id)
        return replacement

    def spider_closed(self, reason):
        if reason != "finished" or not self.pending:
            return
        outcomes = [(show_id, not pending and show_id not in self.failed)
                    for show_id, pending in self.pending.items()]
        conn, cursor = self.db.connect()
        try:
            self.db.use_compodio_DB(cursor)
            cursor.executemany(
                """INSERT INTO episode_show_checks
                       (show_id, last_attempt_at, last_success_at, retry_after)
                   VALUES (%s, UTC_TIMESTAMP(6), IF(%s, UTC_TIMESTAMP(6), NULL),
                           IF(%s, NULL, UTC_TIMESTAMP(6) + INTERVAL 1 HOUR)) AS new
                   ON DUPLICATE KEY UPDATE
                       last_attempt_at = new.last_attempt_at,
                       last_success_at = COALESCE(new.last_success_at, episode_show_checks.last_success_at),
                       retry_after = new.retry_after""",
                [(show_id, successful, successful) for show_id, successful in outcomes],
            )
            conn.commit()
        finally:
            self.db.close(cursor, conn)
        successes = sum(successful for _, successful in outcomes)
        self.crawler.stats.set_value("episode_checks/completed", successes)
        self.crawler.stats.set_value("episode_checks/failed", len(outcomes) - successes)
