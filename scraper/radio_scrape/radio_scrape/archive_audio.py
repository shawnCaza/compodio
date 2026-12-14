import re

import scrapy


RANGE_SIZE = re.compile(rb"bytes 0-1/([1-9][0-9]*)")


def mp3_range_request(url, callback, **cb_kwargs):
    return scrapy.Request(
        url,
        headers={"Range": "bytes=0-1", "Accept-Encoding": "identity"},
        meta={"download_maxsize": 65536, "dont_redirect": True},
        callback=callback,
        cb_kwargs=cb_kwargs,
    )


def mp3_range_size(response):
    return audio_range_size(response, b"audio/mpeg")


def audio_range_size(response, expected_type):
    if response.status != 206 or len(response.body) != 2:
        return None
    content_type = response.headers.get(b"Content-Type", b"").partition(b";")[0].strip().lower()
    size = RANGE_SIZE.fullmatch(response.headers.get(b"Content-Range", b""))
    if content_type == expected_type and size:
        file_size = int(size[1])
        if 2 <= file_size <= 2_147_483_647:
            return file_size
    return None
