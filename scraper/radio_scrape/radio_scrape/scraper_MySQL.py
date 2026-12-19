import json
import logging
import os
import time
from dataclasses import asdict
from datetime import datetime, timedelta, timezone
from pathlib import Path
from zoneinfo import ZoneInfo

import mysql.connector as mysql
from dotenv import dotenv_values

from radio_scrape.radio_scrape.description_format import plain_description


RECENT_PODCAST_EPISODE = """
    EXISTS (
        SELECT 1 FROM episodes
        WHERE episodes.show_id = shows.id AND episodes.ep_date BETWEEN %s AND %s
    )
"""


def podcast_lookup_episode_window():
    """Return the last seven days in the timezone used by episode dates."""
    now = datetime.now(timezone.utc)
    episode_timezone = ZoneInfo("America/Toronto")
    cutoff = (now - timedelta(days=7)).astimezone(episode_timezone).replace(tzinfo=None)
    local_now = now.astimezone(episode_timezone).replace(tzinfo=None)
    return cutoff, local_now


class MySQL:  # ------------------------------------------------------
    def _connection_config(self):
        repo_root = Path(__file__).resolve().parents[3]
        env = {
            **dotenv_values(repo_root / ".env"),
            **dotenv_values(repo_root / ".env.local"),
            **os.environ,
        }

        port = env.get("DB_PORT") or env.get("DB_LOCAL_PORT") or env.get("DB_DOCKER_PORT")
        required_config = {
            "DB_HOST": env.get("DB_HOST"),
            "DB_USER": env.get("DB_USER"),
            "DB_PASSWORD": env.get("DB_PASSWORD"),
            "DB_NAME": env.get("DB_NAME"),
            "DB_PORT": port,
        }
        missing = [key for key, value in required_config.items() if value in (None, "")]
        if missing:
            raise RuntimeError(
                "Missing database configuration: "
                f"{', '.join(missing)}. Set these in .env or your environment."
            )

        try:
            db_port = int(port)
        except ValueError as exc:
            raise RuntimeError(f"DB_PORT must be an integer, got {port!r}.") from exc

        return {
            "host": env.get("DB_HOST"),
            "user": env.get("DB_USER"),
            "password": env.get("DB_PASSWORD"),
            "database": env.get("DB_NAME"),
            "port": db_port,
        }

    def connect(self):
        logging.getLogger("mysql.connector").setLevel(logging.WARNING)
        config = self._connection_config()

        conn = mysql.connect(
            **config,
            auth_plugin="mysql_native_password",
            use_pure=True,
        )
        # create cursor
        cursor = conn.cursor(dictionary=True)
        # cursor = conn.cursor(MySQLdb.cursors.DictCursor)
        return conn, cursor

    # ------------------------------------------------------
    def close(self, cursor, conn):
        # close cursor
        cursor.close()

        # close connection to MySQL
        conn.close()

    # ------------------------------------------------------
    def use_compodio_DB(self, cursor):
        """Expects open connection."""
        # select DB
        cursor.execute("USE compodio")

    # ---------------------------------------------------------
    def insert_multiple(self, mySql_insert_query, data_for_db):

        # connect to MySQL
        conn, cursor = self.connect()

        self.use_compodio_DB(cursor)

        cursor.executemany(mySql_insert_query, data_for_db)
        conn.commit()
        print(cursor.rowcount, "Record inserted successfully")

    def insert_episode(self, episode):
        conn, cursor = self.connect()
        try:
            self.use_compodio_DB(cursor)
            published_at = episode.get("published_at") or datetime.now(timezone.utc).replace(tzinfo=None, microsecond=0)
            values = (
                episode["show_id"], episode["ep_date"], episode["mp3"], episode["file_size"],
                published_at, episode.get("source_title"),
                episode.get("broadcast_date"), episode.get("broadcast_time"),
            )
            columns = "show_id, ep_date, mp3, file_size, published_at, source_title, broadcast_date, broadcast_time"
            if "broadcast_host" in episode:
                columns += ", broadcast_host"
                values += (episode["broadcast_host"],)
            if "original_show_id" in episode:
                columns += ", original_show_id"
                values += (episode["original_show_id"],)
            params = ", ".join(["%s"] * len(values))
            if "original_show_id" in episode:
                cursor.execute("SELECT ep_date, mp3 FROM episodes WHERE show_id = %s AND (ep_date = %s OR mp3 = %s)", (episode["show_id"], episode["ep_date"], episode["mp3"]))
                existing = cursor.fetchall()
                if existing:
                    if not any(row["ep_date"] == episode["ep_date"] and row["mp3"] == (episode["mp3"].decode("utf-8") if isinstance(episode["mp3"], bytes) else episode["mp3"]) for row in existing):
                        logging.warning("Conflicting CFRU Live recording at %s: %s", episode["ep_date"], episode["mp3"])
                    return
            cursor.execute(
                f"INSERT INTO episodes ({columns}) VALUES ({params}) ON DUPLICATE KEY UPDATE id = id",
                values,
            )
            conn.commit()
            time.sleep(0.2)
        finally:
            self.close(cursor, conn)

    # ------------------------------------------------------

    def insert_show(self, show):
        # connect to MySQL
        conn, cursor = self.connect()
        self.use_compodio_DB(cursor)

        query = """INSERT INTO shows (`showName`, `source`, `img`, `desc`, `host`, `internal_link`, `ext_link`, `email`, `duration`, `slug`)
                 VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s) as new
                 ON DUPLICATE KEY UPDATE
                `showName` = new.`showName`, `source` = new.`source`, `img` = new.`img`, `desc` = COALESCE(NULLIF(TRIM(new.`desc`), ''), shows.`desc`), `host` = new.`host`, `internal_link` = new.`internal_link`, `ext_link` = COALESCE(NULLIF(TRIM(new.`ext_link`), ''), shows.`ext_link`), `email` = new.`email`, `duration` = new.`duration`, `slug` = new.`slug`;
                """
        # print("""INSERT INTO shows (showName, source, img, desc, host, internal_link, ext_link, email) VALUES ('%s', '%s', '%s', '%s', '%s', '%s', '%s', '%s')""" % (show['showName'], show['source'], show['img'], show['desc'], show['host'], show['internal_link'], show['ext_link'], show['email']))

        cursor.execute(
            query,
            (
                show["showName"],
                show["source"],
                show["img"],
                plain_description(show["desc"]),
                show["host"],
                show["internal_link"],
                show["ext_link"],
                show["email"],
                show["duration"],
                show["slug"],
            ),
        )

        try:
            conn.commit()
        except:
            print(
                cursor.statement,
            )

        time.sleep(0.2)
        self.close(cursor, conn)

    # ---------------------------------------------------------
    def insert_ext_feed_link(self, ext_feed_link):
        # connect to MySQL
        conn, cursor = self.connect()
        self.use_compodio_DB(cursor)

        query = """INSERT INTO ext_feed_links (show_id, link, feedType) VALUES (%s, %s, %s) as new
                ON DUPLICATE KEY UPDATE
                `show_id` = new.`show_id`, `link` = new.`link`, `feedType` = new.`feedType`;
                """

        cursor.execute(
            query,
            (
                ext_feed_link["show_id"],
                ext_feed_link["link"],
                ext_feed_link["feed_type"],
            ),
        )

        try:
            conn.commit()
        except:
            print(
                cursor.statement,
            )
        time.sleep(0.2)
        self.close(cursor, conn)

    # ---------------------------------------------------------
    def replace_show_tags(self, cursor, tags, assignments):
        """Reconcile the generated tags using the caller's transaction."""

        cursor.execute("SELECT id, tag, freq FROM all_tags")
        existing_tags = {row["tag"]: row for row in cursor.fetchall()}
        new_tags = [(tag, freq) for tag, freq in tags.items() if tag not in existing_tags]
        if new_tags:
            cursor.executemany("INSERT INTO all_tags (tag, freq) VALUES (%s, %s)", new_tags)

        changed_tags = [
            (freq, existing_tags[tag]["id"])
            for tag, freq in tags.items()
            if tag in existing_tags and freq != existing_tags[tag]["freq"]
        ]
        if changed_tags:
            cursor.executemany("UPDATE all_tags SET freq = %s WHERE id = %s", changed_tags)

        cursor.execute("SELECT id, tag FROM all_tags")
        tag_ids = {row["tag"]: row["id"] for row in cursor.fetchall()}
        desired = {
            (show_id, tag_ids[tag]): freq for (show_id, tag), freq in assignments.items()
        }
        cursor.execute("SELECT id, show_id, tag_id, frequency FROM show_tags")
        existing_rows = cursor.fetchall()
        existing_assignments = {
            (row["show_id"], row["tag_id"]): row for row in existing_rows
        }
        outdated = [
            row["id"] for row in existing_rows
            if (row["show_id"], row["tag_id"]) not in desired
        ]
        self._delete_tag_rows(cursor, "show_tags", outdated)

        changed_assignments = [
            (show_id, tag_id, freq)
            for (show_id, tag_id), freq in desired.items()
            if (show_id, tag_id) not in existing_assignments
            or freq != existing_assignments[(show_id, tag_id)]["frequency"]
        ]
        if changed_assignments:
            cursor.executemany(
                """INSERT INTO show_tags (show_id, tag_id, frequency)
                   VALUES (%s, %s, %s) AS new
                   ON DUPLICATE KEY UPDATE frequency = new.frequency""",
                changed_assignments,
            )

        self._delete_tag_rows(
            cursor, "all_tags", [row["id"] for tag, row in existing_tags.items() if tag not in tags]
        )

    @staticmethod
    def _delete_tag_rows(cursor, table, ids):
        for offset in range(0, len(ids), 1000):
            batch = ids[offset:offset + 1000]
            placeholders = ", ".join(["%s"] * len(batch))
            cursor.execute(f"DELETE FROM {table} WHERE id IN ({placeholders})", batch)

    # ------------------------------------------------------
    def get_shows_by_source(self, source):
        # connect to MySQL
        conn, cursor = self.connect()
        self.use_compodio_DB(cursor)
        # select data
        cursor.execute(f"""select * from shows where source='{source}'""")

        return cursor.fetchall()

    # ------------------------------------------------------

    def get_shows_ext_sites(self):
        conn, cursor = self.connect()
        try:
            cursor.execute(
                f"""SELECT id, showName, ext_link, internal_link
                    FROM shows
                    WHERE canonical_show_id IS NULL
                      AND (NULLIF(TRIM(ext_link), '') IS NOT NULL
                           OR NULLIF(TRIM(internal_link), '') IS NOT NULL)
                      AND {RECENT_PODCAST_EPISODE}""",
                podcast_lookup_episode_window(),
            )
            return cursor.fetchall()
        finally:
            self.close(cursor, conn)

    def fill_show_website(self, show_id, website):
        conn, cursor = self.connect()
        try:
            cursor.execute(
                """UPDATE shows SET ext_link = %s
                   WHERE id = %s AND NULLIF(TRIM(ext_link), '') IS NULL""",
                (website, show_id),
            )
            conn.commit()
        finally:
            self.close(cursor, conn)


    # ------------------------------------------------------

    def get_show_descriptions(self, cursor):
        cursor.execute(
            """SELECT s.id, s.showName, s.source, s.`desc`
               FROM shows s
               WHERE s.canonical_show_id IS NULL
                 AND EXISTS (SELECT 1 FROM episodes e WHERE e.show_id = s.id)
               ORDER BY s.id"""
        )
        return cursor.fetchall()

    def get_show_names_from_other_sources(self, source):
        conn, cursor = self.connect()
        try:
            self.use_compodio_DB(cursor)
            cursor.execute("SELECT showName FROM shows WHERE source <> %s", (source,))
            return cursor.fetchall()
        finally:
            self.close(cursor, conn)

    def get_episode_dates_by_source(self, source):
        conn, cursor = self.connect()
        try:
            self.use_compodio_DB(cursor)
            cursor.execute(
                """SELECT episodes.show_id, episodes.ep_date
                   FROM episodes
                   JOIN shows ON shows.id = episodes.show_id
                   WHERE shows.source = %s""",
                (source,),
            )
            return cursor.fetchall()
        finally:
            self.close(cursor, conn)

    def get_newest_ep_by_source(self, source):
        # connect to MySQL
        conn, cursor = self.connect()
        self.use_compodio_DB(cursor)
        # select data
        cursor.execute(
            f"""with date_ranked_eps AS (
                                select episodes.id, mp3, show_id, ep_date,
                                    rank() OVER (PARTITION BY show_id
                                                    ORDER BY ep_date DESC
                                                ) AS `Rank`
                                FROM episodes
                                left join shows
                                on shows.id = episodes.show_id
                                where shows.source = '{source}'
                            )
                            SELECT id, mp3, show_id, ep_date
                            FROM date_ranked_eps
                            WHERE `Rank` = 1"""
        )

        return cursor.fetchall()

    def remove_old_eps_by_show(self, show_id, where_clause=None):
        # connect to MySQL
        conn, cursor = self.connect()
        self.use_compodio_DB(cursor)

        query = f"""delete from episodes where show_id = {show_id}"""
        if where_clause:
            query += f""" and {where_clause}"""
        print("query", query)

        cursor.execute(
            query,
        )

        try:
            conn.commit()
        except:
            print(
                cursor.statement,
            )

        time.sleep(0.2)
        self.close(cursor, conn)

    def get_show_images(self):

        show_images = self.get_query(
            """
                SELECT id, slug, img as image_url, last_updt
                FROM shows
                LEFT JOIN show_images ON show_id = id
            """
        )

        return show_images

    def show_images_to_sync(self):
        show_images = self.get_query(
            """
                SELECT slug
                FROM shows
                LEFT JOIN show_images ON show_id = id
                WHERE synched = 0
            """
        )
        return show_images

    def update_synced_show_images(self, show_slugs):
        conn, cursor = self.connect()
        self.use_compodio_DB(cursor)

        cursor.execute(
            f"""UPDATE show_images
                SET synched = 1
                WHERE show_id IN (SELECT id FROM shows WHERE slug IN ('{"', '".join(show_slugs)}'))
            """
        )

        conn.commit()

    def insert_image(self, props):

        # connect to MySQL
        conn, cursor = self.connect()

        self.use_compodio_DB(cursor)
        query = """
                    INSERT INTO show_images (show_id, last_updt, sizes, dom_colours, synched)
                    VALUES (%s, %s, %s, %s, %s)  as new
                    ON DUPLICATE KEY UPDATE
                    `last_updt` = new.`last_updt`,
                    `sizes` = new.`sizes`,
                    `dom_colours` = new.`dom_colours`,
                    `synched` = new.`synched`;
            """
        try:
            cursor.execute(
                query,
                (
                    props.show_id,
                    props.last_modified,
                    json.dumps(asdict(props)["sizes"]),
                    json.dumps(props.dom_colours),
                    False,
                ),
            )
            conn.commit()
        finally:
            self.close(cursor, conn)
        # print(cursor.statement,)

    # ------------------------------------------------------
    def get_query(self, query):

        # connect to MySQL
        conn, cursor = self.connect()
        self.use_compodio_DB(cursor)
        # select data
        cursor.execute(query)

        return cursor.fetchall()

    # ---------------------------------------------------------
    def insert_ep_ai_details(self, ep_id, desc):
        # connect to MySQL
        conn, cursor = self.connect()
        self.use_compodio_DB(cursor)

        query = """UPDATE episodes
                set ai_desc = %s
                WHERE id = '%s';
                """

        cursor.execute(query, (desc, ep_id))

        try:
            conn.commit()
        except:
            print(
                cursor.statement,
            )
        self.close(cursor, conn)

        # ---------------------------------------------------------

    def set_show_lang(self, show_id, lang):
        # connect to MySQL
        conn, cursor = self.connect()
        self.use_compodio_DB(cursor)

        query = """UPDATE shows
                set lang = %s
                WHERE id = %s;
                """

        cursor.execute(query, (lang, show_id))

        try:
            conn.commit()
        except:
            print(
                cursor.statement,
            )
        self.close(cursor, conn)

    def get_shows_without_ext_feed_link_by_feedType(self, feedType):
        conn, cursor = self.connect()
        try:
            self.use_compodio_DB(cursor)
            cursor.execute(
                f"""SELECT * FROM shows
                    WHERE NOT EXISTS (
                        SELECT 1 FROM ext_feed_links
                        WHERE ext_feed_links.show_id = shows.id AND feedType = %s
                    )
                      AND {RECENT_PODCAST_EPISODE}""",
                (feedType, *podcast_lookup_episode_window()),
            )
            return cursor.fetchall()
        finally:
            self.close(cursor, conn)
