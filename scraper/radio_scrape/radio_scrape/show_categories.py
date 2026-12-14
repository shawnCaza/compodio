"""Approved Browse categories. Run with preview, refresh or review."""

import argparse
from collections import Counter, defaultdict
from contextlib import closing
from html import unescape
import json
import logging
from pathlib import Path
import re
import unicodedata

from .description_cleanup import BOILERPLATE, MARKUP

MIN_SHOWS = 3
DICTIONARY = Path(__file__).with_suffix(".json")
BOUNDARY = re.compile(r"[.!?;:\n,()/\[\]–—]+")
EMBEDDED = re.compile(r"<(style|script|form)\b[^>]*>.*?</\1\s*>|<!--.*?-->", re.I | re.S)
CONTACT = re.compile(
    r"(?<!\w)@[\w.]+|\b(?:[\w-]+\.)+(?:com|org|net|ca|edu|fm|radio|de|uk)\b\S*"
    r"|(?<!\w)(?:\+?1[-. ]?)?\(?\d{3}\)?[-. ]\d{3}[-. ]\d{4}\b"
)


def fold(text):
    text = unicodedata.normalize("NFKD", text.casefold())
    return "".join(c for c in text if not unicodedata.combining(c))


def tokens(text):
    text = fold(text).replace("’", "'")
    text = re.sub(r"\b('?[0-9]{2,4})'s\b", r"\1s", text)
    text = re.sub(r"(?<=\w)'s\b", "", text)
    return tuple(re.findall(r"[^\W_]+", text.replace("'", "").replace("&", " and ")))


def segments(show, lookup):
    text = unescape(show["desc"] or "")
    text = EMBEDDED.sub("\n", text)
    text = MARKUP.sub(lambda m: "\n" if re.match(r"</?(p|div|li|br)\b", m[0], re.I) else "", text)
    text = CONTACT.sub("\n", BOILERPLATE.sub("\n", text))
    source = show.get("source")
    if source:
        text = re.sub(r"\b" + re.escape(source) + r"\b", "\n", text, flags=re.I)

    # Join compounds only when the closed spelling itself was approved.
    def compound(match):
        joined = re.sub(r"[-‐‑]", "", match[0])
        return joined if tokens(joined) in lookup else match[0]

    for part in BOUNDARY.split(text):
        words = tokens(re.sub(r"\b[^\W_]+(?:[-‐‑][^\W_]+)+\b", compound, part))
        if words:
            yield words


def vocabulary(groups):
    """Map normalized preferred labels and explicit variants to one display name."""
    lookup = {}
    for name, aliases in groups:
        if not isinstance(aliases, list):
            raise ValueError(f"Expected an alias list for {name}")
        for term in [name, *aliases]:
            if (not isinstance(term, str) or not 1 <= len(term) <= 50
                    or term.strip() != term or not term.isprintable()
                    or not re.fullmatch(r"[\w &-]+", term) or not tokens(term)):
                raise ValueError(f"Invalid category term {term!r}")
            key = tokens(term)
            if key in lookup:
                raise ValueError(f"Duplicate category term {term!r} in {name} and {lookup[key]}")
            lookup[key] = name
    if not lookup:
        raise ValueError("Empty category dictionary")
    return lookup


def load_vocabulary():
    return json.loads(DICTIONARY.read_text(encoding="utf-8"), object_pairs_hook=vocabulary)


def matches(shows, lookup):
    sizes = sorted({len(key) for key in lookup}, reverse=True)
    spans = []
    for show in shows:
        for index, words in enumerate(segments(show, lookup)):
            for size in sizes:
                for i in range(len(words) - size + 1):
                    name = lookup.get(words[i:i + size])
                    if name:
                        spans.append((size, show["id"], index, i, name))
    # Longest phrase wins, then leftmost. Never bridge punctuation or markup.
    return sorted(spans, key=lambda row: (-row[0], *row[1:]))


