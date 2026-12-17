<?php

function episode_freshness_sql(string $alias): string
{
    $legacy = "{$alias}.ep_date";
    return "COALESCE({$alias}.published_at, CONVERT_TZ({$legacy}, 'America/Toronto', '+00:00'), {$legacy})";
}

function latest_episode_id_sql(string $show_id): string
{
    $freshness = episode_freshness_sql('latest');
    return "(SELECT latest.id FROM episodes latest WHERE latest.show_id = {$show_id}
        AND latest.ep_date IS NOT NULL ORDER BY {$freshness} DESC, latest.id DESC LIMIT 1)";
}

function episode_metadata(array $row): array
{
    return [
        'date' => $row['ep_date'],
        'title' => $row['source_title'],
        'broadcastDate' => $row['broadcast_date'],
        'publishedAt' => episode_publication_iso($row['published_at']),
    ];
}

function episode_publication_iso(?string $published_at): ?string
{
    return $published_at === null ? null : str_replace(' ', 'T', $published_at) . 'Z';
}

function episode_calendar_date(array $episode): string
{
    if ($episode['broadcast_date'] !== null) {
        return $episode['broadcast_date'];
    }
    $published = episode_publication_iso($episode['published_at']);
    if ($published !== null) {
        return (new DateTimeImmutable($published))->setTimezone(new DateTimeZone('America/Toronto'))->format('Y-m-d');
    }
    return substr($episode['ep_date'] ?? '', 0, 10);
}

function episode_rss_publication_date(array $episode): string
{
    $value = episode_publication_iso($episode['published_at']) ?? $episode['ep_date'];
    if (!$value || !($date = date_create_immutable($value, new DateTimeZone('America/Toronto')))) {
        return '';
    }
    return $date->setTimezone(new DateTimeZone('UTC'))->format('D, d M Y H:i:s +0000');
}
