<?php

const CKUT_ARCHIVE_ORIGIN = 'https://archives.ckut.ca';

function ckut_archive_filename(?string $url): ?string
{
    $pattern = '~^https://archives\.ckut\.ca/(?:archives/)?128/(\d{8}\.\d{2}\.\d{2}(?:\.\d{2})?-\d{2}\.\d{2}(?:\.\d{2})?\.mp3)$~D';
    return preg_match($pattern, $url ?? '', $matches) ? $matches[1] : null;
}

function ckut_redirect_enabled(string $slug): bool
{
    $setting = getenv('CKUT_MEDIA_SHOWS');
    $shows = $setting === false ? 'ckut-the-montreal-sessions,ckut-international-radio-report' : $setting;
    return $shows === '*' || in_array($slug, array_map('trim', explode(',', $shows)), true);
}

function ckut_enclosure_url(int $episode_id): string
{
    $origin = getenv('CKUT_MEDIA_ORIGIN') ?: 'https://api.compodio.com';
    return rtrim($origin, '/') . "/media/ckut/{$episode_id}.mp3";
}

function ckut_probe_audio(string $url, int $timeout_ms): bool
{
    $headers = [];
    $bytes = 0;
    $request = curl_init($url);
    curl_setopt_array($request, [
        CURLOPT_RANGE => '0-1',
        CURLOPT_CONNECTTIMEOUT_MS => min(1500, $timeout_ms),
        CURLOPT_TIMEOUT_MS => $timeout_ms,
        CURLOPT_FOLLOWLOCATION => false,
        CURLOPT_HEADERFUNCTION => static function ($request, string $line) use (&$headers): int {
            $field = explode(':', $line, 2);
            if (count($field) === 2) {
                $headers[strtolower($field[0])] = trim($field[1]);
            }
            return strlen($line);
        },
        CURLOPT_WRITEFUNCTION => static function ($request, string $chunk) use (&$bytes): int {
            $bytes += strlen($chunk);
            return $bytes <= 2 ? strlen($chunk) : 0;
        },
    ]);
    $success = curl_exec($request);
    $status = curl_getinfo($request, CURLINFO_RESPONSE_CODE);
    curl_close($request);

    return $success && $status === 206 && $bytes === 2
        && strcasecmp(trim(explode(';', $headers['content-type'] ?? '')[0]), 'audio/mpeg') === 0
        && preg_match('~^bytes 0-1/([0-9]+)$~iD', $headers['content-range'] ?? '', $range)
        && (int) $range[1] >= 2;
}

function ckut_ready_audio_url(string $filename): ?string
{
    $deadline = hrtime(true) + 10_000_000_000;
    $remaining_ms = static fn (): int => (int) floor(($deadline - hrtime(true)) / 1_000_000);
    $direct_url = CKUT_ARCHIVE_ORIGIN . "/archives/128/{$filename}";
    if (ckut_probe_audio($direct_url, 2500)) {
        return $direct_url;
    }

    // The first request can generate the file and return 200 without audio headers.
    $generation_timeout_ms = min(4000, $remaining_ms());
    if ($generation_timeout_ms <= 0) {
        return null;
    }
    $request = curl_init(CKUT_ARCHIVE_ORIGIN . "/128/{$filename}");
    curl_setopt_array($request, [
        CURLOPT_NOBODY => true,
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_CONNECTTIMEOUT_MS => min(1500, $generation_timeout_ms),
        CURLOPT_TIMEOUT_MS => $generation_timeout_ms,
        CURLOPT_FOLLOWLOCATION => false,
    ]);
    curl_exec($request);
    curl_close($request);

    while (($timeout_ms = min(2500, $remaining_ms())) > 0) {
        $probe_started = hrtime(true);
        if (ckut_probe_audio($direct_url, $timeout_ms)) {
            return $direct_url;
        }
        $wait_ms = max(0, 1000 - (int) ((hrtime(true) - $probe_started) / 1_000_000));
        if ($remaining_ms() <= $wait_ms) {
            break;
        }
        if ($wait_ms > 0) {
            usleep($wait_ms * 1000);
        }
    }
    return null;
}
