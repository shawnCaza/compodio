<?php
require_once('private/initialize.php');
header('Content-Type: application/json; charset=utf-8');
$slug = $_GET['slug'] ?? '';
$stmt = $db->prepare('SELECT target.slug FROM shows alias JOIN shows target ON target.id = alias.canonical_show_id WHERE BINARY alias.slug = BINARY ? LIMIT 1');
$stmt->bind_param('s', $slug);
$stmt->execute();
$result = $stmt->get_result()->fetch_assoc();
echo json_encode($result ?: null);
