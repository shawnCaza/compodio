import tempfile
from stat import S_IMODE
import threading
import time
import unittest
import warnings
from pathlib import Path
from unittest.mock import Mock, patch

from PIL import Image

from radio_scrape.radio_scrape import scrape_images as scraper


class ImageScraperTests(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.root = Path(self.folder.name)

    def tearDown(self):
        self.folder.cleanup()

    def show(self, show_id, url):
        return scraper.Show(show_id, url, None, f"show-{show_id}")

    def test_dispatcher_limits_hosts_and_continues_after_errors(self):
        active = set()
        lock = threading.Lock()
        events = []
        max_active = [0]

        def request(job, temp_folder):
            host = scraper._hostname(job.url)
            with lock:
                self.assertNotIn(host, active)
                active.add(host)
                max_active[0] = max(max_active[0], len(active))
                events.append((job.show.id, job.method, host, time.monotonic()))
            time.sleep(0.02)
            with lock:
                active.remove(host)
            if job.show.id == 5:
                return scraper.RequestResult(404, {}, completed=time.monotonic())
            if host.startswith("source"):
                return scraper.RequestResult(302, {"location": "https://shared.test/image"}, completed=time.monotonic())
            if job.method == "HEAD":
                return scraper.RequestResult(200, {}, completed=time.monotonic())
            path = Path(temp_folder) / str(job.show.id)
            path.write_bytes(b"image")
            return scraper.RequestResult(200, {}, str(path), time.monotonic())

        def process(props, body, image_root, database):
            Path(body).unlink()

        shows = [self.show(i, f"https://host{i}.test/image") for i in range(1, 6)]
        shows += [self.show(6, "https://source1.test/image"), self.show(7, "https://source2.test/image")]
        with patch.object(scraper, "_request", side_effect=request), \
             patch.object(scraper, "_process_image", side_effect=process), \
             patch.object(scraper, "CHECK_DELAY", 0.01), \
             patch.object(scraper, "DOWNLOAD_DELAY", 0.04):
            result = scraper._run_jobs(shows, self.root, object())
        self.assertEqual(result["updated"], 6)
        self.assertEqual(result["missing"], 1)
        self.assertEqual(max_active[0], 4)
        self.assertEqual(sum(host == "shared.test" for _, _, host, _ in events), 4)
        for show_id in (1, 2, 3, 4):
            methods = [method for sid, method, _, _ in events if sid == show_id]
            self.assertEqual(methods, ["HEAD", "GET"])

    def test_gone_image_is_missing_and_preserves_cached_artwork(self):
        show = self.show(1, "https://example.test/expired.jpg")
        target = self.root / show.slug
        target.mkdir()
        cached = target / f"{show.slug}_10.jpg"
        cached.write_bytes(b"cached artwork")
        database = Mock()
        gone = scraper.RequestResult(410, {}, completed=time.monotonic())
        with patch.object(scraper, "_request", return_value=gone) as request:
            result = scraper._run_jobs([show], self.root, database)

        request.assert_called_once()
        database.insert_image.assert_not_called()
        self.assertEqual(result["missing"], 1)
        self.assertEqual(result["failed"], 0)
        self.assertEqual(cached.read_bytes(), b"cached artwork")

    def test_publishing_and_database_failure_restores_previous_files(self):
        class Database:
            fail = False
            calls = 0

            def insert_image(self, props):
                self.calls += 1
                if self.fail:
                    raise RuntimeError("database failed")

        database = Database()
        image = Image.new("RGB", (10, 10), "red")
        source = self.root / "input.png"
        image.save(source)
        props = scraper.ImageProps({}, "show-1", "", None, "https://example.test/a", 1)
        target = self.root / "show-1"
        target.mkdir()
        (target / "old").write_text("original")
        with patch.object(scraper, "dominant_colours", return_value=["#ff0000"]):
            database.fail = True
            with self.assertRaisesRegex(RuntimeError, "database failed"):
                scraper._process_image(props, source, self.root, database)
            self.assertEqual((target / "old").read_text(), "original")
            image.save(source)
            database.fail = False
            scraper._process_image(props, source, self.root, database)
        self.assertTrue((target / "show-1_10.jpg").is_file())
        self.assertTrue((target / "show-1_10.webp").is_file())
        self.assertFalse((target / "show-1.jpg").exists())
        self.assertFalse((target / "show-1.webp").exists())
        self.assertEqual(S_IMODE(target.stat().st_mode), 0o755)
        self.assertEqual(database.calls, 2)

    def test_palette_with_byte_transparency_produces_rgb_variants_without_warning(self):
        source = self.root / "input.png"
        with Image.new("P", (10, 10), 1) as image:
            image.putpalette([0, 0, 255, 255, 0, 0] + [0] * 762)
            image.save(source, transparency=b"\x00\x80")
        props = scraper.ImageProps({}, "show-1", "", None, "https://example.test/a", 1)
        with warnings.catch_warnings(), patch.object(scraper, "dominant_colours", return_value=["#ff0000"]):
            warnings.filterwarnings("error", message="Palette images with Transparency expressed in bytes")
            scraper._process_image(props, source, self.root, Mock())

        for extension in ("jpg", "webp"):
            with Image.open(self.root / "show-1" / f"show-1_10.{extension}") as variant:
                self.assertEqual(variant.mode, "RGB")

    def test_responsive_variants_cover_sizes_and_extreme_aspect_ratios(self):
        for width, height in ((10, 10), (2000, 2), (1, 2000), (800, 400)):
            with self.subTest(width=width, height=height):
                props = scraper.ImageProps({}, "show", str(self.root), None, "https://example.test", 1)
                with Image.new("RGB", (width, height), "red") as image:
                    scraper._save_image_variations(props, image)
                self.assertTrue(props.sizes)
                for size in props.sizes:
                    self.assertGreaterEqual(size.h, 1)
                    for extension in ("jpg", "webp"):
                        self.assertTrue((self.root / f"show_{size.w}.{extension}").is_file())

    def test_colour_thumbnail_bounds(self):
        from radio_scrape.radio_scrape.image_colour import _read_rgb_image
        for size in ((1024, 512), (512, 1024), (512, 512), (20, 10)):
            with self.subTest(size=size):
                path = self.root / "image.png"
                Image.new("RGB", size, "red").save(path)
                pixels = _read_rgb_image(str(path))
                self.assertLessEqual(pixels.shape[0] * pixels.shape[1], 256 * 256)
                self.assertLessEqual(pixels.shape[0], size[1])
                self.assertLessEqual(pixels.shape[1], size[0])

    def test_cooldown_and_parallel_speedup(self):
        events = []

        def request(job, temp_folder):
            events.append((job.show.id, job.method, scraper._hostname(job.url), time.monotonic()))
            time.sleep(0.02)
            if job.method == "HEAD":
                return scraper.RequestResult(200, {}, completed=time.monotonic())
            path = Path(temp_folder) / str(job.show.id)
            path.write_bytes(b"image")
            return scraper.RequestResult(200, {}, str(path), time.monotonic())

        def process(props, body, image_root, database):
            Path(body).unlink()

        shows = [self.show(1, "https://same.test/a"), self.show(2, "https://same.test/b")]
        shows += [self.show(i, f"https://host{i}.test/a") for i in range(3, 6)]
        serial_root = self.root / "serial"
        serial_root.mkdir()
        with patch.object(scraper, "_request", side_effect=request), \
             patch.object(scraper, "_process_image", side_effect=process), \
             patch.object(scraper, "CHECK_DELAY", 0.01), \
             patch.object(scraper, "DOWNLOAD_DELAY", 0.08):
            start = time.monotonic()
            scraper._run_jobs(shows, serial_root, object(), workers=1)
            serial = time.monotonic() - start
            events.clear()
            start = time.monotonic()
            scraper._run_jobs(shows, self.root, object(), workers=4)
            parallel = time.monotonic() - start
        same = [(sid, method, timestamp) for sid, method, host, timestamp in events if host == "same.test"]
        self.assertEqual([(sid, method) for sid, method, _ in same],
                         [(1, "HEAD"), (1, "GET"), (2, "HEAD"), (2, "GET")])
        self.assertGreaterEqual(same[2][2] - same[1][2], 0.095)
        self.assertLess(parallel, serial)

    def test_redirect_loop_and_timeout_do_not_stop_other_hosts(self):
        def request(job, temp_folder):
            if job.show.id == 1:
                return scraper.RequestResult(302, {"location": "/loop"}, completed=time.monotonic())
            if job.show.id == 2:
                raise scraper.requests.Timeout("timeout")
            if job.method == "HEAD":
                return scraper.RequestResult(200, {}, completed=time.monotonic())
            body = Path(temp_folder) / "body"
            body.write_bytes(b"image")
            return scraper.RequestResult(200, {}, str(body), time.monotonic())

        shows = [self.show(i, f"https://host{i}.test/a") for i in range(1, 4)]
        with patch.object(scraper, "_request", side_effect=request), \
             patch.object(scraper, "_process_image", side_effect=lambda props, body, root, db: Path(body).unlink()), \
             patch.object(scraper, "CHECK_DELAY", 0), patch.object(scraper, "DOWNLOAD_DELAY", 0), \
             patch.object(scraper, "DAILY_HOST_LIMIT", 50), \
             patch.object(scraper, "BACKOFF_START", 0):
            result = scraper._run_jobs(shows, self.root, object())
        self.assertEqual(result["failed"], 2)
        self.assertEqual(result["updated"], 1)

    def test_daily_limit_counts_redirects_and_survives_restart(self):
        show = self.show(1, "https://example.test/first")
        redirect = scraper.RequestResult(
            302, {"location": "/next"}, completed=time.monotonic()
        )
        with patch.object(scraper, "DAILY_HOST_LIMIT", 2), \
             patch.object(scraper, "CHECK_DELAY", 0), \
             patch.object(scraper, "_request", return_value=redirect) as request:
            result = scraper._run_jobs([show], self.root, object())
            self.assertEqual(result["deferred"], 1)
            self.assertEqual(request.call_count, 2)
            other_show = self.show(2, "https://example.test/other")
            result = scraper._run_jobs([other_show], self.root, object())
            self.assertEqual(result["deferred"], 1)
            self.assertEqual(request.call_count, 2)

    def test_backoff_grows_persists_and_honours_retry_after(self):
        path = self.root / "limits.sqlite3"
        job = scraper.ImageJob(self.show(1, "https://example.test/image"), "https://example.test/image")
        with scraper.closing(scraper.sqlite3.connect(path)) as connection:
            limits = scraper.HostRequestLimits(connection)
            limits.reserve("example.test", "2026-11-28", job)
            with patch.object(scraper.time, "time", return_value=100):
                self.assertEqual(limits.fail("example.test"), (1, 60))
                self.assertEqual(limits.fail("example.test"), (2, 120))
                self.assertEqual(limits.fail("example.test", "500"), (3, 500))
        with scraper.closing(scraper.sqlite3.connect(path)) as connection:
            limits = scraper.HostRequestLimits(connection)
            with patch.object(scraper.time, "time", return_value=150):
                self.assertEqual(limits.remaining_backoff("example.test"), 450)
                limits.success("example.test")
                self.assertEqual(limits.remaining_backoff("example.test"), 0)
            with patch.object(scraper, "DAILY_HOST_LIMIT", 1):
                self.assertTrue(limits.exhausted("example.test", "2026-11-28"))
                self.assertFalse(limits.exhausted("example.test", "2026-11-29"))

    def test_blocked_host_is_deferred_without_stalling_other_hosts(self):
        shows = [self.show(i, f"https://blocked.test/{i}") for i in (1, 2, 3)]
        shows.append(self.show(4, "https://healthy.test/image"))

        def request(job, temp_folder):
            status = 520 if scraper._hostname(job.url) == "blocked.test" else 404
            return scraper.RequestResult(status, {}, completed=time.monotonic())

        with patch.object(scraper, "_request", side_effect=request) as send, \
             patch.object(scraper, "CHECK_DELAY", 0), \
             patch.object(scraper, "BACKOFF_START", 0), \
             patch.object(scraper, "HOST_FAILURE_LIMIT", 2):
            result = scraper._run_jobs(shows, self.root, object())
        self.assertEqual(send.call_count, 3)
        self.assertEqual(result["failed"], 1)
        self.assertEqual(result["missing"], 1)
        self.assertEqual(result["deferred"], 2)

    def test_invalid_image_preserves_existing_folder(self):
        source = self.root / "bad"
        source.write_bytes(b"not an image")
        target = self.root / "show-1"
        target.mkdir()
        (target / "old").write_text("original")
        props = scraper.ImageProps({}, "show-1", "", None, "https://example.test/a", 1)
        with self.assertRaises(scraper.UnidentifiedImageError):
            scraper._process_image(props, source, self.root, object())
        self.assertEqual((target / "old").read_text(), "original")

    def test_lock_prevents_second_run(self):
        lockfile = self.root / "shows" / ".scrape-images.lock"
        lockfile.parent.mkdir()
        with lockfile.open("a") as lock:
            scraper.fcntl.flock(lock, scraper.fcntl.LOCK_EX | scraper.fcntl.LOCK_NB)
            with patch.dict("os.environ", {"IMAGE_PATH": str(self.root)}), \
                 patch.object(scraper, "_all_shows") as fetch:
                scraper.scrape_images()
            fetch.assert_not_called()

    def test_one_http_hop_spools_body_and_closes_response(self):
        response = Mock()
        response.__enter__ = Mock(return_value=response)
        response.__exit__ = Mock(return_value=False)
        response.status_code = 200
        response.ok = True
        response.is_redirect = False
        response.headers = {"Content-Type": "image/jpeg"}
        response.iter_content.return_value = [b"one", b"two"]
        job = scraper.ImageJob(self.show(1, "https://example.test/a"),
                               "https://example.test/a", method="GET")
        with patch.object(scraper.requests, "request", return_value=response) as request:
            result = scraper._request(job, self.root)
        self.assertEqual(Path(result.body_path).read_bytes(), b"onetwo")
        request.assert_called_once_with(
            "GET", job.url, headers={"User-Agent": scraper.USER_AGENT},
            allow_redirects=False, stream=True, timeout=30,
        )
        response.__exit__.assert_called_once()


if __name__ == "__main__":
    unittest.main()
