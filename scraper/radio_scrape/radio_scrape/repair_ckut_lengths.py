import argparse
import time

from radio_scrape.radio_scrape.ckut_audio import EPISODE_DELAY, archive_filename, ready_audio_size
from radio_scrape.radio_scrape.scraper_MySQL import MySQL


PILOT_SHOWS = ("ckut-the-montreal-sessions", "ckut-international-radio-report")


def missing_lengths(database, shows, after_id, limit):
    conn, cursor = database.connect()
    try:
        database.use_compodio_DB(cursor)
        show_filter = ""
        if shows:
            placeholders = ", ".join(["%s"] * len(shows))
            show_filter = f"AND shows.slug IN ({placeholders})"
        cursor.execute(
            f"""WITH feed_episodes AS (
                    SELECT episodes.id, episodes.mp3, episodes.file_size,
                           ROW_NUMBER() OVER (PARTITION BY episodes.show_id ORDER BY episodes.ep_date DESC) AS feed_rank
                    FROM episodes JOIN shows ON shows.id = episodes.show_id
                    WHERE shows.source = 'ckut' {show_filter}
                )
                SELECT id, mp3 FROM feed_episodes
                WHERE feed_rank <= 100 AND (file_size IS NULL OR file_size <= 0) AND id > %s
                ORDER BY id LIMIT %s""",
            (*shows, after_id, limit),
        )
        return cursor.fetchall()
    finally:
        database.close(cursor, conn)


def main():
    parser = argparse.ArgumentParser(description="Repair missing MP3 lengths in CKUT feeds.")
    scope = parser.add_mutually_exclusive_group()
    scope.add_argument("--show", action="append", help="CKUT show slug. Defaults to the two pilot shows.")
    scope.add_argument("--all", action="store_true", help="Consider every CKUT show.")
    parser.add_argument("--limit", type=int, default=25, help="Maximum number of episodes to check per run.")
    parser.add_argument("--after-id", type=int, default=0, help="Continue after this episode ID.")
    parser.add_argument("--apply", action="store_true", help="Probe CKUT and save verified lengths.")
    args = parser.parse_args()
    if args.limit < 1 or args.after_id < 0:
        parser.error("--limit must be positive and --after-id must be nonnegative")

    database = MySQL()
    episodes = missing_lengths(database, [] if args.all else args.show or PILOT_SHOWS, args.after_id, args.limit)
    if not episodes:
        print("No matching CKUT enclosures need length repair.")
        return

    print(f"Selected {len(episodes)} episodes through ID {episodes[-1]['id']}.", flush=True)
    if not args.apply:
        return

    updates = []
    for episode in episodes:
        filename = archive_filename(episode["mp3"])
        if filename is not None:
            size = ready_audio_size(filename)
            time.sleep(EPISODE_DELAY)
            if size is not None:
                updates.append((size, episode["id"], episode["mp3"]))
                continue
        print(f"Could not verify length for episode {episode['id']}.", flush=True)

    if updates:
        conn, cursor = database.connect()
        try:
            database.use_compodio_DB(cursor)
            cursor.executemany(
                """UPDATE episodes JOIN shows ON shows.id = episodes.show_id
                   SET episodes.file_size = %s
                   WHERE episodes.id = %s AND episodes.mp3 = %s AND shows.source = 'ckut'
                     AND (episodes.file_size IS NULL OR episodes.file_size <= 0)""",
                updates,
            )
            conn.commit()
            print(f"Updated {cursor.rowcount} episode lengths.")
        finally:
            database.close(cursor, conn)


if __name__ == "__main__":
    main()
