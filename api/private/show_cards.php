<?php
require_once __DIR__ . '/rolling_archive.php';
require_once __DIR__ . '/episode_dates.php';

function expired_audio_condition($now)
{
    $expired = [];
    foreach (array_keys(ROLLING_ARCHIVE_SECONDS) as $source) {
        $cutoff = rolling_archive_cutoff($source, $now);
        $expired[] = "(s.source = '{$source}' AND e.ep_date <= '{$cutoff}')";
    }
    return implode(' OR ', $expired);
}

function playable_episode_condition($expired)
{
    return "e.ep_date IS NOT NULL AND e.mp3 REGEXP '^https?://[^/[:space:]]+' AND NOT ({$expired})";
}

function curated_show_condition($expired)
{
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
    return "(s.id IN ({$ids}) OR (s.slug IN ('{$slugs}') AND JSON_LENGTH(i.sizes) > 0
        AND e.mp3 IS NOT NULL AND NOT ({$expired})))";
}

function show_cards_sql($filter, $expired, $membership, $include_episode_id = false, $home_membership = null)
{
    $episode_id = $include_episode_id ? 'e.id AS latest_episode_id,' : '';
    $home = $home_membership === null ? '' : "{$home_membership} AS on_home,";
    $latest = latest_episode_id_sql('s.id');
    $freshness = episode_freshness_sql('e');
    return "SELECT s.`desc`, s.duration, s.email, s.ext_link, s.host, s.id, s.internal_link,
        s.showName, s.slug, s.source, i.dom_colours, i.sizes, {$episode_id} {$home}
        CASE WHEN {$expired} THEN NULL ELSE e.mp3 END AS mp3, e.ep_date AS newestEpDate,
        DATE_FORMAT(e.published_at, '%Y-%m-%dT%H:%i:%sZ') AS newestPublishedAt,
        (SELECT JSON_ARRAYAGG(st.tag_id) FROM show_tags st WHERE st.show_id = s.id) AS tagIds,
        (SELECT JSON_ARRAYAGG(JSON_OBJECT('link', f.link, 'feedType', f.feedType)) FROM ext_feed_links f WHERE f.show_id = s.id) AS extFeeds,
        {$membership} AS recommended
        FROM shows s
        JOIN episodes e ON e.id = {$latest}
        LEFT JOIN show_images i ON i.show_id = s.id AND i.synched = 1
        WHERE s.canonical_show_id IS NULL AND {$filter} ORDER BY {$freshness} DESC, s.id DESC";
}
