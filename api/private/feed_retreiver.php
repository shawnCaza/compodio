<?php

header('Content-type: application/rss+xml; charset=utf-8');
// echo '<?xml-stylesheet type="text/css" href="/podcasting/includes/style/rss-style.css"

if (isset($_GET['id'])) {
    require_once(PRIVATE_PATH . '/feed_queries.php');
    require_once(PRIVATE_PATH . '/episode_audio.php');
    $show_id = $_GET['id'];

    $show = get_show_by_id($show_id);
    if ($show === null) {
        http_response_code(404);
        return;
    }
    if (!empty($show['canonical_show_id'])) {
        $canonical = get_show_by_id((int)$show['canonical_show_id']);
        $feed_base = rtrim(getenv('PUBLIC_FEED_URL') ?: (isset($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off' ? 'https://' : 'http://') . $_SERVER['HTTP_HOST'] . '/feed', '/');
        header('Location: ' . $feed_base . '/' . $canonical['id'] . '/' . rawurlencode($canonical['slug']), true, 301);
        return;
    }
    $episodes = get_eps_by_show_id($show_id, $show['source'], in_array($show['slug'], ['cfru-cfru-live', 'cfru-cfru-live-broadcasts'], true));
    $rolling_archive = uses_rolling_archive($show['source']);
    $encoded_show_link = htmlspecialchars($show['internal_link'], ENT_QUOTES | ENT_XML1, 'UTF-8');
    require_once(PRIVATE_PATH . '/description_text.php');
    $show_desc = htmlentities(show_description_text($show['desc']) ?? '', ENT_XML1, 'UTF-8');
    $host = htmlentities($show['host'] ?? '', ENT_XML1, 'UTF-8');
    $show_name = htmlentities($show['showName'], ENT_XML1, 'UTF-8');
    $show_email = htmlspecialchars($show['email'] ?? '', ENT_QUOTES | ENT_XML1, 'UTF-8');
    $show_image = htmlspecialchars($show['img'] ?? '', ENT_QUOTES | ENT_XML1, 'UTF-8');
    $use_ckut_redirect = $show['source'] === 'ckut' && ckut_redirect_enabled($show['slug']);

    require_once(PRIVATE_PATH . '/google_analyitics_feed_tracking.php');
    trackFeedRequest($show_name, $_SERVER['HTTP_USER_AGENT'] ?? '', $_SERVER['REMOTE_ADDR']);

    ob_start();
    if ($rolling_archive) {
        echo "<?xml version='1.0' encoding='UTF-8'?>\n";
    }
    // channel details
    echo "<rss version='2.0' 
        xmlns:atom='http://www.w3.org/2005/Atom'
        xmlns:itunes='http://www.itunes.com/dtds/podcast-1.0.dtd'>
        <channel>
            <title>{$show_name}</title>
            <description>{$show_desc}</description>
            <link>{$encoded_show_link}</link>
            <docs>http://blogs.law.harvard.edu/tech/rss</docs>
            <itunes:author>{$host}</itunes:author>
            
            <itunes:owner>
                <itunes:name>{$show['source']}</itunes:name>
                <itunes:email>{$show_email}</itunes:email>
            </itunes:owner>";
    if ($show_image !== '') {
        echo "<itunes:image href='{$show_image}'></itunes:image>";
    }

    $episodes_per_day = array_count_values(array_map('episode_calendar_date', $episodes));
    foreach ($episodes as $ep) {
        $ep_date = episode_rss_publication_date($ep);
        $calendar_date = episode_calendar_date($ep);
        $ep_title = '';
        if ($calendar_date !== '') {
            $clock = $ep['broadcast_time'] ?? ($ep['published_at'] === null ? substr($ep['ep_date'], 11) : '');
            $date_label = new DateTimeImmutable(trim("{$calendar_date} {$clock}"), new DateTimeZone('UTC'));
            $ep_title = $date_label->format($clock !== '' && $episodes_per_day[$calendar_date] > 1 ? 'gA M j, Y' : 'M j, Y');
        }
        if ($show['source'] === 'wwoz' && empty($ep['original_name']) && !empty($ep['broadcast_host'])) {
            $edition_host = htmlspecialchars($ep['broadcast_host'], ENT_QUOTES | ENT_XML1, 'UTF-8');
            $ep_title .= " – {$edition_host}";
        }

        if (!empty($ep['original_name'])) {
            $ep_title = htmlspecialchars($ep['original_name'], ENT_QUOTES | ENT_XML1, 'UTF-8') . ' – ' . $ep_title;
        }
        if ($ep['source_title'] !== null) {
            $ep_title = htmlspecialchars($ep['source_title'], ENT_QUOTES | ENT_XML1 | ENT_SUBSTITUTE | ENT_DISALLOWED, 'UTF-8');
        }
        $guid_slug = $ep['original_slug'] ?? $show['slug'];
        $ai_disclaimer = "[*** This description was auto-generated using AI. It's guaranteed to be *incorrect* on some level. We hope it's more useful than harmful. ***]";

        $ep_summary = (!empty($ep['ai_desc'])) ? "<br/><br/>" . nl2br(htmlentities($ep['ai_desc'], ENT_XML1, 'UTF-8')) . "<br/><br/>" .  $ai_disclaimer : '';

        $ep_desc = "{$show_name} for {$ep_title}{$ep_summary}";

        $mp3_url = episode_audio_url($show['source'], $show['slug'], $ep['id'], $ep['mp3']);
        $encoded_mp3_link = htmlspecialchars($mp3_url ?? '', ENT_QUOTES | ENT_XML1, 'UTF-8');
        $enclosure_type = $show['source'] === 'radioz' ? 'audio/mp4' : 'audio/mpeg';
        $file_size = $use_ckut_redirect ? max(0, (int) $ep['file_size']) : $ep['file_size'];
        $duration = $show['duration'] === null ? '' : "<itunes:duration>{$show['duration']}</itunes:duration>";
        echo "<item>
                <title>{$ep_title}</title>
                <enclosure url='{$encoded_mp3_link}' length='{$file_size}' type='{$enclosure_type}'></enclosure>
                <description><![CDATA[{$ep_desc}]]></description>
                <guid isPermaLink='false'>{$guid_slug}-{$ep['id']}'</guid>
                {$duration}
                <pubDate>{$ep_date}</pubDate>
             </item>
             ";

    }

    echo "</channel>
    </rss>";
    $feed = ob_get_clean();
    $etag = '"' . hash('sha256', $feed) . '"';
    header('ETag: ' . $etag);
    if ($rolling_archive) {
        header('Cache-Control: no-cache');
        foreach (explode(',', $_SERVER['HTTP_IF_NONE_MATCH'] ?? '') as $validator) {
            $validator = trim($validator);
            if ($validator === '*' || $validator === $etag || $validator === 'W/' . $etag) {
                http_response_code(304);
                return;
            }
        }
    }
    echo $feed;
}
