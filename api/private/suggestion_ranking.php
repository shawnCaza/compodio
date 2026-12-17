<?php

const TAG_CLICK_WEIGHT = 24;

function audience_seeds($interests, $current)
{
    uasort($interests, static function ($a, $b) {
        return ($b['weight'] <=> $a['weight']) ?: strcmp($b['recent'], $a['recent']);
    });
    $seeds = array_slice($interests, 0, 5, true);
    if ($current && !isset($seeds[$current])) {
        array_pop($seeds);
        $seeds[$current] = $interests[$current];
    }
    return $seeds;
}

// Resolve equal scores using the most recent contributing interaction.
function add_suggestion_score(&$scores, $key, $points, $recent)
{
    $scores[$key] = [
        'points' => ($scores[$key]['points'] ?? 0) + $points,
        'recent' => max($recent, $scores[$key]['recent'] ?? ''),
    ];
}

function sorted_suggestion_ids($scores)
{
    uasort($scores, static function ($a, $b) {
        return ($b['points'] <=> $a['points']) ?: strcmp($b['recent'], $a['recent']);
    });
    return array_keys($scores);
}

function listen_interest_weight(int $episodes, int $seconds): float
{
    return 30 + min(4, $episodes - 1) + 4 * log(1 + $seconds / 60, 2);
}

function theme_scores($interests, $tagRows)
{
    $byShow = [];
    foreach ($tagRows as $row) {
        $byShow[$row['show_id']][] = $row['tag_id'];
    }
    $themes = [];
    $support = [];
    foreach ($byShow as $id => $tags) {
        $points = $interests[$id]['weight'] / count($tags);
        foreach ($tags as $tag) {
            // A shared tag gains extra weight for each additional distinct show.
            $bonus = isset($support[$tag]) ? 3 : 0;
            $support[$tag] = true;
            add_suggestion_score($themes, $tag, $points + $bonus, $interests[$id]['recent']);
        }
    }
    return $themes;
}

function select_suggestions($candidates, $audience, $themes, $curatedOnly)
{
    $tags = [];
    $curated = [];
    foreach ($candidates as $id => $candidate) {
        foreach (json_decode($candidate['tagIds'] ?? '[]', true) as $tag) {
            if (isset($themes[$tag])) {
                add_suggestion_score($tags, $id, $themes[$tag]['points'], $themes[$tag]['recent']);
            }
        }
        if ($candidate['recommended']) $curated[] = $id;
    }
    shuffle($curated);
    if ($curatedOnly) return array_slice($curated, 0, 15);

    $audience = array_intersect_key($audience, $candidates);
    $picks = array_slice(sorted_suggestion_ids($audience), 0, 6);
    $matches = array_slice(array_diff(sorted_suggestion_ids($tags), $picks), 0, 12 - count($picks));
    $defaults = array_slice(array_diff($curated, $picks, $matches), 0, 12 - count($picks) - count($matches));
    $remaining = array_values(array_diff(array_keys($candidates), $picks, $matches, $defaults));
    shuffle($remaining);
    $discovery = array_slice($remaining, 0, 15 - count($picks) - count($matches) - count($defaults));

    $groups = [$picks, array_merge($matches, $defaults), $discovery];
    $result = [];
    for ($i = 0; $i < max(array_map('count', $groups)); $i++) {
        foreach ($groups as $group) {
            if (isset($group[$i])) $result[] = $group[$i];
        }
    }
    return $result;
}
