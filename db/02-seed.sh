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
