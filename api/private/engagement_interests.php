<?php

function record_tag_click($db, $hash, $tag)
{
    if (!$tag) return 400;
    if (!tag_exists($db, $tag)) return 404;
    if (!$hash) return 202;
    $stmt = $db->prepare('INSERT INTO tag_clicks (browser_hash, tag_id, last_seen)
        VALUES (UNHEX(?), ?, UTC_TIMESTAMP(6)) ON DUPLICATE KEY UPDATE last_seen = GREATEST(last_seen, UTC_TIMESTAMP(6))');
    $stmt->bind_param('si', $hash, $tag);
    $stmt->execute();
    return 204;
}

function record_episode_listen($db, $hash, $episode, $session, $seconds)
{
    if (!$episode || !$seconds || !is_string($session) || !preg_match('/^[a-f0-9]{32}$/D', $session)) return 400;
    $lookup = $db->prepare('SELECT e.id FROM episodes e JOIN shows s ON s.id = e.show_id WHERE e.id = ?');
    $lookup->bind_param('i', $episode);
    $lookup->execute();
    if (!$lookup->get_result()->num_rows) return 404;
    if (!$hash) return 202;

    // Checkpoints are cumulative, so a duplicate or late report cannot add time twice.
    $stmt = $db->prepare('INSERT INTO episode_listens (browser_hash, episode_id, session_id, listened_seconds, last_seen)
        VALUES (UNHEX(?), ?, UNHEX(?), ?, UTC_TIMESTAMP(6)) ON DUPLICATE KEY UPDATE
        last_seen = IF(? > listened_seconds, GREATEST(last_seen, UTC_TIMESTAMP(6)), last_seen),
        listened_seconds = GREATEST(listened_seconds, ?)');
    $stmt->bind_param('sisiii', $hash, $episode, $session, $seconds, $seconds, $seconds);
    $stmt->execute();
    return 204;
}

function add_tag_click_interests($db, $hash, &$themes)
{
    $stmt = $db->prepare('SELECT tag_id, last_seen FROM tag_clicks WHERE browser_hash = UNHEX(?) AND ' . ACTIVE_INTERACTION);
    $stmt->bind_param('s', $hash);
    $stmt->execute();
    foreach ($stmt->get_result() as $row) {
        add_suggestion_score($themes, $row['tag_id'], TAG_CLICK_WEIGHT, $row['last_seen']);
    }
}

function add_listen_interests($db, $hash, &$history)
{
    $stmt = $db->prepare('SELECT COALESCE(s.canonical_show_id, s.id) AS show_id,
        COUNT(DISTINCT l.episode_id) AS episodes, SUM(l.listened_seconds) AS seconds, MAX(l.last_seen) AS recent
        FROM episode_listens l JOIN episodes e ON e.id = l.episode_id JOIN shows s ON s.id = e.show_id
        WHERE l.browser_hash = UNHEX(?) AND l.' . ACTIVE_INTERACTION . '
        GROUP BY COALESCE(s.canonical_show_id, s.id)');
    $stmt->bind_param('s', $hash);
    $stmt->execute();
    foreach ($stmt->get_result() as $row) {
        $id = $row['show_id'];
        $history[$id] = [
            'weight' => listen_interest_weight((int) $row['episodes'], (int) $row['seconds']),
            'recent' => max($row['recent'], $history[$id]['recent'] ?? ''),
        ];
    }
}
