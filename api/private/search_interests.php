<?php

function tag_exists($db, $tag)
{
    $lookup = $db->prepare('SELECT id FROM all_tags WHERE id = ?');
    $lookup->bind_param('i', $tag);
    $lookup->execute();
    return $lookup->get_result()->num_rows > 0;
}

function record_tag_search($db, $hash, $tag, $submission)
{
    if (!$tag || !is_string($submission) || !preg_match('/^[a-f0-9]{32}$/D', $submission)) return 400;
    if (!tag_exists($db, $tag)) return 404;
    if (!$hash) return 202;
    $stmt = $db->prepare('INSERT INTO tag_searches (browser_hash, submission_id, tag_id, last_seen)
        VALUES (UNHEX(?), UNHEX(?), ?, UTC_TIMESTAMP(6)) ON DUPLICATE KEY UPDATE last_seen = last_seen');
    $stmt->bind_param('ssi', $hash, $submission, $tag);
    $stmt->execute();
    return 204;
}

function add_search_interests($db, $hash, &$themes, &$audience)
{
    $active = ACTIVE_INTERACTION;
    $stmt = $db->prepare("SELECT tag_id, 1 + COUNT(*) AS points, MAX(last_seen) AS recent
        FROM tag_searches WHERE browser_hash = UNHEX(?) AND $active GROUP BY tag_id");
    $stmt->bind_param('s', $hash);
    $stmt->execute();
    $searches = array_column($stmt->get_result()->fetch_all(MYSQLI_ASSOC), null, 'tag_id');
    if (!$searches) return;
    foreach ($searches as $tag => $search) {
        add_suggestion_score($themes, $tag, $search['points'], $search['recent']);
    }

    $tags = implode(',', array_map('intval', array_keys($searches)));
    $stmt = $db->prepare("WITH peers AS (
        SELECT DISTINCT tag_id, browser_hash FROM tag_searches
        WHERE tag_id IN ($tags) AND browser_hash <> UNHEX(?) AND $active
    ), sizes AS (SELECT tag_id, COUNT(*) AS total FROM peers GROUP BY tag_id)
    SELECT p.tag_id, v.show_id, COUNT(*) / MAX(s.total) AS proportion
    FROM peers p JOIN sizes s ON s.tag_id = p.tag_id
    JOIN show_interactions v ON v.browser_hash = p.browser_hash AND v.action_type = 'view' AND v.$active
    GROUP BY p.tag_id, v.show_id HAVING COUNT(*) >= 3");
    $stmt->bind_param('s', $hash);
    $stmt->execute();
    foreach ($stmt->get_result() as $row) {
        $search = $searches[$row['tag_id']];
        add_suggestion_score($audience, $row['show_id'], $search['points'] * $row['proportion'], $search['recent']);
    }
}
