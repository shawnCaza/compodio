import unittest

from radio_scrape.radio_scrape.show_keywords import collect_tags


def tagged(descriptions, preview=False):
    shows = [{"id": show_id, "desc": desc} for show_id, desc in enumerate(descriptions, 1)]
    return collect_tags(shows, include_suggestions=preview)


class ShowKeywordsTests(unittest.TestCase):
    def test_reviewed_phrases_take_precedence_over_their_words(self):
        tags, assignments, _ = tagged([
            "Current affairs. Current affairs. Current releases.",
            "Current affairs. Current releases.",
            "Current affairs.",
            "Current releases.",
            "Public policy. Public policy. Public policy.",
        ])
        self.assertEqual(tags["current affairs"], 4)
        self.assertEqual(assignments[1, "current affairs"], 2)
        self.assertEqual(assignments[1, "current"], 1)
        self.assertNotIn((3, "current"), assignments)
        self.assertNotIn("affairs", tags)
        self.assertNotIn("public policy", tags)

    def test_reviewed_variants_share_a_tag(self):
        tags, _, _ = tagged([
            "A hidden gem. Old-school.",
            "Hidden gems. Old school.",
            "Hidden gems. Old school.",
        ])
        self.assertEqual(tags, {"hidden gems": 3, "old school": 3})

    def test_cross_genre_and_cross_section_are_reviewed_phrases(self):
        tags, assignments, _ = tagged([
            "Cross-genre programming and cross section coverage.",
            "Cross genre programming and cross-section coverage.",
            "Cross genre programs and cross section stories.",
        ])
        self.assertEqual(tags["cross genre"], 3)
        self.assertEqual(tags["cross section"], 3)
        self.assertNotIn("cross", tags)
        self.assertEqual(assignments[1, "cross genre"], 1)

    def test_coastal_phrases_qualify_separately_without_a_bare_coast_tag(self):
        descriptions = [
            "East Coast and West Coast.",
            "East-Coast and West-Coast.",
            "EastCoast and WestCoast.",
        ]
        tags, _, _ = tagged(descriptions)
        self.assertEqual(tags, {"east coast": 3, "west coast": 3})
        tags, _, _ = tagged([*descriptions[:2], "Coast."])
        self.assertEqual(tags, {})

    def test_cleans_boilerplate_at_word_boundaries_and_keeps_variety(self):
        tags, _, _ = tagged([
            "<p>(Airs the first of every two weeks) Mayan variety.</p> "
            "CJLO 1690am. TBD. Email radio@domain.test, https://example.com/path. "
            "Genres, various, latest, offer, Hip-Hop."
        ] * 3)
        self.assertEqual(tags, {"hiphop": 3, "mayan": 3, "variety": 3})

    def test_discovers_phrases_for_review_without_publishing_them(self):
        descriptions = [
            "Mystery jazz archives. Mystery jazz archives. Ghost stories.",
            "Mystery jazz archives. Ghost stories.",
            "Mystery jazz archives. Ghost. Stories.",
        ]
        tags, assignments, suggestions = tagged(descriptions, preview=True)
        self.assertEqual(suggestions["mystery jazz archives"], {1, 2, 3})
        self.assertNotIn("mystery jazz archives", tags)
        self.assertNotIn("ghost stories", suggestions)
        self.assertEqual(tagged(descriptions), (tags, assignments, {}))
