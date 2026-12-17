import time
import os
import requests
import pathlib
import math
import fcntl
import shutil
import sqlite3
import tempfile
from collections import Counter, deque
from concurrent.futures import ThreadPoolExecutor, wait, FIRST_COMPLETED
from contextlib import closing
from datetime import datetime, timezone
from email.utils import parsedate_to_datetime
from dataclasses import dataclass, field
from collections.abc import Iterator
from urllib.parse import urldefrag, urljoin, urlsplit

from PIL import Image, ImageOps, UnidentifiedImageError
from dotenv import load_dotenv
from loguru import logger

from radio_scrape.radio_scrape.image_colour import dominant_colours
from radio_scrape.radio_scrape.scraper_MySQL import MySQL

"""
    Iterates through all show image urls in the database.
    New, or updated images are downloaded, processed for responsive sizes, 
    their dominant colours are calculated, and the results are saved to the database.
"""

logger.add("logs/radio_scrape.log", format="{time} {level} {message}", level="INFO")
CHECK_DELAY = 1.5
CHECK_INTERVAL = 30 * 24 * 60 * 60
DOWNLOAD_DELAY = 90
DAILY_HOST_LIMIT = 12
BACKOFF_START = 60
BACKOFF_MAX = 30 * 60
HOST_FAILURE_LIMIT = 5
DIRECT_IMAGE_DOWNLOAD_HOSTS = {"kfai.org", "www.kfai.org"}
USER_AGENT = "Mozilla/5.0 (compatible; CompodioImageScraper/1.0; +https://www.compodio.com)"


@dataclass
class Show:
    id: int
    image_url: str
    last_updt: datetime
    slug: str

    @property
    def valid_data(self) -> bool:

        return bool(self.image_url and len(self.image_url) and self.slug)


@dataclass
class ImageDimensions:
    w: int
    h: int


@dataclass
class ImageProps:
    headers: dict
    base_name: str
    folder: str
    local_modified: datetime | None
    url: str
    show_id: int

    dom_colours: list[str] | None = None
    sizes: list[ImageDimensions] = field(default_factory=list)

    @property
    def needs_update(self) -> bool:
        """
        If we have a modified date for an existing local image,
        determine if the remote image is newer.
        return True if the remote image is newer,
        or if the image has never been downloaded.
        """
        # would be nice to use Etags here, but not all servers were returning them
        last_modified = self.last_modified
        local_modified = self.local_modified
        headers = self.headers

        if local_modified and "last-modified" in headers:
            # We have both remote and local modified dates to compare
            needs_updt = True if local_modified < last_modified else False

        elif local_modified and "remote_modified" not in headers:
            # To handle cases where the server doesn't return a last-modified header
            # TODO: add an alternative check to see if the file has changed. ex. Comparing file size?
            needs_updt = False

        else:
            # Show image has never been downloaded
            needs_updt = True

        return needs_updt

    @property
    def last_modified(self) -> datetime:
        """
        If server didn't return a last-modified header,
        we'll use current date as a reference point for future comparisons.
        """
        if "last-modified" not in self.headers:
            return datetime.now()
        else:
            return datetime.strptime(
                self.headers["last-modified"].replace(" GMT", ""),
                "%a, %d %b %Y %H:%M:%S",
            )



@dataclass
class ImageJob:
    show: Show
    url: str
    method: str = "HEAD"
    redirects: int = 0
    props: ImageProps | None = None
    immediate: bool = False
    retried: bool = False

    @property
    def is_initial_request(self):
        return self.props is None and not self.redirects and not self.retried


@dataclass
class RequestResult:
    status: int
    headers: dict
    body_path: str | None = None
    completed: float = 0


