<?php

require_once __DIR__ . '/private/initialize.php';
require_once PRIVATE_PATH . '/favourite_episodes.php';

header('Access-Control-Allow-Origin: *');
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: private, no-store');

$ids = favourite_show_ids($_POST['favourite_ids'] ?? '');
$show = isset($_POST['show_id']) ? positive_show_or_episode_id($_POST['show_id']) : null;
$before = null;
$has_cursor = isset($_POST['before_date']) || isset($_POST['before_id']);
if ($has_cursor) {
    $date = $_POST['before_date'] ?? null;
    $id = positive_show_or_episode_id($_POST['before_id'] ?? null);
    $parsed = is_string($date) && preg_match('/\A[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}\z/', $date)
        ? DateTimeImmutable::createFromFormat('!Y-m-d H:i:s', $date) : false;
    if ($parsed && $parsed->format('Y-m-d H:i:s') === $date && $id !== null) {
        $before = ['date' => $date, 'id' => $id];
    }
}

if ($ids === null || (isset($_POST['show_id']) && $show === null)
    || ($has_cursor && $before === null)) {
    http_response_code(400);
    echo json_encode(['error' => 'Invalid favourite episode request']);
    exit;
}

try {
    $matching_ids = $show === null ? $ids : array_intersect_key($ids, [$show => true]);
    $page = favourite_episode_page($db, $matching_ids, expired_audio_condition(time()), $before);
    if ($before === null && $ids) {
        $id_list = implode(',', array_keys($ids));
        $result = $db->query("SELECT id, showName FROM shows
            WHERE id IN ({$id_list}) AND canonical_show_id IS NULL ORDER BY showName, id");
        if (!$result) throw new RuntimeException('Could not load favourite shows');
        $page['shows'] = $result->fetch_all(MYSQLI_ASSOC);
    }
    echo json_encode($page);
} catch (RuntimeException $error) {
    http_response_code(500);
    echo json_encode(['error' => 'Could not load favourite episodes']);
}
