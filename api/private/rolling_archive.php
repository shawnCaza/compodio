<?php

const ROLLING_ARCHIVE_SECONDS = [
    'wwoz' => 14 * 24 * 60 * 60,
    'wmbr' => 14 * 24 * 60 * 60,
    'cfro' => 90 * 24 * 60 * 60,
    'wcbn' => 14 * 24 * 60 * 60,
    'kgnu' => 14 * 24 * 60 * 60,
    'cfrc' => 42 * 24 * 60 * 60,
    'kfai' => 14 * 24 * 60 * 60,
    'blau' => 7 * 24 * 60 * 60,
    'radioz' => 7 * 24 * 60 * 60,
    'radiox' => 7 * 24 * 60 * 60,
    'bermudafunk' => 7 * 24 * 60 * 60,
    'threed' => 28 * 24 * 60 * 60,
    'wzbc' => 14 * 24 * 60 * 60,
    'kzsu' => 14 * 24 * 60 * 60,
];

function uses_rolling_archive($source)
{
    return isset(ROLLING_ARCHIVE_SECONDS[$source]);
}

function rolling_archive_cutoff($source, $now = null)
{
    $cutoff = ($now ?? time()) - ROLLING_ARCHIVE_SECONDS[$source];
    $toronto = new DateTimeZone('America/Toronto');
    $local = (new DateTimeImmutable('@' . $cutoff))->setTimezone($toronto);
    $earlier = (new DateTimeImmutable('@' . ($cutoff - 3600)))->setTimezone($toronto);
    // Keep that hour expired once the cutoff has crossed it the first time.
    if ($local->format('Y-m-d H') === $earlier->format('Y-m-d H')) {
        return $local->modify('+1 hour')->format('Y-m-d H:00:00');
    }
    return $local->format('Y-m-d H:i:s');
}
