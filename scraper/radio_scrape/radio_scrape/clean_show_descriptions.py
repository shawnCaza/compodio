"""Preview or apply plain-text cleanup to existing show descriptions."""

import argparse

from .description_format import omit_protected_email_sentences, omit_radiox_email_notice, plain_description
from .scraper_MySQL import MySQL


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apply", action="store_true")
    parser.add_argument("--source", help="Limit cleanup to one station")
    args = parser.parse_args()

    db = MySQL()
    conn, cursor = db.connect()
    try:
        db.use_compodio_DB(cursor)
        conn.start_transaction(readonly=not args.apply)
        query = "SELECT id, source, `desc` FROM shows WHERE `desc` IS NOT NULL"
        params = ()
        if args.source:
            query += " AND source = %s"
            params = (args.source,)
        cursor.execute(query + (" FOR UPDATE" if args.apply else ""), params)
        rows = cursor.fetchall()
        updates = []
        for row in rows:
            clean = plain_description(row["desc"])
            if row["source"] == "kfai":
                clean = omit_protected_email_sentences(clean)
            elif row["source"] == "radiox":
                clean = omit_radiox_email_notice(clean)
            if clean != row["desc"]:
                updates.append((clean, row["id"]))
        if args.apply:
            if updates:
                cursor.executemany("UPDATE shows SET `desc` = %s WHERE id = %s", updates)
            conn.commit()
        print(f"{'Updated' if args.apply else 'Would update'} {len(updates)} of {len(rows)} descriptions")
    except Exception:
        conn.rollback()
        raise
    finally:
        db.close(cursor, conn)


if __name__ == "__main__":
    main()
