"""WWOZ's verified series and their scheduled editions."""

from dataclasses import dataclass
from urllib.parse import urlsplit

from radio_scrape.radio_scrape.items import ShowItem


SOURCE = "wwoz"
STATION_HOST = "www.wwoz.org"
SCHEDULE_URL = f"https://{STATION_HOST}/schedule"


@dataclass(frozen=True)
class Series:
    name: str
    description: str
    duration: int | None


JAX = Series("Jazz from Jax Brewery", "WWOZ's weekday afternoon jazz program.", 10800)
MORNING = Series("The Morning Set", "WWOZ's weekday morning contemporary jazz program.", 10800)
NEW_ORLEANS = Series("New Orleans Music Show", "WWOZ's weekday midday New Orleans music program.", 10800)
TRADITIONAL = Series("Traditional Jazz", "WWOZ's weekday morning traditional jazz program.", 7200)
OVERNIGHT = Series("Overnight Music", "WWOZ's overnight music broadcasts.", None)

# Match official program slugs, so unrelated shows and weekend editions keep
# their existing identities even when the display titles are similar.
EDITIONS = {
    "jazz-jax-brewery-with-maryse-dejean": (JAX, "Maryse Déjean"),
    "jazz-jax-brewery-with-tr-johnson": (JAX, "T.R. Johnson"),
    "jazz-jax-brewery-with-al-colon": (JAX, "Al Colón"),
    "jazz-jax-brewery-with-keith-hill": (JAX, "Keith Hill"),
    "jazz-jax-brewery-with-charles-burchell": (JAX, "Charles Burchell"),
    "morning-set-with-fox-duhon": (MORNING, "Fox Duhon"),
    "morning-set-with-mark-lamaire": (MORNING, "Mark LaMaire"),
    "morning-set-with-breaux-bridges": (MORNING, "Breaux Bridges"),
    "morning-set-with-scott-borne": (MORNING, "Scott Borne"),
    "morning-set-with-dave-dauterive": (MORNING, "Dave Dauterive"),
    "new-orleans-music-show-with-murf-reeves": (NEW_ORLEANS, "Murf Reeves"),
    "new-orleans-music-show-with-cole-williams": (NEW_ORLEANS, "Cole Williams"),
    "new-orleans-music-show-with-missy-bowen": (NEW_ORLEANS, "Missy Bowen"),
    "new-orleans-music-show-with-michael-dominici": (NEW_ORLEANS, "Michael Dominici"),
    "new-orleans-music-show-with-black-mold-or-bill-deturk": (NEW_ORLEANS, "Black Mold or Bill DeTurk"),
    "traditional-jazz-with-dan-meyer": (TRADITIONAL, "Dan Meyer"),
    "traditional-jazz-with-leslie-cooper": (TRADITIONAL, "Leslie Cooper"),
    "traditional-jazz-with-tom-saunders": (TRADITIONAL, "Tom Saunders"),
    "traditional-jazz-with-sally-young": (TRADITIONAL, "Sally Young"),
    "traditional-jazz-with-jazz-police": (TRADITIONAL, "The Jazz Police"),
    "overnight-music-monday": (OVERNIGHT, None),
    "overnight-music-tuesday": (OVERNIGHT, None),
    "over-night-music-with-d-rootzmaster-mid-3am": (OVERNIGHT, "D Rootzmaster"),
    "over-night-music-with-d-rootzmaster-3am-6am": (OVERNIGHT, "D Rootzmaster"),
    "overnight-music-thursday": (OVERNIGHT, None),
    "overnight-music-friday": (OVERNIGHT, None),
    "overnight-music-saturday": (OVERNIGHT, None),
    "overnight-music-sunday": (OVERNIGHT, None),
}


def series_edition(program_url):
    parts = urlsplit(program_url or "")
    if parts.hostname == STATION_HOST and parts.path.startswith("/programs/"):
        return EDITIONS.get(parts.path.removeprefix("/programs/").rstrip("/"))
    return None


def series_show(series):
    return ShowItem(
        showName=series.name,
        source=SOURCE,
        img=None,
        desc=series.description,
        host="WWOZ",
        internal_link=SCHEDULE_URL,
        ext_link=None,
        email=None,
        duration=series.duration,
    )