def categorize(shows, lookup):
    spans = matches(shows, lookup)
    support = defaultdict(set)
    for _, sid, _, _, name in spans:
        support[name].add(sid)
    eligible = {name for name, ids in support.items() if len(ids) >= MIN_SHOWS}
    while True:
        covered = defaultdict(set)
        assignments = Counter()
        for size, sid, segment, start, name in spans:
            if name not in eligible:
                continue
            used = covered[sid, segment]
            positions = range(start, start + size)
            if used.isdisjoint(positions):
                used.update(positions)
                assignments[sid, name] += 1
        counts = Counter(name for _, name in assignments)
        # A longer match may have consumed some of a shorter category's support.
        # Release its spans and repeat until every visible category qualifies.
        failed = {name for name in eligible if counts[name] < MIN_SHOWS}
        if not failed:
            break
        longest = max(len(key) for key, name in lookup.items() if name in failed)
        eligible -= {name for key, name in lookup.items() if name in failed and len(key) == longest}
    frequencies = Counter()
    for (_, name), count in assignments.items():
        frequencies[name] += count
    return frequencies, assignments


def consolidate(cursor, lookup, published):
    """Prefer the existing display ID, then a spelling variant, then the oldest alias."""
    cursor.execute("SELECT id, tag FROM all_tags ORDER BY id")
    groups = defaultdict(list)
    for row in cursor.fetchall():
        name = lookup.get(tokens(row["tag"]))
        if name in published:
            groups[name].append(row)
    for name, rows in groups.items():
        keep = min(rows, key=lambda r: (r["tag"] != name, tokens(r["tag"]) != tokens(name), r["id"]))
        if keep["tag"] != name:
            cursor.execute("UPDATE all_tags SET tag = %s WHERE id = %s", (name, keep["id"]))
        for row in rows:
            if row != keep:
                cursor.execute("UPDATE tag_searches SET tag_id = %s WHERE tag_id = %s",
                               (keep["id"], row["id"]))


def verify(cursor, frequencies, assignments):
    cursor.execute("SELECT id, tag, freq FROM all_tags")
    rows = cursor.fetchall()
    names = {row["id"]: row["tag"] for row in rows}
    cursor.execute("SELECT show_id, tag_id, frequency FROM show_tags")
    links = cursor.fetchall()
    stored = {(r["show_id"], names.get(r["tag_id"])): r["frequency"] for r in links}
    if (len(rows) != len(frequencies) or len(links) != len(assignments)
            or {r["tag"]: r["freq"] for r in rows} != frequencies or stored != assignments):
        raise RuntimeError("Stored categories differ from calculated assignments")


def run(command):
    from .scraper_MySQL import MySQL

    lookup = load_vocabulary()
    db = MySQL()
    conn, cursor = db.connect()
    with closing(conn), closing(cursor):
        db.use_compodio_DB(cursor)
        write = command == "refresh"
        if write:
            cursor.execute("SELECT GET_LOCK('compodio.show_tags.refresh', 30) AS acquired")
            if cursor.fetchone()["acquired"] != 1:
                raise RuntimeError("Could not acquire the category refresh lock")
        # Closing this dedicated connection also releases its named lock.
        conn.start_transaction(readonly=not write)
        try:
            shows = db.get_show_descriptions(cursor)
            if command == "review":
                from .category_review import suggestions
                return suggestions(shows, lookup)
            frequencies, assignments = categorize(shows, lookup)
            tagged_ids = {sid for sid, _ in assignments}
            tagged = len(tagged_ids)
            summary = dict(eligible_shows=len(shows), categorized=tagged,
                           uncategorized=len(shows) - tagged, published=len(frequencies),
                           below_threshold=len(set(lookup.values())) - len(frequencies),
                           assignments=len(assignments))
            if write:
                consolidate(cursor, lookup, frequencies)
                db.replace_show_tags(cursor, frequencies, assignments)
                verify(cursor, frequencies, assignments)
                conn.commit()
            else:
                summary["show_counts"] = dict(sorted(Counter(n for _, n in assignments).items()))
                summary["unpublished"] = sorted(set(lookup.values()) - frequencies.keys())
                summary["uncategorized_shows"] = [
                    [s["id"], s["showName"], s["source"]] for s in shows
                    if s["id"] not in tagged_ids
                ]
            return summary
        except Exception:
            conn.rollback()
            raise


def refresh():
    logging.getLogger(__name__).info("Browse categories refreshed: %s", run("refresh"))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=["preview", "refresh", "review"])
    print(json.dumps(run(parser.parse_args().command), indent=2, ensure_ascii=False))
