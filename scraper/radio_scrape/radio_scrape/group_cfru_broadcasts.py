"""Preview or move CFRU live broadcasts into a shared feed."""
import argparse

from radio_scrape.radio_scrape.cfru_live import BROADCAST_NAME, BROADCAST_SLUG, is_live_broadcast
from radio_scrape.radio_scrape.scraper_MySQL import MySQL


def main():
    parser = argparse.ArgumentParser(description=__doc__)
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
        cursor.execute("SELECT id, showName, canonical_show_id FROM shows WHERE source = 'cfru'")
        shows = cursor.fetchall()
        targets = [s for s in shows if s['showName'] == BROADCAST_NAME]
        if len(targets) > 1:
            raise RuntimeError('Multiple broadcast feeds found')
        target_id = targets[0]['id'] if targets else None
        aliases = [s for s in shows if is_live_broadcast(s['showName'])]
        if any(s['canonical_show_id'] not in (None, target_id) for s in aliases):
            raise RuntimeError('An alias already points to another show')
        ids = [s['id'] for s in aliases] + ([target_id] if target_id else [])
        episodes = []
        if ids:
            cursor.execute('SELECT id, show_id, ep_date, mp3 FROM episodes WHERE show_id IN (' + ','.join(['%s'] * len(ids)) + ')', ids)
            episodes = cursor.fetchall()
        # Keep duplicate rows on their original aliases so existing IDs and metadata survive.
        dates = {}
        urls = {}
        moves = []
        duplicates = []
        episodes.sort(key=lambda e: (e['show_id'] != target_id, e['id']))
        for episode in episodes:
            by_date = dates.get(episode['ep_date']) if episode['ep_date'] is not None else None
            by_url = urls.get(episode['mp3']) if episode['mp3'] else None
            if by_date or by_url:
                existing = by_date or by_url
                if existing['ep_date'] != episode['ep_date'] or existing['mp3'] != episode['mp3']:
                    raise RuntimeError(f"Conflicting recording {episode['id']} at {episode['ep_date']}")
                duplicates.append(episode)
                continue
            if episode['ep_date'] is not None:
                dates[episode['ep_date']] = episode
            if episode['mp3']:
                urls[episode['mp3']] = episode
            if episode['show_id'] != target_id:
                moves.append(episode)
        print(f"Keeping {len(duplicates)} duplicate recording rows on their original shows")
        for show in aliases:
            print(f"{show['id']} {show['showName']}: {sum(e['show_id'] == show['id'] for e in moves)} recordings")
        print(f"{'Moving' if args.apply else 'Would move'} {len(moves)} recordings to {BROADCAST_SLUG}")
        if args.apply:
            if target_id is None:
                cursor.execute("INSERT INTO shows (showName, source, slug, host, duration, internal_link, `desc`) VALUES (%s, 'cfru', %s, 'CFRU', 3600, %s, %s)", (BROADCAST_NAME, BROADCAST_SLUG, 'https://www.cfru.ca/', 'Live broadcasts from CFRU at events and around Guelph.'))
                target_id = cursor.lastrowid
            cursor.executemany('UPDATE shows SET canonical_show_id = %s WHERE id = %s', [(target_id, s['id']) for s in aliases])
            cursor.executemany('UPDATE episodes SET original_show_id = show_id, show_id = %s WHERE id = %s', [(target_id, e['id']) for e in moves])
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
