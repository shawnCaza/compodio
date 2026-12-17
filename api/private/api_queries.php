<?php

require_once(__DIR__ . '/rolling_archive.php');
require_once(__DIR__ . '/episode_dates.php');

function get_all_shows($now = null)
{

    global $db;
    $expired = [];
    foreach (array_keys(ROLLING_ARCHIVE_SECONDS) as $source) {
        $cutoff = rolling_archive_cutoff($source, $now);
        $expired[] = "(shows.source = '{$source}' AND eps.ep_date <= '{$cutoff}')";
    }
    $expired = implode(' OR ', $expired);
    $latest = latest_episode_id_sql('shows.id');
    $freshness = episode_freshness_sql('eps');
    $sql = "
        SELECT 
        `shows`.`desc`,
        `shows`.`duration`,
        `shows`.`email`,
        `shows`.`ext_link`,
        `shows`.`host`,
        `shows`.`id`,
        `shows`.`internal_link`,
        `shows`.`showName`,
        `shows`.`slug`,
        `shows`.`source`,
        `show_images`.`dom_colours`,
        `show_images`.`sizes`,
        CASE WHEN {$expired}
            THEN NULL ELSE eps.mp3 END AS mp3,
        eps.ep_date AS newestEpDate,
        DATE_FORMAT(eps.published_at, '%Y-%m-%dT%H:%i:%sZ') AS newestPublishedAt,
        `show_tags`.`tagIds`,
        `ext_feed_links`.`extFeeds`

        FROM `shows`

        LEFT JOIN show_images ON `show_images`.`show_id` = `shows`.`id` AND `show_images`.`synched` = 1

        /* Collect all the show tags into an array */
        LEFT JOIN (
        SELECT show_id, JSON_ARRAYAGG(tag_id) AS tagIds
        FROM show_tags GROUP BY show_id
        ) show_tags
        ON `show_tags`.`show_id` = `shows`.`id`

        /* Add array of external podcast feed objects */
        LEFT JOIN (
            SELECT show_id, JSON_ARRAYAGG(JSON_OBJECT('link', link, 'feedType', feedType)) AS extFeeds
            FROM ext_feed_links GROUP BY show_id
        ) ext_feed_links
        ON `ext_feed_links`.`show_id` = `shows`.`id`


        /* Join most recent episode */
        INNER JOIN episodes eps ON eps.id = {$latest}

        WHERE shows.canonical_show_id IS NULL
        ORDER BY {$freshness} DESC, shows.id DESC
    ;";
    $result = mysqli_query($db, $sql);
    confirm_result_set($result);

    return $result;
}


function get_all_tags()
{

    global $db;
    $sql = "SELECT JSON_OBJECTAGG(
                id, 
                JSON_OBJECT(
                    'id', id,
                    'tag', tag,
                    'freq', freq)
                ) as allTags
            from all_tags
            ORDER BY freq
            ;";
    $result = mysqli_query($db, $sql);
    confirm_result_set($result);
    $all_tags = mysqli_fetch_assoc($result); // find first

    mysqli_free_result($result);
    return $all_tags['allTags'];
}

function get_all_ext_feeds()
{

    global $db;
    //table ext_feed_links has columns named: show_id, link, feedType
    //there can be multiple results for a show_id.
    // link, and feedType are unique for each show_id 
    // return a json object from ext_feed_links with the following shape:
    // {show_id:{feedType:link, feedType:link,...},...}
    $sql = "select json_objectagg(show_id, feeds) allExtFeeds
            FROM (
                SELECT show_id, JSON_OBJECTAGG(feedType, link) as feeds
                FROM ext_feed_links GROUP BY show_id
            ) t;";
    $result = mysqli_query($db, $sql);
    confirm_result_set($result);
    $all_tags = mysqli_fetch_assoc($result);

    mysqli_free_result($result);
    return $all_tags['allExtFeeds'];
}