class HostRequestLimits:
    """Persist request budgets and cooldowns across scraper runs."""

    def __init__(self, connection, shows=()):
        self.connection = connection
        migrate_checks = not connection.execute(
            "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'image_checks'"
        ).fetchone()
        connection.executescript("""
            CREATE TABLE IF NOT EXISTS host_limits (
                host TEXT PRIMARY KEY, day TEXT NOT NULL, requests INTEGER NOT NULL,
                failures INTEGER NOT NULL, retry_at REAL NOT NULL
            );
            CREATE TABLE IF NOT EXISTS show_checks (
                show_id INTEGER PRIMARY KEY, checked_at REAL NOT NULL
            );
            CREATE TABLE IF NOT EXISTS image_checks (
                url TEXT PRIMARY KEY, checked_at REAL NOT NULL
            );
        """)
        self.hosts = {
            host: (day, requests, failures, retry_at)
            for host, day, requests, failures, retry_at in connection.execute(
                "SELECT host, day, requests, failures, retry_at FROM host_limits"
            )
        }
        self.last_checked = dict(connection.execute("SELECT show_id, checked_at FROM show_checks"))
        if migrate_checks:
            with connection:
                for show in shows:
                    if show.image_url and show.id in self.last_checked:
                        connection.execute(
                            "INSERT INTO image_checks VALUES (?, ?) ON CONFLICT(url) DO UPDATE SET "
                            "checked_at = MAX(checked_at, excluded.checked_at)",
                            (_image_key(show.image_url), self.last_checked[show.id]),
                        )
        self.image_checks = dict(connection.execute("SELECT url, checked_at FROM image_checks"))

    def recently_checked(self, url):
        checked_at = self.image_checks.get(_image_key(url))
        return checked_at is not None and time.time() - checked_at < CHECK_INTERVAL

    def _save(self, host, state):
        with self.connection:
            self.connection.execute("REPLACE INTO host_limits VALUES (?, ?, ?, ?, ?)", (host, *state))
        self.hosts[host] = state

    def exhausted(self, host, day):
        previous_day, requests, _, _ = self.hosts.get(host, ("", 0, 0, 0))
        return previous_day == day and requests >= DAILY_HOST_LIMIT

    def reserve(self, host, day, job):
        previous_day, requests, failures, retry_at = self.hosts.get(host, ("", 0, 0, 0))
        self._save(host, (day, (requests if previous_day == day else 0) + 1, failures, retry_at))
        if job.is_initial_request:
            checked_at = time.time()
            key = _image_key(job.show.image_url)
            with self.connection:
                self.connection.execute("REPLACE INTO show_checks VALUES (?, ?)", (job.show.id, checked_at))
                self.connection.execute("REPLACE INTO image_checks VALUES (?, ?)", (key, checked_at))
            self.last_checked[job.show.id] = checked_at
            self.image_checks[key] = checked_at

    def remaining_backoff(self, host):
        return max(0, self.hosts.get(host, ("", 0, 0, 0))[3] - time.time())

    def fail(self, host, retry_after=None):
        day, requests, failures, _ = self.hosts[host]
        failures += 1
        delay = min(BACKOFF_MAX, BACKOFF_START * 2 ** min(failures - 1, HOST_FAILURE_LIMIT))
        if failures >= HOST_FAILURE_LIMIT:
            delay = BACKOFF_MAX
        if retry_after:
            try:
                requested_delay = (
                    int(retry_after) if retry_after.isdecimal()
                    else parsedate_to_datetime(retry_after).timestamp() - time.time()
                )
                delay = max(delay, requested_delay)
            except (ValueError, OverflowError, OSError):
                pass
        self._save(host, (day, requests, failures, time.time() + delay))
        return failures, delay

    def success(self, host):
        day, requests, failures, _ = self.hosts[host]
        if failures:
            self._save(host, (day, requests, 0, 0))


def _image_key(url):
    return urldefrag(url).url


def _hostname(url):
    parts = urlsplit(url)
    if parts.scheme not in ("http", "https") or not parts.hostname:
        raise ValueError(f"Invalid image URL: {url}")
    return parts.hostname.lower()


def _request(job, temporary_folder):
    """Make one HTTP hop. Redirects are scheduled by the dispatcher."""
    with requests.request(
        job.method, job.url, headers={"User-Agent": USER_AGENT},
        allow_redirects=False, stream=True, timeout=30
    ) as response:
        headers = requests.structures.CaseInsensitiveDict(response.headers)
        body_path = None
        if job.method == "GET" and response.ok and not response.is_redirect:
            with tempfile.NamedTemporaryFile(dir=temporary_folder, delete=False) as body:
                body_path = body.name
                try:
                    for chunk in response.iter_content(chunk_size=65536):
                        if chunk:
                            body.write(chunk)
                except BaseException:
                    pathlib.Path(body_path).unlink(missing_ok=True)
                    raise
        return RequestResult(response.status_code, headers, body_path, time.monotonic())


