"""Read-only suggestions. Never imported by the automatic refresh."""

from collections import defaultdict
from pathlib import Path

from .show_categories import segments, tokens


def suggestions(shows, lookup):
    blocked = {tokens(line) for line in Path(__file__).with_name(
        "category_review_exclusions.txt").read_text(encoding="utf-8").splitlines()}
    ignored = set("""
        rinse across around been between into most well depuis tous entre about after also and are avec aux based before brings can come dans des die
        each every featuring for from has have her his its join les mit more music
        musical new our out play radio show some songs than that the their them they
        this through time und une via was week what when where which who will with you your
    """.split())
    # Explicit spelling and inflection hypotheses only. No effect on matching.
    variants = defaultdict(set)
    for key, name in lookup.items():
        if len(key) > 1:
            variants[("".join(key),)].add(name)
        if len(key) == 3 and key[1] == "and":
            variants[(key[0], "n", key[2])].add(name)
            variants[(key[0][0], "and", key[2][0])].add(name)
        word = key[-1]
        if len(word) >= 4:
            forms = {word + "s", word + "es", word.rstrip("e") + "ing", word + "ed"}
            if word.endswith("s") and len(word) >= 5 and word.isalpha():
                forms.add(word[:-1])
            if word.endswith("y"):
                forms.add(word[:-1] + "ies")
            for form in forms:
                variants[key[:-1] + (form,)].add(name)
    found = defaultdict(dict)
    for show in shows:
        for words in segments(show, lookup):
            for i in range(len(words)):
                for size in range(1, min(3, len(words) - i) + 1):
                    term = words[i:i + size]
                    if term in lookup or term in blocked or not any(w.isalpha() for w in term):
                        continue
                    proposals = set(variants.get(term, ()))
                    if size > 1:
                        closed = ("".join(term),)
                        if closed in lookup and all(len(w) >= 3 for w in term):
                            proposals.add(lookup[closed])
                        if proposals:
                            bases = []
                        else:
                            bases = [(term[1:], term[0]), (term[:-1], term[-1])]
                        for base, extra in bases:
                            if (base in lookup and len(extra) >= 4 and extra.isalpha()
                                    and extra not in ignored and (extra,) not in blocked
                                    and (extra,) not in lookup):
                                proposals.add(lookup[base])
                    for category in proposals:
                        found[category, " ".join(term)][show["id"]] = {
                            "show": show["showName"], "source": show["source"],
                            "excerpt": " ".join(words[max(0, i-6):i+size+6]),
                        }
    return sorted(
        (dict(category=name, candidate=term, show_count=len(rows),
              examples=list(rows.values())[:3])
         for (name, term), rows in found.items() if len(rows) >= 2),
        key=lambda row: (-row["show_count"], row["category"], row["candidate"]),
    )
