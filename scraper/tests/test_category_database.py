"""Opt in with CATEGORY_DB_TEST=1. Temporary tables shadow all production tables."""
import os
import unittest

from radio_scrape.radio_scrape.show_categories import categorize, consolidate, load_vocabulary, verify


@unittest.skipUnless(os.getenv("CATEGORY_DB_TEST") == "1", "requires MySQL")
class CategoryDatabaseTests(unittest.TestCase):
    def test_refresh_lifecycle(self):
        from radio_scrape.radio_scrape.scraper_MySQL import MySQL
        db = MySQL()
        conn, cursor = db.connect()
        self.addCleanup(db.close, cursor, conn)
        db.use_compodio_DB(cursor)
        cursor.execute("CREATE TEMPORARY TABLE shows (id INT, showName TEXT, source TEXT, "
                       "`desc` TEXT, canonical_show_id INT)")
        cursor.execute("CREATE TEMPORARY TABLE episodes (show_id INT)")
        for table in ("all_tags", "show_tags"):
            cursor.execute(f"SHOW CREATE TABLE {table}")
            ddl = cursor.fetchone()["Create Table"]
            cursor.execute(ddl.replace("CREATE TABLE", "CREATE TEMPORARY TABLE", 1))
        cursor.execute("CREATE TEMPORARY TABLE tag_searches (tag_id INT)")
        cursor.execute("INSERT INTO all_tags (id, tag, freq) VALUES (1,'hiphop',1),(2,'rap',1),(3,'dj',1)")
        cursor.execute("INSERT INTO tag_searches VALUES (1),(2)")
        cursor.execute("""INSERT INTO shows VALUES
            (1,'A [ARCHIVED]','x','hip hop DJ',NULL),(2,'B','x','rap DJ',NULL),
            (3,'C','x','hiphop DJ',NULL),(4,'alias','x','rap DJ',1)""")
        cursor.execute("INSERT INTO episodes VALUES (1),(1),(2),(4)")
        lookup = load_vocabulary()

        def reconcile():
            tags, links = categorize(db.get_show_descriptions(cursor), lookup)
            consolidate(cursor, lookup, tags)
            db.replace_show_tags(cursor, tags, links)
            verify(cursor, tags, links)
            return links

        self.assertFalse(categorize(db.get_show_descriptions(cursor), lookup)[1])
        cursor.execute("INSERT INTO episodes VALUES (3)")
        self.assertEqual(len(reconcile()), 6)
        cursor.execute("SELECT id, tag FROM all_tags ORDER BY id")
        self.assertEqual(cursor.fetchall(), [{"id": 1, "tag": "hip hop"}, {"id": 3, "tag": "DJ"}])
        cursor.execute("SELECT tag_id FROM tag_searches")
        self.assertEqual(cursor.fetchall(), [{"tag_id": 1}] * 2)
        cursor.execute("UPDATE shows SET `desc` = 'DJ' WHERE id=2")
        self.assertEqual(len(reconcile()), 3)
        cursor.execute("DELETE FROM episodes WHERE show_id=3")
        self.assertFalse(reconcile())
