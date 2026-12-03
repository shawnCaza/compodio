"""Move existing WWOZ edition episodes into their shared feeds."""

import argparse

from slugify import slugify

from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.wwoz_series import SOURCE, series_edition, series_show


def group_editions(cursor, apply, series_name=None):
    cursor.execute("SELECT id, showName, internal_link, canonical_show_id FROM shows WHERE source = %s", (SOURCE,))
    shows = cursor.fetchall()
    by_name = {show["showName"]: show["id"] for show in shows}
    by_edition = {
        show["id"]: edition
        for show in shows
        if (edition := series_edition(show["internal_link"])) is not None
        and (series_name is None or edition[0].name == series_name)
    }
    for show in shows:
        if show["id"] in by_edition and show["canonical_show_id"] is not None:
            series, _ = by_edition[show["id"]]
            if show["canonical_show_id"] != by_name.get(series.name):
                raise RuntimeError(f"{show['showName']} already points to a different show.")
    cursor.execute(
        """SELECT episodes.id, episodes.show_id, episodes.ep_date
           FROM episodes JOIN shows ON shows.id = episodes.show_id
           WHERE shows.source = %s""",
        (SOURCE,),
    )
    episodes = cursor.fetchall()
    canonical_ids = {by_name.get(series.name): series for series, _ in by_edition.values()}
    dates = {
        (canonical_ids[ep["show_id"]], ep["ep_date"])
        for ep in episodes
        if ep["show_id"] in canonical_ids
    }
    moves = []
    for ep in episodes:
        edition = by_edition.get(ep["show_id"])
        if edition is None:
            continue
        series, host = edition
        date_key = (series, ep["ep_date"])
        if date_key in dates:
            raise RuntimeError(f"Multiple recordings for {series.name} on {ep['ep_date']}. Review before migrating.")
        dates.add(date_key)
        moves.append((ep["id"], series, host))

    if apply:
        for series in dict.fromkeys(series for _, series, _ in moves):
            if series.name not in by_name:
                show = series_show(series)
                cursor.execute(
                    """INSERT INTO shows (showName, source, `desc`, host, internal_link, duration, slug)
                       VALUES (%s, %s, %s, %s, %s, %s, %s)""",
                    (
                        show["showName"], show["source"], show["desc"], show["host"],
                        show["internal_link"], show["duration"], slugify(f"{SOURCE}-{series.name}"),
                    ),
                )
                by_name[series.name] = cursor.lastrowid
        aliases = [
            (by_name[series.name], show_id)
            for show_id, (series, _) in by_edition.items()
            if series.name in by_name
        ]
        if aliases:
            cursor.executemany("UPDATE shows SET canonical_show_id = %s WHERE id = %s", aliases)
        if moves:
            cursor.executemany(
                """UPDATE episodes SET original_show_id = COALESCE(original_show_id, show_id),
                   show_id = %s, broadcast_host = %s WHERE id = %s""",
                [(by_name[series.name], host, ep_id) for ep_id, series, host in moves],
            )

    return len(moves), len({series for _, series, _ in moves})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--series", help="Only migrate editions of this shared show.")
    parser.add_argument("--apply", action="store_true", help="Add the episode host column and move existing WWOZ episodes.")
    args = parser.parse_args()

    db = MySQL()
    connection, cursor = db.connect()
    try:
        db.use_compodio_DB(cursor)
        if args.apply:
            cursor.execute("SELECT GET_LOCK('community-podcast-show-scrape', 0) AS acquired")
            if cursor.fetchone()["acquired"] != 1:
                raise RuntimeError("A station scrape or migration is running.")
            cursor.execute("SHOW COLUMNS FROM episodes LIKE 'broadcast_host'")
            if cursor.fetchone() is None:
                cursor.execute("ALTER TABLE episodes ADD COLUMN broadcast_host VARCHAR(150) DEFAULT NULL")
        episodes, series = group_editions(cursor, args.apply, args.series)
        if args.apply:
            connection.commit()
        action = "Moved" if args.apply else "Would move"
        print(f"{action} {episodes} WWOZ episodes into {series} shared feeds.")
    finally:
        db.close(cursor, connection)


if __name__ == "__main__":
    main()