def _process_image(props, body_path, image_root, database):
    """Generate a complete image set before publishing and updating MySQL."""
    target = pathlib.Path(image_root) / props.base_name
    staging = pathlib.Path(tempfile.mkdtemp(prefix=".image-stage-", dir=image_root))
    backup = None
    published = False
    try:
        props.folder = str(staging)
        with Image.open(body_path) as source, ImageOps.exif_transpose(source) as oriented:
            if oriented.mode == "P" and isinstance(oriented.info.get("transparency"), bytes):
                with oriented.convert("RGBA") as rgba, rgba.convert("RGB") as image:
                    _save_image_variations(props, image)
            else:
                with oriented.convert("RGB") as image:
                    _save_image_variations(props, image)
        try:
            props.dom_colours = dominant_colours(file_path(props, "jpg", str(props.sizes[0].w)))
        except Exception as exc:
            logger.error(f"Error calculating dominant image colours for show {props.show_id}: {exc}")

        # The published directory must be traversable by the image web server.
        staging.chmod(0o755)
        if target.exists():
            backup = pathlib.Path(tempfile.mkdtemp(prefix=".image-backup-", dir=image_root))
            backup.rmdir()
            target.rename(backup)
        try:
            staging.rename(target)
            published = True
            props.folder = str(target)
            database.insert_image(props)
        except BaseException:
            if published:
                shutil.rmtree(target)
            if backup is not None:
                backup.rename(target)
                backup = None
            raise
        if backup is not None:
            shutil.rmtree(backup)
    finally:
        pathlib.Path(body_path).unlink(missing_ok=True)
        if staging.exists():
            shutil.rmtree(staging)


def _run_jobs(shows, image_root, database, workers=4):
    with closing(sqlite3.connect(pathlib.Path(image_root) / ".image-request-limits.sqlite3")) as state:
        return _dispatch_jobs(shows, image_root, database, workers, HostRequestLimits(state, shows))


