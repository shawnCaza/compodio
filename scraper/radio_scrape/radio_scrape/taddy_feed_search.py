"""Discover Apple Podcasts and Spotify listings with one Taddy search per show."""

import logging
import os
from pathlib import Path
import re
import unicodedata
from urllib.parse import urlsplit, urlunsplit

from bs4 import BeautifulSoup
from dotenv import dotenv_values
import mysql.connector
import requests

from .podcast_service_search import verified_show_match
from .scraper_MySQL import MySQL, RECENT_PODCAST_EPISODE, podcast_lookup_episode_window


LOGGER = logging.getLogger(__name__)
RUN_LIMIT = 16
LOCK_NAME = "compodio_taddy_feed_search"
TIMEOUT = (5, 15)
TADDY_SEARCH = """
query SearchPodcasts($title: String!) {
  search(term: $title, filterForTypes: [PODCASTSERIES], limitPerPage: 5) {
    searchId
    podcastSeries { uuid name authorName description itunesId websiteUrl }
  }
}
"""

SELECT_SHOWS = f"""
    SELECT shows.id, shows.showName, shows.source, shows.host, shows.`desc`,
           apple.show_id IS NULL AS missing_apple, spotify.show_id IS NULL AS missing_spotify
    FROM shows
    LEFT JOIN taddy_show_checks AS checks ON checks.show_id = shows.id
    LEFT JOIN ext_feed_links AS apple ON apple.show_id = shows.id AND apple.feedType = 'apple'
    LEFT JOIN ext_feed_links AS spotify ON spotify.show_id = shows.id AND spotify.feedType = 'spotify'
    WHERE REGEXP_LIKE(shows.showName, '[^[:space:]]')
      AND (apple.show_id IS NULL OR spotify.show_id IS NULL)
      AND {RECENT_PODCAST_EPISODE}
    ORDER BY checks.checked_at ASC, shows.id ASC
    LIMIT %s
"""


class LookupFailed(RuntimeError):
    """A provider did not return a usable lookup response."""


def request_json(session, service, method, url, **kwargs):
    try:
        response = session.request(method, url, timeout=TIMEOUT, allow_redirects=False, **kwargs)
        if response.status_code != 200:
            raise LookupFailed(f"{service} returned HTTP {response.status_code}")
        data = response.json()
    except (requests.RequestException, ValueError) as error:
        raise LookupFailed(f"{service} request failed ({type(error).__name__})") from None

    if not isinstance(data, dict) or data.get("errors"):
        raise LookupFailed(f"{service} returned an invalid response or API error")
    return data


def search_taddy(session, headers, title):
    data = request_json(
        session, "Taddy", "POST", "https://api.taddy.org",
        headers=headers, json={"query": TADDY_SEARCH, "variables": {"title": title}},
    )
    try:
        candidates = data["data"]["search"]["podcastSeries"]
    except (KeyError, TypeError):
        raise LookupFailed("Taddy response is missing podcast search results") from None
    if not isinstance(candidates, list) or any(not isinstance(item, dict) for item in candidates):
        raise LookupFailed("Taddy returned invalid podcast search results")
    return candidates


def normalize_title(value):
    text = unicodedata.normalize("NFKC", value).casefold()
    return " ".join(re.findall(r"[^\W_]+", text))


def platform_url(value, host, path_pattern):
    if not value:
        return None
    try:
        url = urlsplit(value.strip())
    except ValueError:
        return None
    if (url.scheme == "https" and url.netloc.lower() == host
            and re.fullmatch(path_pattern, url.path)):
        return urlunsplit(("https", host, url.path.rstrip("/"), "", ""))
    return None


def spotify_link(candidate):
    host = "open.spotify.com"
    path = r"/show/[a-zA-Z0-9]{22}/?"
    listing = platform_url(candidate.get("websiteUrl"), host, path)
    links = {listing} if listing else set()

    title = normalize_title(candidate["name"])
    labels = {
        f"{title} on spotify",
        f"listen to {title} on spotify",
        f"subscribe to {title} on spotify",
        "listen to this podcast on spotify",
        "listen to our podcast on spotify",
    }
    description = candidate.get("description") or ""
    if "<" in description:
        markup = BeautifulSoup(description, "html.parser")
        for anchor in markup.find_all("a", href=True):
            if normalize_title(anchor.get_text(" ", strip=True)) in labels:
                listing = platform_url(anchor["href"], host, path)
                if listing:
                    links.add(listing)
        description = markup.get_text("\n")
    for line in description.splitlines():
        label, separator, url = line.partition(": ")
        if separator and normalize_title(label) in labels:
            listing = platform_url(url, host, path)
            if listing:
                links.add(listing)

    if len(links) == 1:
        return links.pop()
    return None


