<?php
require_once('private/initialize.php');
require_once(PRIVATE_PATH . '/show_cards.php');
header('Access-Control-Allow-Origin: *');
header('Content-Type: application/json; charset=utf-8');

$view = $_GET['view'] ?? '';
if (!in_array($view, ['home', 'tag', 'show', 'catalog'], true)) {
    http_response_code(400);
    echo json_encode(['error' => 'Invalid view']);
    exit;
}
$now = time();
$expired = expired_audio_condition($now);
$membership = curated_show_condition($expired);
$filter = 's.canonical_show_id IS NULL';
if ($view === 'home') {
    $filter = "(s.id IN (SELECT recent.show_id FROM (SELECT show_id, MAX(ep_date) AS latest FROM episodes GROUP BY show_id ORDER BY latest DESC, show_id DESC LIMIT 15) recent) OR {$membership})";
} elseif ($view === 'show') {
    $slug = mysqli_real_escape_string($db, $_GET['slug'] ?? '');
    $filter = "(BINARY s.slug = BINARY '{$slug}' OR {$membership})";
} elseif ($view === 'tag') {
    $tag = mysqli_real_escape_string($db, $_GET['tag'] ?? '');
    $filter = "EXISTS (SELECT 1 FROM show_tags st JOIN all_tags t ON t.id = st.tag_id WHERE st.show_id = s.id AND BINARY t.tag = BINARY '{$tag}')";
}
$sql = show_cards_sql($filter, $expired, $membership);
$result = mysqli_query($db, $sql);
if (!$result) {
    http_response_code(500);
    echo json_encode(['error' => 'Database query failed']);
    exit;
}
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
echo json_encode($shows);
