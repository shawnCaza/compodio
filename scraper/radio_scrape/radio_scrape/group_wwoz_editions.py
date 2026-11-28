"""Move existing WWOZ edition episodes into their shared feeds."""

import argparse

from slugify import slugify

from radio_scrape.radio_scrape.scraper_MySQL import MySQL
from radio_scrape.radio_scrape.wwoz_series import SOURCE, series_edition, series_show


def group_editions(cursor, apply):
    cursor.execute("SELECT id, showName, internal_link FROM shows WHERE source = %s", (SOURCE,))
    shows = cursor.fetchall()
    by_name = {show["showName"]: show["id"] for show in shows}
    by_edition = {
        show["id"]: edition
        for show in shows
        if (edition := series_edition(show["internal_link"])) is not None
    }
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
        if moves:
            cursor.executemany(
                "UPDATE episodes SET show_id = %s, broadcast_host = %s WHERE id = %s",
                [(by_name[series.name], host, ep_id) for ep_id, series, host in moves],
            )

    return len(moves), len({series for _, series, _ in moves})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apply", action="store_true", help="Add the episode host column and move existing WWOZ episodes.")
    args = parser.parse_args()

    db = MySQL()
    connection, cursor = db.connect()
    try:
        db.use_compodio_DB(cursor)
        if args.apply:
            cursor.execute("SHOW COLUMNS FROM episodes LIKE 'broadcast_host'")
            if cursor.fetchone() is None:
                cursor.execute("ALTER TABLE episodes ADD COLUMN broadcast_host VARCHAR(150) DEFAULT NULL")
        episodes, series = group_editions(cursor, args.apply)
        if args.apply:
            connection.commit()
        action = "Moved" if args.apply else "Would move"
        print(f"{action} {episodes} WWOZ episodes into {series} shared feeds.")
    finally:
        db.close(cursor, connection)


if __name__ == "__main__":
    main()