def apple_link(session, candidate):
    apple_id = candidate.get("itunesId")
    if not isinstance(apple_id, (int, float)) or not apple_id > 0 or apple_id % 1 != 0:
        return None
    apple_id = int(apple_id)
    data = request_json(
        session, "Apple Podcasts", "GET", "https://itunes.apple.com/lookup",
        params={"id": apple_id, "entity": "podcast"},
    )
    results = data.get("results")
    if not isinstance(results, list):
        raise LookupFailed("Apple Podcasts response is missing lookup results")
    for result in results:
        if result.get("kind") == "podcast" and apple_id in (result.get("collectionId"), result.get("trackId")):
            return platform_url(
                result.get("collectionViewUrl"), "podcasts.apple.com",
                rf"/(?:[a-z]{{2}}/)?podcast/(?:[^/]+/)?id{apple_id}/?",
            )
    return None


def discover_links(session, headers, show):
    title = normalize_title(show["showName"])
    candidates = search_taddy(session, headers, show["showName"].strip())
    matches = []
    for candidate in candidates:
        if not title or normalize_title(candidate.get("name") or "") != title:
            continue
        description = candidate.get("description") or ""
        if verified_show_match(show, description, candidate.get("authorName"), description):
            matches.append(candidate)

    if len(matches) != 1:
        return {}

    candidate = matches[0]
    links = {}
    if show["missing_apple"]:
        links["apple"] = apple_link(session, candidate)
    if show["missing_spotify"]:
        links["spotify"] = spotify_link(candidate)
    return {platform: link for platform, link in links.items() if link}


def save_check(cursor, connection, show_id, links):
    saved = []
    for platform, link in links.items():
        cursor.execute(
            """INSERT INTO ext_feed_links (show_id, link, feedType) VALUES (%s, %s, %s)
               ON DUPLICATE KEY UPDATE link = ext_feed_links.link""",
            (show_id, link, platform),
        )
        if cursor.rowcount == 1:
            saved.append(platform)

    cursor.execute(
        """INSERT INTO taddy_show_checks (show_id, checked_at) VALUES (%s, UTC_TIMESTAMP(6))
           ON DUPLICATE KEY UPDATE checked_at = UTC_TIMESTAMP(6)""",
        (show_id,),
    )
    connection.commit()
    return saved


def run(database, session, headers):
    connection, cursor = database.connect()
    try:
        cursor.execute("SELECT GET_LOCK(%s, 0) AS acquired", (LOCK_NAME,))
        if cursor.fetchone()["acquired"] != 1:
            LOGGER.info("A Taddy discovery run already holds the database lock")
            return 0

        cursor.execute(SELECT_SHOWS, (*podcast_lookup_episode_window(), RUN_LIMIT))
        shows = cursor.fetchall()
        connection.commit()
        LOGGER.info("Selected %d shows for Taddy discovery", len(shows))
        for show in shows:
            LOGGER.info("Checking show %s (%s)", show["id"], show["showName"])
            links = discover_links(session, headers, show)
            saved = save_check(cursor, connection, show["id"], links)
            LOGGER.info("Show %s: %s", show["id"], ", ".join(saved) or "no new verified listings")
        return 0
    except LookupFailed as error:
        LOGGER.error("Taddy discovery stopped: %s", error)
        return 1
    finally:
        # The server releases the advisory lock and rolls back uncommitted writes on close.
        database.close(cursor, connection)


def main():
    logging.basicConfig(level=logging.INFO, format="%(levelname)s %(message)s")
    root = Path(__file__).resolve().parents[3]
    environment = {**dotenv_values(root / ".env"), **dotenv_values(root / ".env.local"), **os.environ}
    credentials = {key: (environment.get(key) or "").strip() for key in ("TADDY_USER_ID", "TADDY_API_KEY")}
    missing = [key for key, value in credentials.items() if not value]
    if missing:
        LOGGER.error("Missing Taddy configuration: %s", ", ".join(missing))
        return 1

    headers = {"X-USER-ID": credentials["TADDY_USER_ID"], "X-API-KEY": credentials["TADDY_API_KEY"]}
    try:
        with requests.Session() as session:
            return run(MySQL(), session, headers)
    except mysql.connector.Error as error:
        if error.errno == 1146:
            LOGGER.error("Taddy discovery table taddy_show_checks is missing from the database.")
        else:
            LOGGER.error("Database error during Taddy discovery: %s", error)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