def _dispatch_jobs(shows, image_root, database, workers, limits):
    pending = deque()
    processing = deque()
    running = {}
    busy_hosts = set()
    paused_hosts = set()
    next_allowed = {}
    counts = Counter()
    slug_counts = Counter(show.slug for show in shows if show.valid_data)
    for show in sorted(shows, key=lambda show: limits.last_checked.get(show.id, 0)):
        if not show.valid_data:
            continue
        if (slug_counts[show.slug] > 1 or show.slug in (".", "..")
                or pathlib.Path(show.slug).name != show.slug
                or (pathlib.Path(image_root) / show.slug).is_symlink()):
            logger.warning(f"Skipping duplicate or invalid image slug for show {show.id}: {show.slug}")
            counts["failed"] += 1
            continue
        try:
            host = _hostname(show.image_url)
        except ValueError as exc:
            logger.warning(f"Skipping image for show {show.id}: {exc}")
            counts["failed"] += 1
            continue
        method = "HEAD"
        if show.last_updt is None and host in DIRECT_IMAGE_DOWNLOAD_HOSTS:
            method = "GET"
        pending.append(ImageJob(show, show.image_url, method=method))

    started = time.monotonic()

    def ready_in(job, host):
        cooldown = 0 if job.immediate else next_allowed.get(host, 0) - time.monotonic()
        return max(cooldown, limits.remaining_backoff(host))

    def retry_request(job, host, error, retry_after=None):
        failures, delay = limits.fail(host, retry_after)
        logger.warning(f"Image request failed for show {job.show.id} at {job.url} ({host}): "
                       f"{error}. Host backoff: {delay:.0f}s")
        if failures >= HOST_FAILURE_LIMIT or delay > BACKOFF_MAX:
            paused_hosts.add(host)
            logger.warning(f"Deferring remaining image requests to {host} for this run.")
        if job.retried:
            counts["failed"] += 1
        else:
            job.retried = True
            pending.appendleft(job)

    with tempfile.TemporaryDirectory(prefix=".image-downloads-", dir=image_root) as temporary_folder:
        with ThreadPoolExecutor(max_workers=workers) as executor:
            try:
                while pending or processing or running:
                    for _ in range(len(pending)):
                        if len(running) >= workers:
                            break
                        job = pending.popleft()
                        if job.is_initial_request and limits.recently_checked(job.show.image_url):
                            counts["recent"] += 1
                            continue
                        host = _hostname(job.url)
                        day = datetime.now(timezone.utc).date().isoformat()
                        if (host in paused_hosts or limits.exhausted(host, day)
                                or limits.remaining_backoff(host) > BACKOFF_MAX):
                            counts["deferred"] += 1
                            continue
                        if host in busy_hosts or ready_in(job, host) > 0:
                            pending.append(job)
                            continue
                        limits.reserve(host, day, job)
                        if limits.exhausted(host, day):
                            logger.info(f"Daily image request limit reached for {host} ({DAILY_HOST_LIMIT}, UTC).")
                        if job.is_initial_request:
                            counts["checked"] += 1
                        job.immediate = False
                        busy_hosts.add(host)
                        running[executor.submit(_request, job, temporary_folder)] = ("request", job, host)
                    while processing and len(running) < workers:
                        job, body_path = processing.popleft()
                        running[executor.submit(_process_image, job.props, body_path, image_root, database)] = (
                            "process", job, None
                        )
                    if not running:
                        if pending:
                            delay = min(ready_in(job, _hostname(job.url)) for job in pending)
                            time.sleep(delay)
                        continue
                    timeout = None
                    if pending and len(running) < workers:
                        delays = [ready_in(job, _hostname(job.url))
                                  for job in pending if _hostname(job.url) not in busy_hosts]
                        if delays:
                            timeout = min(delays)
                    done, _ = wait(running, timeout=timeout, return_when=FIRST_COMPLETED)
                    for future in done:
                        kind, job, host = running.pop(future)
                        if kind == "process":
                            try:
                                future.result()
                                counts["updated"] += 1
                            except Exception as exc:
                                counts["failed"] += 1
                                logger.warning(f"Image processing failed for show {job.show.id}: {exc}")
                            continue
                        busy_hosts.remove(host)
                        next_allowed[host] = time.monotonic() + CHECK_DELAY
                        try:
                            result = future.result()
                        except requests.RequestException as exc:
                            retry_request(job, host, exc)
                            continue
                        except Exception as exc:
                            counts["failed"] += 1
                            logger.warning(f"Image request failed for show {job.show.id} at {job.url} ({host}): {exc}")
                            continue
                        if result.status in (403, 408, 429) or 500 <= result.status < 600:
                            retry_request(job, host, f"HTTP {result.status}", result.headers.get("retry-after"))
                            continue
                        try:
                            next_allowed[host] = result.completed + (
                                DOWNLOAD_DELAY if result.body_path is not None else CHECK_DELAY
                            )
                            if result.status in (301, 302, 303, 307, 308) and result.headers.get("location"):
                                if job.redirects >= 30:
                                    raise ValueError("Too many redirects")
                                job.url = urljoin(job.url, result.headers["location"])
                                _hostname(job.url)
                                job.redirects += 1
                                job.retried = False
                                pending.append(job)
                            elif result.status in (404, 410):
                                limits.success(host)
                                counts["missing"] += 1
                                logger.warning(f"Missing image for show {job.show.id} at {job.url}: HTTP {result.status}")
                            elif not 200 <= result.status < 300:
                                raise ValueError(f"HTTP {result.status}")
                            else:
                                if job.props is None:
                                    job.props = ImageProps(
                                        headers=result.headers, base_name=job.show.slug,
                                        folder=str(pathlib.Path(image_root) / job.show.slug),
                                        local_modified=job.show.last_updt, url=job.show.image_url,
                                        show_id=job.show.id,
                                    )
                                if job.method == "GET":
                                    limits.success(host)
                                    processing.append((job, result.body_path))
                                elif not job.props.needs_update:
                                    limits.success(host)
                                    counts["unchanged"] += 1
                                else:
                                    job.method = "GET"
                                    job.url = job.show.image_url
                                    job.redirects = 0
                                    job.retried = False
                                    job.immediate = _hostname(job.url) == host
                                    pending.appendleft(job)
                        except Exception as exc:
                            counts["failed"] += 1
                            logger.warning(f"Image request failed for show {job.show.id} at {job.url} ({host}): {exc}")
            finally:
                logger.info(
                    f"Image scrape summary: checked={counts['checked']}, updated={counts['updated']}, "
                    f"unchanged={counts['unchanged']}, missing={counts['missing']}, "
                    f"recent={counts['recent']}, "
                    f"failed={counts['failed']}, deferred={counts['deferred']}, "
                    f"elapsed={time.monotonic() - started:.1f}s"
                )
    return counts


