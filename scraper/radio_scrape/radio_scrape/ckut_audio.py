import re
import time

import requests
from urllib3.exceptions import HTTPError


ARCHIVE_ORIGIN = "https://archives.ckut.ca"
ARCHIVE_URL = re.compile(
    rf"{re.escape(ARCHIVE_ORIGIN)}/(?:archives/)?128/"
    r"(\d{8}\.\d{2}\.\d{2}(?:\.\d{2})?-\d{2}\.\d{2}(?:\.\d{2})?\.mp3)"
)
CONTENT_RANGE = re.compile(r"bytes 0-1/([0-9]+)", re.IGNORECASE)
EPISODE_DELAY = 2


def archive_filename(url):
    match = ARCHIVE_URL.fullmatch(url or "")
    return match[1] if match else None


def probe_size(direct_url):
    try:
        with requests.get(
            direct_url,
            headers={"Range": "bytes=0-1", "Accept-Encoding": "identity"},
            stream=True,
            allow_redirects=False,
            timeout=(1.5, 2.5),
        ) as response:
            if response.status_code != 206:
                return None
            if response.headers.get("Content-Type", "").split(";")[0].strip().lower() != "audio/mpeg":
                return None
            match = CONTENT_RANGE.fullmatch(response.headers.get("Content-Range", ""))
            if match and int(match[1]) >= 2 and len(response.raw.read(3)) == 2:
                return int(match[1])
    except (OSError, HTTPError):
        pass
    return None


def ready_audio_size(filename):
    direct_url = f"{ARCHIVE_ORIGIN}/archives/128/{filename}"
    size = probe_size(direct_url)
    if size is not None:
        return size

    # CKUT can generate the file on a HEAD to this path.
    try:
        requests.head(
            f"{ARCHIVE_ORIGIN}/128/{filename}",
            allow_redirects=False,
            timeout=(1.5, 4),
        ).close()
    except requests.RequestException:
        pass

    for delay in (0, 0.25):
        if delay:
            time.sleep(delay)
        size = probe_size(direct_url)
        if size is not None:
            return size
    return None
