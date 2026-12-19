#!/usr/bin/env bash
set -euo pipefail

test_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
project="community-podcast-api-test-$$-$RANDOM"

compose() {
    docker compose --env-file /dev/null --project-name "$project" --file "$test_dir/compose.api.yml" "$@"
}

cleanup() {
    local status=$?
    if (( status != 0 )); then
        compose logs --no-color --tail 30 api db || true
        compose exec -T api cat /tmp/api-php.log /tmp/upstream-access.log || true
    fi
    compose down --volumes --rmi local || {
        if (( status == 0 )); then status=1; fi
    }
    exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

compose up --build --wait --wait-timeout 120
compose exec -T api php -r '
    if (PHP_MAJOR_VERSION !== 8 || PHP_MINOR_VERSION !== 5) {
        fwrite(STDERR, "Expected PHP 8.5, got " . PHP_VERSION . PHP_EOL);
        exit(1);
    }
    foreach (["curl", "mysqli", "pdo_mysql", "SimpleXML", "zip"] as $extension) {
        if (!extension_loaded($extension)) {
            fwrite(STDERR, "Missing extension: " . $extension . PHP_EOL);
            exit(1);
        }
    }
    echo "PHP " . PHP_VERSION . " and required extensions are available.\n";
'
compose exec -T api find /var/www/html -name '*.php' -type f -exec php -l '{}' +
compose exec -T api php /tests/show_suggestions.php
compose exec -T api php /tests/api_http.php
compose exec -T api php -r '
    $upstream = file_get_contents("/tmp/upstream-access.log");
    foreach (["/debug/mp/collect", "/mp/collect"] as $path) {
        $request = "/^POST " . preg_quote($path, "/") . "\?[^ ]+ HTTP\/1\.1 204\$/m";
        if ($upstream === false || !preg_match($request, $upstream)) {
            fwrite(STDERR, "Expected a successful request to the local analytics endpoint $path.\n");
            exit(1);
        }
    }
    $log = file_get_contents("/tmp/api-php.log");
    if ($log === false || preg_match("/PHP (Deprecated|Warning|Notice|Fatal error|Parse error|Recoverable fatal error|Strict Standards):/i", $log)) {
        fwrite(STDERR, "PHP diagnostics found in the test log.\n");
        exit(1);
    }
    echo "No PHP warnings, errors or deprecations.\n";
'
