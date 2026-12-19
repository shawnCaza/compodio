import unittest
from unittest.mock import Mock, patch

from radio_scrape.radio_scrape.scraper_MySQL import MySQL


class ShowUpsertTests(unittest.TestCase):
    def test_missing_description_does_not_replace_existing_value(self):
        db = MySQL()
        conn, cursor = Mock(), Mock()
        show = dict(showName="Example", source="test", img=None, desc=" <p> </p> ",
                    host=None, internal_link=None, ext_link=None, email=None,
                    duration=0, slug="test-example")
        with patch.object(db, "connect", return_value=(conn, cursor)), patch(
            "radio_scrape.radio_scrape.scraper_MySQL.time.sleep"
        ):
            for empty, normalized in ((None, None), ("", ""), (" \n\t ", ""), (" <p> </p> ", "")):
                with self.subTest(empty=empty):
                    show["desc"] = empty
                    db.insert_show(show)
                    query, values = cursor.execute.call_args.args
                    self.assertIn("`desc` = COALESCE(NULLIF(TRIM(new.`desc`), ''), shows.`desc`)", query)
                    self.assertEqual(values[3], normalized)
            show["desc"] = "<p>Updated description.</p>"
            db.insert_show(show)
            self.assertEqual(cursor.execute.call_args.args[1][3], "Updated description.")
            self.assertNotIn("ai_desc", query)
