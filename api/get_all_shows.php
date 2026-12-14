<?php
require_once('private/initialize.php');
require_once(PRIVATE_PATH . '/api_queries.php');
require_once(PRIVATE_PATH . '/description_text.php');
// header('Access-Control-Allow-Origin: http://localhost:3000', false); //TODO only for dev env
header('Access-Control-Allow-Origin: *', false); //TODO only for dev env
$now = time();
$result = get_all_shows($now);
$shows = mysqli_fetch_all($result, MYSQLI_ASSOC);
$cache_seconds = 600;
$toronto = new DateTimeZone('America/Toronto');
foreach ($shows as $show) {
    if (uses_rolling_archive($show['source']) && $show['mp3'] !== null) {
        $airtime = new DateTimeImmutable($show['newestEpDate'], $toronto);
        $expires = $airtime->getTimestamp() + ROLLING_ARCHIVE_SECONDS[$show['source']];
        $cache_seconds = min($cache_seconds, max(0, $expires - $now));
    }
}
header("Cache-Control: max-age={$cache_seconds}");
echo json_encode(array_map('show_card_description_text', $shows));
