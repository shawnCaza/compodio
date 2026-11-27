<?php

require_once __DIR__ . '/../private/ckut_audio.php';

header('Cache-Control: no-store');
$method = $_SERVER['REQUEST_METHOD'];
if ($method !== 'GET' && $method !== 'HEAD') {
    header('Allow: GET, HEAD');
    http_response_code(405);
    exit;
}

$id = filter_input(INPUT_GET, 'id', FILTER_VALIDATE_INT, ['options' => ['min_range' => 1, 'max_range' => 4294967295]]);
if (!$id) {
    http_response_code(404);
    exit;
}

require_once __DIR__ . '/../private/database.php';
$db = db_connect();
$statement = $db->prepare("SELECT episodes.mp3 FROM episodes JOIN shows ON shows.id = episodes.show_id
    WHERE episodes.id = ? AND shows.source = 'ckut'");
$statement->bind_param('i', $id);
$statement->execute();
$statement->bind_result($mp3);
$found = $statement->fetch();
$statement->close();
$db->close();

$filename = $found ? ckut_archive_filename($mp3) : null;
if ($filename === null) {
    http_response_code(404);
    exit;
}

$location = ckut_ready_audio_url($filename);
if ($location === null) {
    header('Retry-After: 15');
    http_response_code(503);
    exit;
}

header('Location: ' . $location, true, 307);
