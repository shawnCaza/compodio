<?php

require_once __DIR__ . '/episode_audio.php';
require_once __DIR__ . '/show_cards.php';
require_once __DIR__ . '/episode_dates.php';

function positive_show_or_episode_id($value): ?int
{
    $id = filter_var($value, FILTER_VALIDATE_INT, ['options' => ['min_range' => 1, 'max_range' => 4294967295]]);
    return $id === false ? null : $id;
}

function favourite_show_ids($value): ?array
{
    if (!is_string($value)) return null;
    $ids = [];
    foreach ($value === '' ? [] : explode(',', $value) as $submitted_id) {
        $id = positive_show_or_episode_id($submitted_id);
        if ($id === null) return null;
        $ids[$id] = true;
    }
    return $ids;
}

function favourite_episode_page(mysqli $db, array $show_ids, string $expired, ?array $before = null): array
{
    if (!$show_ids) return ['episodes' => [], 'nextCursor' => null];

    $ids = implode(',', array_keys($show_ids));
    $playable = playable_episode_condition($expired);
    $freshness = episode_freshness_sql('e');
    $cursor_condition = '';
    if ($before !== null) {
        $date = mysqli_real_escape_string($db, $before['date']);
        $id = $before['id'];
        $cursor_condition = "AND ({$freshness} < '{$date}' OR ({$freshness} = '{$date}' AND e.id < {$id}))";
    }

    $page_size = 40;
    $limit = $page_size + 1;
    $result = $db->query("SELECT e.id, e.ep_date, e.mp3, e.source_title, e.broadcast_date, e.published_at,
            {$freshness} AS feed_date, s.id AS show_id, s.showName,
            s.source, s.slug, s.duration, i.dom_colours, i.sizes
        FROM episodes e
        JOIN shows s ON s.id = e.show_id
        LEFT JOIN show_images i ON i.show_id = s.id AND i.synched = 1
        WHERE e.show_id IN ({$ids}) AND s.canonical_show_id IS NULL
            AND {$playable} {$cursor_condition}
        ORDER BY feed_date DESC, e.id DESC LIMIT {$limit}");
    if (!$result) throw new RuntimeException('Could not load favourite episodes');

    $rows = $result->fetch_all(MYSQLI_ASSOC);
    $next = null;
    if (count($rows) > $page_size) {
        array_pop($rows);
        $last = end($rows);
        $next = ['date' => $last['feed_date'], 'id' => (string) $last['id']];
    }

    $episodes = array_map(static function (array $row): array {
        return [
            'id' => (string) $row['id'],
            ...episode_metadata($row),
            'audioUrl' => episode_audio_url($row['source'], $row['slug'], $row['id'], $row['mp3'], true),
            'show' => [
                'id' => (string) $row['show_id'],
                'showName' => $row['showName'],
                'slug' => $row['slug'],
                'source' => $row['source'],
                'duration' => $row['duration'] === null ? null : (int) $row['duration'],
                'dom_colours' => $row['dom_colours'],
                'sizes' => $row['sizes'],
            ],
        ];
    }, $rows);
    return ['episodes' => $episodes, 'nextCursor' => $next];
}
