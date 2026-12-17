<?php
// Run with: docker compose exec -T api php < tests/show_suggestions.php
require_once getcwd() . '/private/database.php';
require_once getcwd() . '/private/suggestion_queries.php';

function check($condition, $name) {
    if (!$condition) throw new RuntimeException($name);
}

function candidates($tagCount, $curatedCount, $total) {
    $rows = [];
    for ($id = 1; $id <= $total; $id++) {
        $rows[$id] = ['tagIds' => $id <= $tagCount ? '[1]' : null,
            'recommended' => $id > $tagCount && $id <= $tagCount + $curatedCount];
    }
    return $rows;
}

$signal = ['points' => 1, 'recent' => '2026-01-01'];
check(sorted_suggestion_ids([1 => $signal, 2 => ['points' => 1, 'recent' => '2026-02-01']]) === [2, 1], 'Recency breaks ties');
foreach ([[6, 12, 0], [2, 12, 0], [2, 9, 3], [0, 0, 4]] as [$audience, $tagged, $curated]) {
    $scores = $audience ? array_fill_keys(range(1, $audience), $signal) : [];
    $row = select_suggestions(candidates($tagged, $curated, 15), $scores, [1 => $signal], false);
    check(count(array_unique($row)) === 15, 'Fill all slots without duplicates');
    if ($audience) {
        check($row[0] === 1 && $row[1] === $audience + 1 && $row[2] >= 13, 'Interleave audience, tags and discovery');
    }
}
check(count(select_suggestions(candidates(2, 2, 5), [], [], false)) === 5, 'Exhausted catalog');
check(count(select_suggestions(candidates(2, 2, 5), [], [], true)) === 2, 'Curated cold start');
check(listen_interest_weight(1, 1) > TAG_CLICK_WEIGHT, 'Listening has the strongest starting weight');
check(listen_interest_weight(1, 600) > listen_interest_weight(1, 60), 'More listening raises the weight');
check(listen_interest_weight(2, 600) > listen_interest_weight(1, 600), 'Listening to more episodes raises the weight');

mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);
$db = db_connect();
$db->begin_transaction();
try {
    $hash = bin2hex(random_bytes(32));
    $insert = $db->prepare('INSERT INTO show_interactions VALUES (UNHEX(?), ?, ?, UTC_TIMESTAMP(6) - INTERVAL ? DAY)
        ON DUPLICATE KEY UPDATE last_seen = VALUES(last_seen)');
    $insert->bind_param('sisi', $browser, $show, $action, $days);
    $browser = $hash;
    foreach ([[1,'view',182], [2,'view',1], [2,'view',0], [2,'subscribe',365], [3,'view',300],
              [4,'subscribe',182], [5,'station',364], [6,'view',365], [7,'station',365]] as [$show,$action,$days]) {
        $insert->execute();
    }
    $history = browser_interests($db, $hash);
    check(count($history) === 5 && (int)$history[2]['weight'] === 1, 'Independent expiry and repeated views');
    check((int)$history[4]['weight'] === 3 && (int)$history[5]['weight'] === 2, 'Retention and stronger actions');
    $tagRows = [];
    foreach ([1,2,3] as $id) {
        foreach ([10,11] as $tag) $tagRows[] = ['show_id' => $id, 'tag_id' => $tag];
    }
    $tagRows[] = ['show_id' => 3, 'tag_id' => 12];
    $shared = theme_scores($history, $tagRows);
    check(abs($shared[10]['points'] - (7 + 1 / 3)) < 0.001, 'Three distinct jazz shows build a theme');
    check($shared[10]['points'] > 10 * $shared[12]['points'], 'Shared tags outweigh incidental tags');
    $history[8] = ['weight' => 2, 'recent' => ''];
    check(count(audience_seeds($history, 1)) === 5 && isset(audience_seeds($history, 1)[1]), 'Always include current show');

    // Use independent random show IDs to isolate co-view counts from the real catalog.
    $seed = random_int(2000000000, 2100000000);
    $action = 'view';
    $days = 0;
    $tag = $db->query('SELECT id FROM all_tags LIMIT 1')->fetch_assoc()['id'];
    check(record_tag_click($db, '', $tag) === 202, 'An anonymous click cannot build history');
    check(record_tag_click($db, $hash, $tag) === 204, 'Store a click for a known tag');
    record_tag_click($db, $hash, $tag);
    $clicked = [];
    add_tag_click_interests($db, $hash, $clicked);
    check($clicked[$tag]['points'] === 24 && $clicked[$tag]['points'] > 3 * $shared[10]['points'],
        'An explicit click outweighs shared views and repeated clicks refresh the same signal');
    $db->query("UPDATE tag_clicks SET last_seen = UTC_TIMESTAMP(6) - INTERVAL 365 DAY WHERE browser_hash = UNHEX('$hash')");
    $clicked = [];
    add_tag_click_interests($db, $hash, $clicked);
    check(!$clicked, 'Tag clicks expire');
    $submission = bin2hex(random_bytes(16));
    check(record_tag_search($db, '', $tag, $submission) === 202, 'Search waits for a cookie');
    record_tag_search($db, $hash, $tag, $submission);
    record_tag_search($db, $hash, $tag, $submission);
    $themes = $audience = [];
    add_search_interests($db, $hash, $themes, $audience);
    check($themes[$tag]['points'] == 2, 'First search earns two points even after a retry');
    record_tag_search($db, $hash, $tag, bin2hex(random_bytes(16)));
    for ($i = 0; $i < 4; $i++) {
        $browser = bin2hex(random_bytes(32));
        check(!browser_interests($db, $browser), 'Browser isolation');
        record_tag_search($db, $browser, $tag, bin2hex(random_bytes(16)));
        record_tag_search($db, $browser, $tag, bin2hex(random_bytes(16)));
        $show = $seed;
        $insert->execute();
        if ($i < 3) { $show = $seed + 1; $insert->execute(); }
        if ($i < 2) { $show = $seed + 2; $insert->execute(); }
    }
    $themes = $audience = [];
    add_search_interests($db, $hash, $themes, $audience);
    check($themes[$tag]['points'] == 3, 'Repeat submission adds one point');
    check(isset($audience[$seed + 1]) && !isset($audience[$seed + 2]), 'Shared searches require three distinct viewers');
    $db->query("UPDATE tag_searches SET last_seen = UTC_TIMESTAMP() - INTERVAL 365 DAY
        WHERE browser_hash = UNHEX('$hash') AND submission_id = UNHEX('$submission')");
    $themes = $audience = [];
    add_search_interests($db, $hash, $themes, $audience);
    check($themes[$tag]['points'] == 2, 'Search history expires per submission');
    $scores = audience_scores($db, [$seed => ['weight' => 2, 'recent' => '']], $hash);
    check(count($scores) === 1 && $scores[$seed + 1]['points'] == 1.5, 'Audience threshold and proportion');
    $today = new DateTimeImmutable('today', new DateTimeZone('America/Toronto'));
    $fixture = bin2hex(random_bytes(6));
    $create = $db->prepare("INSERT INTO shows (showName, source, slug) VALUES (?, 'fixture', ?)");
    $episode = $db->prepare("INSERT INTO episodes (show_id, ep_date) VALUES (?, ?)");
    $tagShow = $db->prepare("INSERT INTO show_tags (show_id, tag_id) VALUES (?, ?)");
    $fixtures = [];
    $episodeIds = [];
    foreach ([0, -90, -91, 1] as $offset) {
        $name = "suggestion-$fixture-$offset";
        $create->bind_param('ss', $name, $name);
        $create->execute();
        $id = $db->insert_id;
        $fixtures[$offset] = $id;
        $date = $today->modify("$offset days")->format('Y-m-d');
        $episode->bind_param('is', $id, $date);
        $episode->execute();
        $episodeIds[$offset] = $db->insert_id;
        $tagShow->bind_param('ii', $id, $seed);
        $tagShow->execute();
    }
    $cards = suggested_cards($db, '', $fixtures[0]);
    $selected = array_column($cards, 'id');
    check(count(array_unique($selected)) === count($selected) && in_array($fixtures[-90], $selected), 'Contextual tag at 90-day boundary');
    foreach ([0, -91, 1] as $offset) {
        check(!in_array($fixtures[$offset], $selected), 'Exclude current, stale and future shows');
    }

    $session = bin2hex(random_bytes(16));
    check(record_episode_listen($db, $hash, $episodeIds[0], $session, 30) === 204, 'Store a listening checkpoint');
    record_episode_listen($db, $hash, $episodeIds[0], $session, 90);
    record_episode_listen($db, $hash, $episodeIds[0], $session, 30);
    record_episode_listen($db, $hash, $episodeIds[0], bin2hex(random_bytes(16)), 30);
    $history = browser_interests($db, $hash);
    check($history[$fixtures[0]]['weight'] === listen_interest_weight(1, 120),
        'Late checkpoints do not inflate listening time and separate sessions add together');
    $db->query("UPDATE episode_listens SET last_seen = UTC_TIMESTAMP(6) - INTERVAL 365 DAY
        WHERE browser_hash = UNHEX('$hash') AND session_id = UNHEX('$session')");
    $history = browser_interests($db, $hash);
    check($history[$fixtures[0]]['weight'] === listen_interest_weight(1, 30), 'Listening expires per session');

    // Equal subscriber counts, but the first group listened longer to the same seed show.
    $action = 'subscribe';
    $browser = $hash;
    $show = $seed + 12;
    $insert->execute();
    for ($i = 0; $i < 6; $i++) {
        $browser = bin2hex(random_bytes(32));
        if ($i !== 0) {
            $show = $fixtures[0];
            $insert->execute();
        }
        record_episode_listen($db, $browser, $episodeIds[0], bin2hex(random_bytes(16)), $i < 3 ? 3600 : 30);
        $show = $i < 3 ? $seed + 10 : $seed + 11;
        $insert->execute();
        if ($i < 2) {
            $show = $seed + 12;
            $insert->execute();
        }
    }
    $days = 365;
    $show = $seed + 12;
    $browser = bin2hex(random_bytes(32));
    $insert->execute();
    record_episode_listen($db, $browser, $episodeIds[0], bin2hex(random_bytes(16)), 3600);
    $showInterest = [$fixtures[0] => $history[$fixtures[0]]];
    $scores = audience_scores($db, $showInterest, $hash);
    check(isset($scores[$seed + 10], $scores[$seed + 11]), 'Peer subscriptions and listens contribute without page views');
    check(!isset($scores[$seed + 12]), 'Three active subscribers are required, excluding the current browser');
    check($scores[$seed + 10]['points'] > $scores[$seed + 11]['points'], 'Longer listening on the seed gives peer subscriptions more weight');

    record_episode_listen($db, $hash, $episodeIds[0], bin2hex(random_bytes(16)), 3600);
    $history = browser_interests($db, $hash);
    $longerScores = audience_scores($db, [$fixtures[0] => $history[$fixtures[0]]], $hash);
    check($longerScores[$seed + 10]['points'] > $scores[$seed + 10]['points'],
        'Listening longer to the seed raises the weight of its peer subscriptions');
    echo "Ranking, history, expiry, audience and catalog checks passed.\n";
} finally {
    $db->rollback();
}
