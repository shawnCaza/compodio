"""Generate browse tags from the descriptions of shows that have episodes."""

import argparse
from collections import Counter, defaultdict
from contextlib import closing
from html import unescape
import json
import re
import unicodedata

from sklearn.feature_extraction.text import ENGLISH_STOP_WORDS
from spacy.lang.fr.stop_words import STOP_WORDS as FRENCH_STOP_WORDS

if __package__:
    from .scraper_MySQL import MySQL
else:
    from scraper_MySQL import MySQL


MIN_SHOWS = 3
MAX_TAG_LENGTH = 50  # all_tags.tag
REVIEWED_PHRASES = {
    "current affairs": "current affairs",
    "current events": "current events",
    "cross-genre": "cross genre",
    "cross genre": "cross genre",
    "cross-section": "cross section",
    "cross section": "cross section",
    "east coast": "east coast",
    "public affairs": "public affairs",
    "public policy": "public policy",
    "old school": "old school",
    "hidden gem": "hidden gems",
    "hidden gems": "hidden gems",
    "local artist": "local artists",
    "local artists": "local artists",
    "local music": "local music",
    "local news": "local news",
    "west coast": "west coast",
}

# Keep existing tag names for these established aliases.
ALIASES = {
    "activist": "activism",
    "activists": "activism",
    "cultural awareness": "culturalawareness",
    "deep dive": "deepdive",
    "eastcoast": "east coast",
    "free form": "freeform",
    "free-form": "freeform",
    "free-jazz": "freejazz jazz",
    "green screen": "",
    "grooves": "groove",
    "guelphs": "guelph",
    "hip hop": "hiphop",
    "hip-hop": "hiphop",
    "interviewing": "interview",
    "latin america": "latinamerica",
    "montreals": "montreal",
    "performances": "performance",
    "r & b": "rhythmandblues",
    "r&b": "rhythmandblues",
    "rarities": "rare",
    "singer songwriters": "singersongwriters",
    "singer-songwriters": "singersongwriters",
    "south africa": "southafrica",
    "south america": "southamerica",
    "south asia": "southasia",
    "south asian": "southasia",
    "southeast asia": "southeastasia",
    "spoken word": "spokenword",
    "spoken-word": "spokenword",
    "students": "student",
    "take action": "activism",
    "the environment": "environmental",
    "westcoast": "west coast",
    "womens": "women",
}

CURATED_STOP_WORDS = """
1 10 11 12 2 20 3 3fm 4 5 50 5fm 6 7 8 85 89 9 93 aim air aired airing airs airwaves am available art artist
artists audio based best better big bought breakfast bring brings broadcast broadcasted
broadcasters broadcasting broadcasts brought ca campus canada canadas celebrating celebration cfru
cfrus city ciut ciuts cjlo cjlos ckut ckuts coast collection collectivelyhosted com come coming concept
connect contact content context covering culture daily day days decades dedicated deep description
dose does downtown dreaming early ears email emphasis en end english episode established expect
dr experience explore face facebook favourite feature featured features featuring fm focus forever
form format forward founded friday fund general generally genre genres global gmail goal going good
figure great guaranteed happen happening hear heard help hes highlights history hits home host hosted
hosts hottest hour hours http https ill include includes including instagram interspersed
introduction involved jason john join journey june just know known kinds la late latest leave left lens let light
like listen listener listeners listening ll longest look love making martin member members merrier
contributions did middle midnight mitchell monday month monthly morning movie music musical near necessary need new
maybe numerous night noon october offer onehour online ones open past people peoples performers place play played playing plays pm
podcast point pot present presented presenting presents prime produced program provides radio really
adjacent rebroadcast recorded region reintroduction related released releases rich right roll room round
reach regular richard running saturday scene school self serving set sets share show showcase showcasing shows song
sonic soon sorts sound soundcloud sounds soundtrack sources special start started states station
stations studio sunday takes taking talent tbd team theme thing things thursday thursdays time turn turned
times today todays topics tracks tuesday tune tunes twitter various ve want waves way wednesday week
weekend weekly weeks welcome weve whats wide working www year years youll youre youve
""".split()

BOILERPLATE = re.compile(
    r"(?ix)"
    r"\b(?:https?://|www\.)[^\s<>]+"
    r"|\b[\w.+-]+@[\w.-]+\.[a-z]{2,}\b"
    r"|\[\s*email\s+protected\s*\]"
    r"|\(\s*(?:re)?airs?\b[^()\n]*\)"
    r"|\b(?:re)?airs?\s+(?:the\s+(?:first|second)\s+of\s+)?every\s+"
    r"(?:other\s+|two\s+)?(?:weeks?|mondays?|tuesdays?|wednesdays?|thursdays?|"
    r"fridays?|saturdays?|sundays?)\b"
    r"|\b\d{1,2}(?::\d{2})?\s*[ap]m\b"
    r"|\b\d{2,4}(?:\.\d+)?\s*(?:am|fm)\b"
    r"|\b(?:cfrus?|cfros?|ciuts?|cjlos?|ckuts?|wmbrs?|wwozs?|tbd)\b"
)
MARKUP = re.compile(r"<(?:/?(?:p|div|li)\b|br\b)[^>]*>|<[^>]+>", re.IGNORECASE)
ALIAS_PATTERN = re.compile(r"\b(?:" + "|".join(map(re.escape, ALIASES)) + r")\b")
TOKEN = re.compile(r"[^\W_]{2,}")
SEGMENT = re.compile(r"[.!?;:\n,()/\[\]–—]+")
HYPHENATED_COMPOUND = re.compile(r"(?<=\w)-(?=\w)")
MONTHS = (
    "january february march april may june july august september october november december "
    "mondays tuesdays wednesdays thursdays fridays saturdays sundays selection"
).split()


