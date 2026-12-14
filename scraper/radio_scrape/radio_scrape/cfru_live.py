"""Identification and database setup for grouped CFRU shows."""
import re

CANONICAL_NAME = "CFRU Live!"
CANONICAL_SLUG = "cfru-cfru-live"
BROADCAST_NAME = "CFRU Live Broadcasts"
BROADCAST_SLUG = "cfru-cfru-live-broadcasts"


DEBATE_NAME = "Guelph Municipal Election candidates debate"
DEBATE_SLUG = "cfru-guelph-municipal-election-candidates-debate"
DEBATE_LINK = "https://www.cfru.ca/?s=Guelph%20Municipal%20Election%20candidates%20debate&posttype_search=mcm_recording"


def is_debate_variant(name):
    title = ' '.join((name or '').split()).casefold()
    prefix = DEBATE_NAME.casefold()
    return title != prefix and bool(re.match(re.escape(prefix) + r'\b', title))


def is_live_performance(name):
    return bool(re.search(r'\blive\s+(?:on|at)\s+cfru[\W_]*$', name or '', re.I))


def is_live_broadcast(name):
    name = (name or '').strip()
    return (bool(re.match(r'^cfru\s+live\b', name, re.I))
            and 'green screen' not in name.casefold()
            and name.casefold().rstrip(' !.') not in (CANONICAL_NAME.casefold().rstrip(' !.'), BROADCAST_NAME.casefold()))


def prepare_schema(cursor):
    for table, column, definition in (
        ('shows', 'canonical_show_id', 'INT UNSIGNED DEFAULT NULL'),
        ('episodes', 'original_show_id', 'INT UNSIGNED DEFAULT NULL'),
    ):
        cursor.execute("SELECT COUNT(*) AS n FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = %s AND column_name = %s", (table, column))
        if not cursor.fetchone()['n']:
            cursor.execute(f'ALTER TABLE {table} ADD COLUMN {column} {definition}')
