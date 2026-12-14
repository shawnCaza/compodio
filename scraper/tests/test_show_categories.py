import unittest
from types import SimpleNamespace
from unittest.mock import patch

from radio_scrape.radio_scrape.category_review import suggestions
from radio_scrape.radio_scrape.show_categories import categorize, load_vocabulary, vocabulary


def shows(*descriptions):
    return [dict(id=i, desc=d, source="cjlo", showName=f"Show {i}")
            for i, d in enumerate(descriptions)]


class CategoryTests(unittest.TestCase):
    def setUp(self):
        self.lookup = load_vocabulary()

    def test_vocabulary(self):
        self.assertEqual(len(set(self.lookup.values())), 423)
        for bad in [[("DJ", ["dj"])], [("rap", []), ("hip hop", ["Rap"])],
                    [("x", []), ("x", [])], [("", [])], [("a" * 51, [])], [("a", "b")]]:
            with self.assertRaises(ValueError):
                vocabulary(bad)

    def test_merged_variants_and_frequency(self):
        tags, links = categorize(shows("rap rap", "HIP-HOP", "hiphop"), self.lookup)
        self.assertEqual(tags, {"hip hop": 4})
        self.assertEqual(links[0, "hip hop"], 2)
        self.assertFalse(categorize(shows("rap rap rap", "hiphop"), self.lookup)[0])

    def test_threshold_in_both_directions(self):
        rows = shows("Free jazz", "free-jazz", "jazz", "jazz", "jazz")
        self.assertEqual(categorize(rows, self.lookup)[0], {"jazz": 5})
        rows[2]["desc"] = "free jazz and jazz"
        tags, links = categorize(rows, self.lookup)
        self.assertEqual(tags, {"free jazz": 3, "jazz": 3})
        self.assertNotIn((0, "jazz"), links)
        rows[2]["desc"] = None
        self.assertEqual(categorize(rows, self.lookup)[0], {"jazz": 4})

    def test_whole_words_languages_and_cleanup(self):
        desc = ("Jazzed DJing CJLO 90’s non-profit, hip‑hop. Local, news. "
                "groovy obscure relaxed. <b>Électronique</b> &amp; electronic. "
                "https://jazz.ca rock@example.org @metal (Airs every Friday jazz) "
                "varied question innovative Indian")
        tags, _ = categorize(shows(*([desc] * 3)), self.lookup)
        self.assertEqual(set(tags), {"DJ", "1990s", "nonprofit", "hip hop", "news",
                                     "groove", "rare", "relax", "électronique", "electronic"})

    def test_skip_newsletter_and_style_contents(self):
        text = ("<style>#mc_embed_signup{font-family: Arial}</style>"
                "<form>DJ</form><script>rock</script><!-- groove --> variety")
        self.assertEqual(categorize(shows(text, text, text), self.lookup)[0], {"variety": 3})

    def test_approved_suggestions_and_exclusions(self):
        rows = shows("grooves r&b dancing", "grooves r&b blue", "grooves r&b countries")
        self.assertEqual(categorize(rows, self.lookup)[0], {"groove": 3, "rhythm and blues": 3})
        for term in ("countries", "dancing", "blue", "relaxed policy", "dj ember",
                     "dj squared", "british columbia", "daddy nature"):
            self.assertNotIn(tuple(term.split()), self.lookup)
        self.assertEqual(self.lookup["guest", "dj"], "DJ")
        self.assertEqual(self.lookup["alias", "dj"], "DJ")

    def test_review_only(self):
        lookup = vocabulary([("groove", []), ("blues", [])])
        rows = shows(*(["grooves blue"] * 3))
        self.assertFalse(categorize(rows, lookup)[0])
        result = suggestions(rows, lookup)
        self.assertEqual([(r["candidate"], r["category"], r["show_count"]) for r in result],
                         [("grooves", "groove", 3)])

    def test_standalone_and_deferred_refresh(self):
        from radio_scrape.radio_scrape.pipelines import SaveEpisode, SaveShow
        with patch("radio_scrape.radio_scrape.show_categories.refresh") as refresh:
            for pipeline in (SaveEpisode(), SaveShow()):
                for deferred in (True, False):
                    spider = SimpleNamespace(settings=SimpleNamespace(getbool=lambda key: deferred))
                    pipeline.close_spider(spider)
            self.assertEqual(refresh.call_count, 2)
