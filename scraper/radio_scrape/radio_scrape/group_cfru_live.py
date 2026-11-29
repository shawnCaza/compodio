"""Preview or migrate CFRU live performance recordings."""
import argparse
from collections import Counter

from radio_scrape.radio_scrape.cfru_live import CANONICAL_NAME, CANONICAL_SLUG, is_live_performance, prepare_schema
from radio_scrape.radio_scrape.scraper_MySQL import MySQL


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--prepare-schema', action='store_true')
    parser.add_argument('--apply', action='store_true')
    args = parser.parse_args()
    db = MySQL()
    conn, cursor = db.connect()
    locked = False
    try:
        cursor.execute("SELECT GET_LOCK('community-podcast-show-scrape', 0) AS acquired")
        locked = cursor.fetchone()['acquired'] == 1
        if not locked:
            raise RuntimeError('A station scrape or migration is running')
        if args.prepare_schema:
            prepare_schema(cursor)
            conn.commit()
        cursor.execute("SELECT id, showName, slug, canonical_show_id FROM shows WHERE source = 'cfru'")
        shows = cursor.fetchall()
        targets = [s for s in shows if s['showName'] == CANONICAL_NAME]
        if len(targets) != 1:
            raise RuntimeError('Expected one CFRU Live! show')
        target = targets[0]
        aliases = [s for s in shows if is_live_performance(s['showName'])]
        if any(s['canonical_show_id'] not in (None, target['id']) for s in aliases):
            raise RuntimeError('An alias already points to another show')
        ids = [s['id'] for s in aliases] + [target['id']]
        cursor.execute('SELECT id, show_id, ep_date, mp3 FROM episodes WHERE show_id IN (' + ','.join(['%s'] * len(ids)) + ')', ids)
        episodes = cursor.fetchall()
        for field in ('ep_date', 'mp3'):
            duplicates = [value for value, count in Counter(e[field] for e in episodes if e[field] is not None).items() if count > 1]
            if duplicates:
                raise RuntimeError(f'Duplicate {field}: {duplicates}')
        moves = [e for e in episodes if e['show_id'] != target['id']]
        for show in aliases:
            print(f"{show['id']} {show['showName']}: {sum(e['show_id'] == show['id'] for e in moves)} recordings")
        print(f"{'Moving' if args.apply else 'Would move'} {len(moves)} recordings to {CANONICAL_SLUG}")
        if args.apply:
            cursor.executemany('UPDATE shows SET canonical_show_id = %s WHERE id = %s', [(target['id'], s['id']) for s in aliases])
            cursor.executemany('UPDATE episodes SET original_show_id = show_id, show_id = %s WHERE id = %s', [(target['id'], e['id']) for e in moves])
            conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        if locked:
            cursor.execute("SELECT RELEASE_LOCK('community-podcast-show-scrape')")
            cursor.fetchone()
        db.close(cursor, conn)


if __name__ == '__main__':
    main()
