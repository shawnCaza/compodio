<?php

require_once __DIR__ . '/ckut_audio.php';

function episode_audio_url(string $source, ?string $slug, int $episode_id, ?string $url, bool $for_website = false): ?string
{
    if ($url === null || $url === '') {
        return null;
    }

    if ($source === 'ckut' && ($for_website || ckut_redirect_enabled($slug ?? '')) && ckut_archive_filename($url) !== null) {
        return ckut_enclosure_url($episode_id);
    }

    if (in_array($source, [
        'cjlo', 'rinse', 'rinse-france', 'swu', 'kool', 'wwoz', 'wmbr', 'cfro',
        'wcbn', 'ckdu', 'kgnu', 'refuge', 'cfrc', '4zzz', 'kfai', 'uchile', 'blau', 'radioz', 'radiox', 'bermudafunk', 'wfmu', 'threed', 'wzbc', 'kzsu', 'lyl', 'rdl',
    ], true)) {
        return $url;
    }

    return str_replace('%3A', ':', implode('/', array_map('rawurlencode', explode('/', $url))));
}
