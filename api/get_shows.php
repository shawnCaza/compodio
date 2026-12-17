<?php
require_once('private/initialize.php');
require_once(PRIVATE_PATH . '/show_cards.php');
require_once(PRIVATE_PATH . '/description_text.php');
header('Access-Control-Allow-Origin: *');
header('Content-Type: application/json; charset=utf-8');

$view = $_GET['view'] ?? '';
if (!in_array($view, ['home', 'tag', 'show', 'catalog'], true)) {
    http_response_code(400);
    echo json_encode(['error' => 'Invalid view']);
    exit;
}
$now = time();
$expired = expired_audio_condition($now);
$membership = curated_show_condition($expired);
$filter = 's.canonical_show_id IS NULL';
$home_membership = null;
$favourite_ids = [];
$include_favourite_episodes = false;
if ($view === 'home') {
    $freshness = episode_freshness_sql('home_episode');
    $filter = "(s.id IN (SELECT recent.show_id FROM
        (SELECT show_id, MAX({$freshness}) AS latest FROM episodes home_episode
        GROUP BY show_id ORDER BY latest DESC, show_id DESC LIMIT 15) recent) OR {$membership})";
    if ($_SERVER['REQUEST_METHOD'] === 'POST') {
        header('Cache-Control: private, no-store');
        require_once PRIVATE_PATH . '/favourite_episodes.php';
        $favourite_ids = favourite_show_ids($_POST['favourite_ids'] ?? '');
        if ($favourite_ids === null) {
            http_response_code(400);
            echo json_encode(['error' => 'Invalid favourite show IDs']);
            exit;
        }
        $include_favourite_episodes = ($_POST['favourite_episodes'] ?? '') === '1';
        $home_membership = $filter;
        if ($favourite_ids && !$include_favourite_episodes) {
            $ids_sql = implode(',', array_keys($favourite_ids));
            $filter = "({$home_membership} OR s.id IN ({$ids_sql}))";
        }
    }
} elseif ($view === 'show') {
    $slug = $_GET['slug'] ?? '';
    $escaped_slug = mysqli_real_escape_string($db, $slug);
    $filter = "(BINARY s.slug = BINARY '{$escaped_slug}' OR {$membership})";
} elseif ($view === 'tag') {
    $tag = mysqli_real_escape_string($db, $_GET['tag'] ?? '');
    $filter = "EXISTS (SELECT 1 FROM show_tags st JOIN all_tags t ON t.id = st.tag_id WHERE st.show_id = s.id AND BINARY t.tag = BINARY '{$tag}')";
}
$sql = show_cards_sql($filter, $expired, $membership, $view === 'show', $home_membership);
$result = mysqli_query($db, $sql);
if (!$result) {
    http_response_code(500);
    echo json_encode(['error' => 'Database query failed']);
    exit;
}
$shows = mysqli_fetch_all($result, MYSQLI_ASSOC);
if ($home_membership !== null) {
    $home = [];
    $favourites = [];
    foreach ($shows as $show) {
        $on_home = (bool) $show['on_home'];
        unset($show['on_home']);
        $show = show_card_description_text($show);
        if ($on_home) $home[] = $show;
        if (isset($favourite_ids[$show['id']])) $favourites[] = $show;
    }
    if ($include_favourite_episodes) {
        try {
            $episodes = favourite_episode_page($db, $favourite_ids, $expired);
        } catch (RuntimeException $error) {
            http_response_code(500);
            echo json_encode(['error' => 'Could not load favourite episodes']);
            exit;
        }
        echo json_encode(['shows' => $home, 'favouriteEpisodes' => $episodes]);
    } else {
        echo json_encode(['shows' => $home, 'favourites' => $favourites]);
    }
    exit;
}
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
if ($view === 'show') {
    require_once(PRIVATE_PATH . '/episode_audio.php');
    $shows = array_map(static function (array $show) use ($slug): array {
        if ($show['slug'] === $slug) {
            $show['latestEpisodeAudioUrl'] = episode_audio_url(
                $show['source'], $slug, $show['latest_episode_id'], $show['mp3']
            );
        }
        unset($show['latest_episode_id']);
        return $show;
    }, $shows);
}
echo json_encode(array_map('show_card_description_text', $shows));
