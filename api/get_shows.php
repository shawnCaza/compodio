<?php
require_once('private/initialize.php');
require_once(PRIVATE_PATH . '/api_queries.php');
header('Access-Control-Allow-Origin: *');
header('Content-Type: application/json; charset=utf-8');

$view = $_GET['view'] ?? '';
if (!in_array($view, ['home', 'tag', 'show', 'catalog'], true)) {
    http_response_code(400);
    echo json_encode(['error' => 'Invalid view']);
    exit;
}
$now = time();
$ids = '99,146,200,83,112,175,206,94,90,118,150,126,270053,270105,270056,270042,270114,269984,270100,159,193,1344,3033,270094,178,1491,270039,111,219,182,967602,270135,1638816';
$slugs = implode("','", [
    '4zzz-indigi-briz',
    '4zzz-brisbane-line',
    '4zzz-queer-radio',
    '4zzz-soul-jah-sistars',
    'cfrc-cfrc-club-takeover',
    'cfrc-makin-bacon',
    'cfro-accordion-noir',
    'cfro-redeye',
    'cfro-america-latina-al-dia',
    'cfro-de-facto-radio',
    'cjlo-psychs-in-the-sixty',
    'ckdu-flow-chart',
    'ckut-the-weekend-groove',
    'ckut-wefunk',
    'ckut-butcher-ts-noon-time-cuts',
    'ciut-the-bill-jesse-king-show',
    'ciut-calling-all-blues',
    'kfai-true-brit',
    'kgnu-morning-magazine',
    'kgnu-terrasonic',
    'kgnu-eclipse',
    'kgnu-reggae-bloodlines',
    'lyl-tocca-il-futuro',
    'lyl-intimate-cosmologies',
    'rdl-infomagazin',
    'rinse-eclecticist',
    'rinse-uncle-dugs',
    'rinse-france-charlie-3000',
    'rinse-france-camion-bazar',
    'rinse-france-feadz',
    'rinse-france-la-creole',
    'uchile-estilo-nacional',
    'wmbr-breakfast-of-champions',
    'wwoz-the-rhythm-room-with-allan-alski-laskey',
    'wwoz-the-freaknologist-lunatique-show-with-david-kunian',
    'wwoz-soul-power-with-soul-sister',
    'wwoz-soul-serenade-with-marc-stone',
    'wwoz-traditional-jazz-with-the-jazz-police',
]);
$expired = [];
foreach (array_keys(ROLLING_ARCHIVE_SECONDS) as $source) {
    $cutoff = rolling_archive_cutoff($source, $now);
    $expired[] = "(s.source = '{$source}' AND e.ep_date <= '{$cutoff}')";
}
$expired = implode(' OR ', $expired);
$membership = "(s.id IN ({$ids}) OR (s.slug IN ('{$slugs}') AND JSON_LENGTH(i.sizes) > 0
    AND e.mp3 IS NOT NULL AND NOT ({$expired})))";
$filter = 's.canonical_show_id IS NULL';
if ($view === 'home') {
    $filter = "(s.id IN (SELECT recent.show_id FROM (SELECT show_id, MAX(ep_date) AS latest FROM episodes GROUP BY show_id ORDER BY latest DESC, show_id DESC LIMIT 15) recent) OR {$membership})";
} elseif ($view === 'show') {
    $slug = mysqli_real_escape_string($db, $_GET['slug'] ?? '');
    $filter = "(BINARY s.slug = BINARY '{$slug}' OR {$membership})";
} elseif ($view === 'tag') {
    $tag = mysqli_real_escape_string($db, $_GET['tag'] ?? '');
    $filter = "EXISTS (SELECT 1 FROM show_tags st JOIN all_tags t ON t.id = st.tag_id WHERE st.show_id = s.id AND BINARY t.tag = BINARY '{$tag}')";
}
$sql = "SELECT s.`desc`, s.duration, s.email, s.ext_link, s.host, s.id, s.internal_link,
    s.showName, s.slug, s.source, i.dom_colours, i.sizes,
    CASE WHEN {$expired} THEN NULL ELSE e.mp3 END AS mp3, e.ep_date AS newestEpDate,
    (SELECT JSON_ARRAYAGG(st.tag_id) FROM show_tags st WHERE st.show_id = s.id) AS tagIds,
    (SELECT JSON_ARRAYAGG(JSON_OBJECT('link', f.link, 'feedType', f.feedType)) FROM ext_feed_links f WHERE f.show_id = s.id) AS extFeeds,
    {$membership} AS recommended
    FROM shows s
    JOIN episodes e ON e.show_id = s.id AND e.ep_date = (SELECT MAX(e2.ep_date) FROM episodes e2 WHERE e2.show_id = s.id)
    LEFT JOIN show_images i ON i.show_id = s.id AND i.synched = 1
    WHERE s.canonical_show_id IS NULL AND {$filter} ORDER BY e.ep_date DESC, s.id DESC";
$result = mysqli_query($db, $sql);
if (!$result) {
    http_response_code(500);
    echo json_encode(['error' => 'Database query failed']);
    exit;
}
$shows = mysqli_fetch_all($result, MYSQLI_ASSOC);
$cache_seconds = 600;
$toronto = new DateTimeZone('America/Toronto');
foreach ($shows as $show) {
    if (uses_rolling_archive($show['source']) && $show['mp3'] !== null) {
        $airtime = new DateTimeImmutable($show['newestEpDate'], $toronto);
        $expires = $airtime->getTimestamp() + ROLLING_ARCHIVE_SECONDS[$show['source']];
        $cache_seconds = min($cache_seconds, max(0, $expires - $now));
    }
}
header("Cache-Control: max-age={$cache_seconds}");
echo json_encode($shows);
