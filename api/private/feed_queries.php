<?php

require_once(__DIR__ . '/rolling_archive.php');
require_once(__DIR__ . '/episode_dates.php');

function get_show_by_id($show_id){

    global $db;
    $sql = "select * from `shows`
            where id = {$show_id}";
    $result = mysqli_query($db, $sql);
    confirm_result_set($result);
    $show = mysqli_fetch_assoc($result); // find first


    mysqli_free_result($result);
    return $show;

}

function get_eps_by_show_id($show_id, $source = null, $full_archive = false){

    global $db;
    $availability = uses_rolling_archive($source) ? " AND episodes.ep_date > '" . rolling_archive_cutoff($source) . "'" : "";
    $limit = $full_archive ? '' : 'LIMIT 100';
    $freshness = episode_freshness_sql('episodes');
    $sql = "SELECT episodes.*, original.showName AS original_name, original.slug AS original_slug
    FROM episodes LEFT JOIN shows original ON original.id = episodes.original_show_id
    WHERE episodes.show_id = {$show_id}{$availability}
    ORDER BY {$freshness} DESC, episodes.id DESC {$limit}";
    $result = mysqli_query($db, $sql);
    confirm_result_set($result);
    
    return $result->fetch_all(MYSQLI_ASSOC);

}
///// alert subs stats admin page

function get_subscription_status_counts(){

    global $db;
    $sql = "SELECT status, count(*) as count FROM alert_subs GROUP BY status";
    $result = mysqli_query($db, $sql);
    confirm_result_set($result);

    return $result;

}
