#!/bin/bash

set -Eeo pipefail

complete_seed="/seed-data/02-complete_show_data.sql"
sample_seed="/seed-data/02-sample_data.sql"

if [[ -f "${complete_seed}" ]]; then
    seed_file="${complete_seed}"
    echo "Using complete local database export: ${complete_seed}"
else
    seed_file="${sample_seed}"
    echo "Complete local database export not found; using sample seed: ${sample_seed}"
fi

docker_process_sql < "${seed_file}"

# Older complete exports recreate these tables with earlier column definitions.
for column_spec in \
    "episodes broadcast_host VARCHAR(150)" \
    "shows canonical_show_id INT UNSIGNED" \
    "episodes original_show_id INT UNSIGNED" \
    "episodes source_title TEXT" \
    "episodes broadcast_date DATE" \
    "episodes broadcast_time TIME" \
    "episodes published_at DATETIME"; do
    read -r table_name column_name column_type <<< "${column_spec}"
    count="$(docker_process_sql --batch --skip-column-names <<SQL
SELECT COUNT(*) FROM information_schema.columns
WHERE table_schema = DATABASE() AND table_name = '${table_name}' AND column_name = '${column_name}';
SQL
)"
    if [[ "${count}" == 0 ]]; then
        docker_process_sql -e "ALTER TABLE ${table_name} ADD COLUMN ${column_name} ${column_type} DEFAULT NULL"
    fi
done

supports_podcast_pages="$(docker_process_sql --batch --skip-column-names <<'SQL'
SELECT COUNT(*) FROM information_schema.columns
WHERE table_schema = DATABASE() AND table_name = 'ext_feed_links' AND column_name = 'feedType'
    AND LOCATE('''podbean''', column_type) > 0 AND LOCATE('''soundcloud''', column_type) > 0;
SQL
)"
if [[ "${supports_podcast_pages}" == 0 ]]; then
    docker_process_sql <<'SQL'
ALTER TABLE ext_feed_links
    MODIFY COLUMN feedType ENUM('apple','apple_video','spotify','google','rss','podbean','soundcloud')
        CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL;
SQL
fi

# Legacy exports can contain station navigation text in WWOZ descriptions.
docker_process_sql --default-character-set=utf8mb4 <<'WWOZ_DESCRIPTIONS_SQL'
SET @wwoz_description_footer = CONCAT(
    '[[:space:]]*(Two[-– ]Week Archive[[:space:]]*:[[:space:]]*',
    'hear recent episodes of this show on demand',
    '([[:space:]]+(Support WWOZ[[:space:]]*[|][[:space:]]*Listen Live|Recent playlists from this show))?',
    '|Support WWOZ[[:space:]]*[|][[:space:]]*Listen Live|Recent playlists from this show)[[:space:]]*$'
);
UPDATE shows
SET `desc` = TRIM(REGEXP_REPLACE(`desc`, CONVERT(@wwoz_description_footer USING utf8mb4) COLLATE utf8mb4_general_ci, '', 1, 0, 'i'))
WHERE source = 'wwoz'
    AND REGEXP_LIKE(`desc`, CONVERT(@wwoz_description_footer USING utf8mb4) COLLATE utf8mb4_general_ci, 'i');
WWOZ_DESCRIPTIONS_SQL

# Restore podcast links and remove shows from the retired WZBC source.
docker_process_sql --default-character-set=utf8mb4 <<'SEED_CLEANUP_SQL'
UPDATE shows
SET ext_link = 'https://breezybreakfastradiohour.podbean.com/'
WHERE source = 'cfru' AND showName = 'Breezy Breakfast Radio'
    AND NULLIF(TRIM(ext_link), '') IS NULL;

INSERT INTO ext_feed_links (show_id, link, feedType)
SELECT id, 'https://breezybreakfastradiohour.podbean.com/', 'podbean'
FROM shows
WHERE source = 'cfru' AND showName = 'Breezy Breakfast Radio'
ON DUPLICATE KEY UPDATE link = ext_feed_links.link;

-- These CKUT show pages already exist in ext_link and identify the programs on SoundCloud.
INSERT INTO ext_feed_links (show_id, link, feedType)
SELECT id, ext_link, 'soundcloud'
FROM shows
WHERE source = 'ckut' AND canonical_show_id IS NULL AND (
    (showName = 'In The Motherhood' AND ext_link = 'https://soundcloud.com/inthemotherhood')
    OR (showName = 'Time Is 4 Clocks' AND ext_link = 'https://soundcloud.com/timeis4clocks')
)
ON DUPLICATE KEY UPDATE link = ext_feed_links.link;

START TRANSACTION;

UPDATE shows AS alias
JOIN shows AS canonical ON canonical.id = alias.canonical_show_id
SET alias.canonical_show_id = NULL
WHERE canonical.source = 'wzbc' AND NOT (alias.source <=> 'wzbc');

DELETE episodes FROM episodes
JOIN shows ON shows.id = episodes.show_id
WHERE shows.source = 'wzbc';

DELETE episodes FROM episodes
JOIN shows ON shows.id = episodes.original_show_id
WHERE shows.source = 'wzbc';

DELETE ext_feed_links FROM ext_feed_links JOIN shows ON shows.id = ext_feed_links.show_id
WHERE shows.source = 'wzbc';

DELETE show_tags FROM show_tags JOIN shows ON shows.id = show_tags.show_id
WHERE shows.source = 'wzbc';

DELETE show_interactions FROM show_interactions JOIN shows ON shows.id = show_interactions.show_id
WHERE shows.source = 'wzbc';

-- Older databases use MyISAM for show_images. Keep the show rows available if this needs a retry.
DELETE show_images FROM show_images JOIN shows ON shows.id = show_images.show_id
WHERE shows.source = 'wzbc';

DELETE FROM shows WHERE source = 'wzbc';

COMMIT;
SEED_CLEANUP_SQL

# Backfill researched AI descriptions after restoring older exports. The SQL
# rechecks that a show has neither an original description nor an external site.
if [[ -f /seed-data/03-ai-show-descriptions.sql ]]; then
    docker_process_sql --default-character-set=utf8mb4 < /seed-data/03-ai-show-descriptions.sql
fi

# Restore the AI summaries and verified external links for described shows.
# The backfill matches original show IDs, sources and slugs and is non-overwriting.
if [[ -f /seed-data/04-ai-summaries-existing-descriptions.sql ]]; then
    docker_process_sql --default-character-set=utf8mb4 < /seed-data/04-ai-summaries-existing-descriptions.sql
fi