def normalized(text):
    text = unicodedata.normalize("NFKD", text.casefold())
    return "".join(char for char in text if not unicodedata.combining(char))


STOP_WORDS = {
    normalized(word).replace("'", "").replace("’", "")
    for word in ENGLISH_STOP_WORDS.union(FRENCH_STOP_WORDS, CURATED_STOP_WORDS, MONTHS)
}
REVIEWED_HYPHENS = re.compile(
    r"\b(" + "|".join(re.escape(phrase.replace(" ", "-")) for phrase in REVIEWED_PHRASES) + r")\b"
)


def description_segments(description):
    text = normalized(unescape(description or ""))
    text = MARKUP.sub(lambda match: "\n" if re.match(r"</?(?:p|div|li|br)\b", match[0]) else "", text)
    text = text.replace("’", "'").replace("‑", "-")
    text = BOILERPLATE.sub("\n", text)
    text = text.replace("'", "")
    text = ALIAS_PATTERN.sub(lambda match: ALIASES[match[0]] or "\n", text)
    text = REVIEWED_HYPHENS.sub(lambda match: match[0].replace("-", " "), text)
    # Preserve legacy tags for other hyphenated words, such as post-rock.
    text = HYPHENATED_COMPOUND.sub("", text)
    for segment in SEGMENT.split(text):
        tokens = re.findall(r"[^\W_]+", segment)
        if tokens:
            yield tokens


def is_tag_word(word):
    return (
        TOKEN.fullmatch(word)
        and len(word) <= MAX_TAG_LENGTH
        and any(char.isalpha() for char in word)
        and word not in STOP_WORDS
    )


def collect_tags(shows, include_suggestions=False):
    """Return occurrence counts, with eligibility based on distinct show IDs."""
    words_by_show = {}
    reviewed_by_show = {}
    phrase_shows = defaultdict(set)
    suggestions = defaultdict(set)

    for show in shows:
        show_id = show["id"]
        segments = list(description_segments(show["desc"]))
        words_by_show[show_id] = segments
        spans = []
        for segment_index, tokens in enumerate(segments):
            for start in range(len(tokens)):
                for size in (2, 3):
                    end = start + size
                    if end > len(tokens):
                        break
                    phrase = " ".join(tokens[start:end])
                    if phrase in REVIEWED_PHRASES:
                        tag = REVIEWED_PHRASES[phrase]
                        spans.append((tag, segment_index, start, end))
                        phrase_shows[tag].add(show_id)
                    elif include_suggestions and (
                        len(phrase) <= MAX_TAG_LENGTH
                        and is_tag_word(tokens[start])
                        and is_tag_word(tokens[end - 1])
                    ):
                        suggestions[phrase].add(show_id)
        reviewed_by_show[show_id] = spans

    counts_by_show = {}
    show_counts = Counter()
    tag_frequencies = Counter()
    for show_id, segments in words_by_show.items():
        covered = set()
        counts = Counter()
        for tag, segment_index, start, end in reviewed_by_show[show_id]:
            if len(phrase_shows[tag]) >= MIN_SHOWS:
                counts[tag] += 1
                covered.update((segment_index, position) for position in range(start, end))
        counts.update(
            token
            for segment_index, tokens in enumerate(segments)
            for index, token in enumerate(tokens)
            if (segment_index, index) not in covered and is_tag_word(token)
        )
        counts_by_show[show_id] = counts
        show_counts.update(counts.keys())
        tag_frequencies.update(counts)

    tags = {tag: tag_frequencies[tag] for tag in sorted(show_counts) if show_counts[tag] >= MIN_SHOWS}
    assignments = {
        (show_id, tag): frequency
        for show_id, counts in counts_by_show.items()
        for tag, frequency in counts.items()
        if tag in tags
    }
    suggestions = {phrase: ids for phrase, ids in suggestions.items() if len(ids) >= MIN_SHOWS}
    return tags, assignments, suggestions


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--preview", action="store_true", help="Print tags and phrase suggestions without writing to MySQL.")
    args = parser.parse_args()

    db = MySQL()
    conn, cursor = db.connect()
    with closing(conn), closing(cursor):
        db.use_compodio_DB(cursor)
        if not args.preview:
            cursor.execute("SELECT GET_LOCK('compodio.show_tags.refresh', 30) AS acquired")
            if cursor.fetchone()["acquired"] != 1:
                raise RuntimeError("Could not acquire the show tag refresh lock")
        conn.start_transaction(readonly=args.preview)
        shows = db.get_show_descriptions(cursor)
        tags, assignments, suggestions = collect_tags(shows, include_suggestions=args.preview)
        summary = {
            "eligible_shows": len(shows),
            "tagged_shows": len({show_id for show_id, _ in assignments}),
            "tags": len(tags),
            "assignments": len(assignments),
        }

        if args.preview:
            names = {show["id"]: f"{show['showName']} [{show['source']}]" for show in shows}
            summary["tag_frequencies"] = tags
            summary["tag_show_counts"] = dict(Counter(tag for _, tag in assignments))
            summary["phrase_suggestions"] = [
                {
                    "phrase": phrase,
                    "show_count": len(ids),
                    "shows": [names[show_id] for show_id in sorted(ids)],
                }
                for phrase, ids in sorted(suggestions.items(), key=lambda item: (-len(item[1]), item[0]))
            ]
        else:
            db.replace_show_tags(cursor, tags, assignments)
            conn.commit()

        print(json.dumps(summary, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
