<?php
require_once('private/initialize.php');
header('Content-Type: application/json; charset=utf-8');
$slug = $_GET['slug'] ?? '';
$include_title = ($_GET['includeTitle'] ?? '') === '1';
$sql = $include_title
    ? 'SELECT target.slug, CASE WHEN requested.canonical_show_id IS NULL THEN requested.showName END AS showName
        FROM shows requested LEFT JOIN shows target ON target.id = requested.canonical_show_id
        WHERE BINARY requested.slug = BINARY ? AND (target.id IS NOT NULL OR requested.canonical_show_id IS NULL)
        ORDER BY target.id IS NULL, requested.id LIMIT 1'
    : 'SELECT target.slug FROM shows alias JOIN shows target ON target.id = alias.canonical_show_id WHERE BINARY alias.slug = BINARY ? LIMIT 1';
$stmt = $db->prepare($sql);
$stmt->bind_param('s', $slug);
$stmt->execute();
$result = $stmt->get_result()->fetch_assoc();
if ($include_title && $result) {
    $result = $result['slug'] !== null ? ['slug' => $result['slug']] : ['showName' => $result['showName']];
}
echo json_encode($result ?: null);
