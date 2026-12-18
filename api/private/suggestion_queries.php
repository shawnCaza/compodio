<?php
require_once __DIR__ . '/description_text.php';
require_once __DIR__ . '/show_cards.php';
require_once __DIR__ . '/suggestion_ranking.php';

require_once __DIR__ . '/search_interests.php';
require_once __DIR__ . '/engagement_interests.php';

const ACTIVE_INTERACTION = 'last_seen > UTC_TIMESTAMP(6) - INTERVAL 365 DAY';

function browser_interests($db, $hash)
{
    $stmt = $db->prepare("SELECT show_id, MAX(CASE action_type WHEN 'subscribe' THEN 3
        WHEN 'station' THEN 2 ELSE 1 END) AS weight, MAX(last_seen) AS recent
        FROM show_interactions WHERE browser_hash = UNHEX(?) AND " . ACTIVE_INTERACTION . ' GROUP BY show_id');
    $stmt->bind_param('s', $hash);
    $stmt->execute();
    $history = array_column($stmt->get_result()->fetch_all(MYSQLI_ASSOC), null, 'show_id');
    add_listen_interests($db, $hash, $history);
    return $history;
}

function audience_scores($db, $seeds, $hash)
{
    if (!$seeds) return [];
    $seedIds = implode(',', array_map('intval', array_keys($seeds)));
    $active = ACTIVE_INTERACTION;
    // A browser can qualify through a view, subscription, or listen. Only listening time
    // increases its share of the subscription vote, with diminishing returns.
    $stmt = $db->prepare("WITH seed_actions AS (
        SELECT show_id, browser_hash, action_type
        FROM show_interactions WHERE show_id IN ($seedIds) AND action_type IN ('view', 'subscribe')
          AND $active AND browser_hash <> UNHEX(?)
    ), viewers AS (
        SELECT show_id, browser_hash, COUNT(*) OVER (PARTITION BY show_id) AS total
        FROM seed_actions WHERE action_type = 'view'
    ), seed_listens AS (
        SELECT COALESCE(s.canonical_show_id, s.id) AS show_id, l.browser_hash, l.listened_seconds AS seconds
        FROM shows s JOIN episodes e ON e.show_id = s.id JOIN episode_listens l ON l.episode_id = e.id
        WHERE COALESCE(s.canonical_show_id, s.id) IN ($seedIds)
          AND l.$active AND l.browser_hash <> UNHEX(?)
    ), peer_activity AS (
        SELECT show_id, browser_hash, 0 AS seconds FROM seed_actions
        UNION ALL
        SELECT show_id, browser_hash, seconds FROM seed_listens
    ), peer_weights AS (
        SELECT show_id, browser_hash, 1 + LOG2(1 + SUM(seconds) / 60) AS weight
        FROM peer_activity GROUP BY show_id, browser_hash
    ), subscription_peers AS (
        SELECT show_id, browser_hash, weight, SUM(weight) OVER (PARTITION BY show_id) AS total
        FROM peer_weights
    )
    SELECT v.show_id AS seed, i.show_id, COUNT(*) / MAX(v.total) AS proportion
    FROM viewers v JOIN show_interactions i ON i.browser_hash = v.browser_hash
    WHERE i.show_id <> v.show_id AND i.action_type = 'view' AND i.$active
    GROUP BY v.show_id, i.show_id HAVING COUNT(*) >= 3
    UNION ALL
    SELECT p.show_id AS seed, i.show_id, 2 * SUM(p.weight) / MAX(p.total) AS proportion
    FROM subscription_peers p JOIN show_interactions i ON i.browser_hash = p.browser_hash
    WHERE i.show_id <> p.show_id AND i.action_type = 'subscribe' AND i.$active
    GROUP BY p.show_id, i.show_id HAVING COUNT(*) >= 3");
    $stmt->bind_param('ss', $hash, $hash);
    $stmt->execute();
    $scores = [];
    foreach ($stmt->get_result() as $row) {
        $id = $row['show_id'];
        $seed = $seeds[$row['seed']];
        add_suggestion_score($scores, $id, $seed['weight'] * $row['proportion'], $seed['recent']);
    }
    return $scores;
}

function suggested_cards($db, $hash, $current)
{
    $history = $hash ? browser_interests($db, $hash) : [];
    if ($current) {
        $history[$current]['weight'] = ($history[$current]['weight'] ?? 0) + 2;
        $history[$current]['recent'] = gmdate('Y-m-d H:i:s');
    }
    $themes = [];
    if ($history) {
        $ids = implode(',', array_map('intval', array_keys($history)));
        $tags = $db->query("SELECT DISTINCT show_id, tag_id FROM show_tags
            WHERE show_id IN ($ids) AND tag_id IS NOT NULL");
        $themes = theme_scores($history, $tags);
    }
    $audience = audience_scores($db, audience_seeds($history, $current), $hash);
    if ($hash) {
        add_search_interests($db, $hash, $themes, $audience);
        add_tag_click_interests($db, $hash, $themes);
    }
    $today = new DateTimeImmutable('today', new DateTimeZone('America/Toronto'));
    $utc = new DateTimeZone('UTC');
    $start = $today->modify('-90 days')->setTimezone($utc)->format('Y-m-d H:i:s');
    $end = $today->modify('+1 day')->setTimezone($utc)->format('Y-m-d H:i:s');
    $expired = expired_audio_condition(time());
    $membership = curated_show_condition($expired);
    $latest = latest_episode_id_sql('s.id');
    $freshness = episode_freshness_sql('e');
    $rows = $db->query("SELECT s.id, $membership AS recommended,
        (SELECT JSON_ARRAYAGG(st.tag_id) FROM show_tags st WHERE st.show_id = s.id) AS tagIds
        FROM shows s JOIN episodes e ON e.id = {$latest}
        LEFT JOIN show_images i ON i.show_id = s.id AND i.synched = 1
        WHERE s.canonical_show_id IS NULL AND s.slug <> '' AND {$freshness} >= '$start' AND {$freshness} < '$end'
        ORDER BY {$freshness} DESC, s.id DESC");
    $candidates = array_diff_key(array_column($rows->fetch_all(MYSQLI_ASSOC), null, 'id'), $history);
    $selected = select_suggestions($candidates, $audience, $themes, !$history && !$themes);
    if (!$selected) return [];
    $filter = 's.id IN (' . implode(',', array_map('intval', $selected)) . ')';
    $cards = array_column($db->query(show_cards_sql($filter, $expired, $membership))->fetch_all(MYSQLI_ASSOC), null, 'id');
    $ordered = array_values(array_filter(array_map(static fn($id) => $cards[$id] ?? null, $selected)));
    return array_map('show_card_description_text', $ordered);
}