def scrape_images():
    load_dotenv()
    image_root = pathlib.Path(os.getenv("IMAGE_PATH")) / "shows"
    image_root.mkdir(parents=True, exist_ok=True)
    with (image_root / ".scrape-images.lock").open("a") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            logger.warning("Image scrape already running for this image directory; skipping.")
            return
        database = MySQL()
        _run_jobs(_all_shows(database), image_root, database)


def _all_shows(mySQL: MySQL) -> list[Show]:
    return [Show(**row) for row in mySQL.get_show_images()]


def _save_image_variations(props: ImageProps, image: Image.Image):

    _setup_save_folder(props)
    props.sizes = list(_sizes(image))
    _save_responsive_images(props, image)


def _setup_save_folder(props: ImageProps):
    """
    creates a folder for this show's images, and clears out any existing files.
    """
    image_folder_path = pathlib.Path(props.folder)
    image_folder_path.mkdir(parents=True, exist_ok=True)

    # Clear out any existing files in the folder
    for file in image_folder_path.iterdir():
        file.unlink()


def _sizes(image: Image.Image) -> Iterator[ImageDimensions]:
    """
    Calculates the Width and Height of the image for various responsive breakpoints.
    """

    responsive_widths = set(_responsive_widths(image))
    if not responsive_widths:
        responsive_widths.add(image.width)

    for new_w in sorted(responsive_widths, reverse=True):

        current_w = image.size[0]
        current_h = image.size[1]

        decrease_percent = new_w / current_w
        new_h = max(1, int(current_h * decrease_percent))

        yield ImageDimensions(w=new_w, h=new_h)


def _responsive_widths(image: Image.Image) -> Iterator[int]:
    """
    Because images are often not the same aspect ratio as the responsive image container,
    the image dimensions we need depend on the aspect ratio of the image compared to
    max-heights/widths allowed by css. As such, the values used here to calculate
    the image sizes are coupled with the css max-widths, max-heights, and margins
    values used across various screen sizes.
    """

    orig_w = image.width
    orig_h = image.height
    aspect_ratio = orig_w / orig_h

    # potential image margins, max width, max height for each breakpoint used in css
    image_breakpoint_constraints = [
        (None, 180, 40),
        (334, 188, 24),
        (386, 218, 24),
        (398, 224, 24),
        (None, 280, 0),
    ]

    for max_w, max_h, margin in image_breakpoint_constraints:

        # margin is applied to image area only when
        # height is proportionally larger than a 16:9 aspect ratio
        margin = margin if aspect_ratio < 16 / 9 or margin == 40 else 0

        # The available width for the image is constrained by the max height and margin
        available_w = math.ceil((max_h - margin) * aspect_ratio)

        new_w = available_w if not max_w or available_w < max_w else max_w

        # add new_w, as well as retina sized variations, to responsive_widths.
        # Only add a width that's smaller than the original. we're not upscaling.
        for width in [new_w, new_w * 2, new_w * 3]:
            if width < orig_w:
                yield width


def _save_responsive_images(props: ImageProps, image: Image.Image) -> None:

    for size in props.sizes:

        resized_image = image.resize(size=(size.w, size.h))

        resized_image.save(file_path(props, "jpg", str(size.w)), "jpeg", optimize=True)

        resized_image.save(
            file_path(props, "webp", str(size.w)), "webp", lossless=0, quality=50
        )


def file_path(props: ImageProps, ext: str, suffix: str | None = None) -> str:
    """
    Returns a file path string for the image based on specified extension and suffix(optional).
    """
    if suffix is not None:
        return f"{props.folder}/{props.base_name}_{suffix}.{ext}"
    else:
        return f"{props.folder}/{props.base_name}.{ext}"


if __name__ == "__main__":
    scrape_images()
