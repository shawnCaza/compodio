<?php

require_once __DIR__ . '/private/initialize.php';
require_once PRIVATE_PATH . '/show_cards.php';
require_once PRIVATE_PATH . '/episode_audio.php';
require_once PRIVATE_PATH . '/episode_dates.php';

header('Access-Control-Allow-Origin: *');
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: no-store');

$show_id = filter_input(INPUT_GET, 'showId', FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
if (!$show_id) {
    http_response_code(400);
    echo json_encode(['error' => 'Invalid show ID']);
    exit;
}

$include_all = ($_GET['all'] ?? '') === '1';
$preview_size = 5;
$limit = $include_all ? '' : 'LIMIT ' . ($preview_size + 1);
$expired = expired_audio_condition(time());
$playable = playable_episode_condition($expired);
$freshness = episode_freshness_sql('e');

$stmt = $db->prepare("SELECT e.id, e.ep_date, e.mp3, e.source_title, e.broadcast_date, e.published_at, s.source, s.slug
    FROM episodes e
    JOIN shows s ON s.id = e.show_id
    WHERE e.show_id = ? AND s.canonical_show_id IS NULL
        AND {$playable}
    ORDER BY {$freshness} DESC, e.id DESC {$limit}");
$stmt->bind_param('i', $show_id);
$stmt->execute();
$rows = $stmt->get_result()->fetch_all(MYSQLI_ASSOC);
$has_more = !$include_all && count($rows) > $preview_size;
if ($has_more) {
    array_pop($rows);
}

$episodes = array_map(static function (array $row): array {
    return [
        'id' => (string) $row['id'],
        ...episode_metadata($row),
        'audioUrl' => episode_audio_url($row['source'], $row['slug'], $row['id'], $row['mp3'], true),
    ];
}, $rows);

echo json_encode(['episodes' => $episodes, 'hasMore' => $has_more]);
