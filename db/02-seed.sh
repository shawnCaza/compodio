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

# Older complete exports recreate the episodes table.
has_broadcast_host="$(docker_process_sql --batch --skip-column-names <<'SQL'
SELECT COUNT(*) FROM information_schema.columns
WHERE table_schema = DATABASE() AND table_name = 'episodes' AND column_name = 'broadcast_host';
SQL
)"
if [[ "${has_broadcast_host}" == 0 ]]; then
    docker_process_sql <<'SQL'
ALTER TABLE episodes ADD COLUMN broadcast_host VARCHAR(150) DEFAULT NULL;
SQL
fi

for column_spec in "shows canonical_show_id" "episodes original_show_id"; do
    read -r table_name column_name <<< "${column_spec}"
    count="$(docker_process_sql --batch --skip-column-names -e "SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = '${table_name}' AND column_name = '${column_name}'")"
    if [[ "${count}" == 0 ]]; then
        docker_process_sql -e "ALTER TABLE ${table_name} ADD COLUMN ${column_name} INT UNSIGNED DEFAULT NULL"
    fi
done
