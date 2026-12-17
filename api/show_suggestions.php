<?php
require_once __DIR__ . '/private/database.php';
require_once __DIR__ . '/private/suggestion_queries.php';

header('Cache-Control: private, no-store');
header('Content-Type: application/json');
$method = $_SERVER['REQUEST_METHOD'];
// The same-origin Next.js handler supplies this header. Browser CORS is disabled here.
$hash = $_SERVER['HTTP_X_SUGGESTION_BROWSER'] ?? null;
if ($hash === null || ($hash !== 'anonymous' && !preg_match('/^[a-f0-9]{64}$/D', $hash))) {
    http_response_code(403);
    exit;
}
$hash = $hash === 'anonymous' ? '' : $hash;
try {
    mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);
    $db = db_connect();
    if ($method === 'GET') {
        $current = filter_var($_GET['showId'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
        if (isset($_GET['showId']) && !$current) {
            http_response_code(400);
            exit;
        }
        echo json_encode(suggested_cards($db, $hash, $current), JSON_THROW_ON_ERROR);
    } elseif ($method === 'POST') {
        $input = json_decode(file_get_contents('php://input'), true);
        $id = filter_var($input['showId'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
        $action = $input['action'] ?? null;
        if ($action === 'search') {
            $tag = filter_var($input['tagId'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
            http_response_code(record_tag_search($db, $hash, $tag, $input['submission'] ?? null));
            exit;
        }
        if ($action === 'tag') {
            $tag = filter_var($input['tagId'] ?? null, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1]]);
            http_response_code(record_tag_click($db, $hash, $tag));
            exit;
        }
        if ($action === 'listen') {
            $range = ['options' => ['min_range' => 1, 'max_range' => 4294967295]];
            $episode = filter_var($input['episodeId'] ?? null, FILTER_VALIDATE_INT, $range);
            $seconds = filter_var($input['seconds'] ?? null, FILTER_VALIDATE_INT, $range);
            http_response_code(record_episode_listen($db, $hash, $episode, $input['sessionId'] ?? null, $seconds));
            exit;
        }
        if (!$id || !in_array($action, ['view', 'station', 'subscribe'], true)) {
            http_response_code(400);
            exit;
        }
        $show = $db->prepare("SELECT COALESCE(canonical_show_id, id) AS id FROM shows WHERE id = ?");
        $show->bind_param('i', $id);
        $show->execute();
        $id = $show->get_result()->fetch_assoc()['id'] ?? null;
        if (!$id) {
            http_response_code(404);
            exit;
        }
        if (!$hash) {
            http_response_code(202);
            exit;
        }
        $write = $db->prepare("INSERT INTO show_interactions (browser_hash, show_id, action_type, last_seen)
            VALUES (UNHEX(?), ?, ?, UTC_TIMESTAMP(6))
            ON DUPLICATE KEY UPDATE last_seen = GREATEST(last_seen, UTC_TIMESTAMP(6))");
        $write->bind_param('sis', $hash, $id, $action);
        $write->execute();
        http_response_code(204);
    } else {
        header('Allow: GET, POST');
        http_response_code(405);
    }
} catch (Throwable $error) {
    error_log('Show suggestions: ' . $error->getMessage());
    http_response_code(500);
    echo json_encode(['error' => 'Suggestions unavailable']);
}
