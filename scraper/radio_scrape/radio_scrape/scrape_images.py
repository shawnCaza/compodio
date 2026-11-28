import time
import os
import requests
import pathlib
import math
import fcntl
import shutil
import tempfile
from collections import Counter, deque
from concurrent.futures import ThreadPoolExecutor, wait, FIRST_COMPLETED
from datetime import datetime
from dataclasses import dataclass, field
from collections.abc import Iterator
from urllib.parse import urljoin, urlsplit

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
DOWNLOAD_DELAY = 90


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


@dataclass
class RequestResult:
    status: int
    headers: dict
    body_path: str | None = None
    completed: float = 0


def _hostname(url):
    parts = urlsplit(url)
    if parts.scheme not in ("http", "https") or not parts.hostname:
        raise ValueError(f"Invalid image URL: {url}")
    return parts.hostname.lower()


def _request(job, temporary_folder):
    """Make one HTTP hop. Redirects are scheduled by the dispatcher."""
    with requests.request(
        job.method, job.url, allow_redirects=False, stream=True, timeout=30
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
        with Image.open(body_path) as image:
            image = ImageOps.exif_transpose(image).convert("RGB")
            _save_image_variations(props, image)
        try:
            props.dom_colours = dominant_colours(file_path(props, "jpg"))
        except Exception as exc:
            logger.error(f"Error calculating dominant image colours for show {props.show_id}: {exc}")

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
    pending = deque()
    processing = deque()
    running = {}
    busy_hosts = set()
    next_allowed = {}
    counts = Counter()
    slug_counts = Counter(show.slug for show in shows if show.valid_data)
    for show in shows:
        if not show.valid_data:
            continue
        if (slug_counts[show.slug] > 1 or show.slug in (".", "..")
                or pathlib.Path(show.slug).name != show.slug
                or (pathlib.Path(image_root) / show.slug).is_symlink()):
            logger.warning(f"Skipping duplicate or invalid image slug for show {show.id}: {show.slug}")
            counts["failed"] += 1
            continue
        try:
            _hostname(show.image_url)
        except ValueError as exc:
            logger.warning(f"Skipping image for show {show.id}: {exc}")
            counts["failed"] += 1
            continue
        pending.append(ImageJob(show, show.image_url))
        counts["checked"] += 1

    started = time.monotonic()
    with tempfile.TemporaryDirectory(prefix=".image-downloads-", dir=image_root) as temporary_folder:
        with ThreadPoolExecutor(max_workers=workers) as executor:
            try:
                while pending or processing or running:
                    now = time.monotonic()
                    for _ in range(len(pending)):
                        if len(running) >= workers:
                            break
                        job = pending.popleft()
                        host = _hostname(job.url)
                        if host in busy_hosts or (not job.immediate and now < next_allowed.get(host, 0)):
                            pending.append(job)
                            continue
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
                            delay = min(max(0, next_allowed.get(_hostname(job.url), 0) - time.monotonic())
                                        for job in pending)
                            time.sleep(delay)
                        continue
                    timeout = None
                    if pending and len(running) < workers:
                        delays = [max(0, next_allowed.get(_hostname(job.url), 0) - time.monotonic())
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
                            next_allowed[host] = result.completed + (
                                DOWNLOAD_DELAY if result.body_path is not None else CHECK_DELAY
                            )
                            if result.status in (301, 302, 303, 307, 308) and result.headers.get("location"):
                                if job.redirects >= 30:
                                    raise ValueError("Too many redirects")
                                job.url = urljoin(job.url, result.headers["location"])
                                _hostname(job.url)
                                job.redirects += 1
                                pending.append(job)
                            elif result.status == 404:
                                counts["missing"] += 1
                                logger.warning(f"Missing image for show {job.show.id} at {job.url}")
                            elif not 200 <= result.status < 300:
                                raise ValueError(f"HTTP {result.status}")
                            elif job.method == "HEAD":
                                job.props = ImageProps(
                                    headers=result.headers, base_name=job.show.slug,
                                    folder=str(pathlib.Path(image_root) / job.show.slug),
                                    local_modified=job.show.last_updt, url=job.show.image_url,
                                    show_id=job.show.id,
                                )
                                if not job.props.needs_update:
                                    counts["unchanged"] += 1
                                else:
                                    job.method = "GET"
                                    job.url = job.show.image_url
                                    job.redirects = 0
                                    job.immediate = _hostname(job.url) == host
                                    pending.appendleft(job)
                            else:
                                processing.append((job, result.body_path))
                        except Exception as exc:
                            counts["failed"] += 1
                            logger.warning(f"Image request failed for show {job.show.id} at {job.url} ({host}): {exc}")
            finally:
                logger.info(
                    f"Image scrape summary: checked={counts['checked']}, updated={counts['updated']}, "
                    f"unchanged={counts['unchanged']}, missing={counts['missing']}, "
                    f"failed={counts['failed']}, elapsed={time.monotonic() - started:.1f}s"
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
    _save_standard_images(props, image)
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


def _save_standard_images(props: ImageProps, image: Image.Image):
    """
    Saves a jpg and webp version of the image at the original size.
    """

    image.save(file_path(props, "webp"), "webp", lossless=0, quality=50)

    image.save(file_path(props, "jpg"), "jpeg", optimize=True)


def _sizes(image: Image.Image) -> Iterator[ImageDimensions]:
    """
    Calculates the Width and Height of the image for various responsive breakpoints.
    """

    responsive_widths = set(_responsive_widths(image))

    for new_w in sorted(responsive_widths, reverse=True):

        current_w = image.size[0]
        current_h = image.size[1]

        decrease_percent = new_w / current_w
        new_h = int(current_h * decrease_percent)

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
