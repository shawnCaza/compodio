<?php

function expectApi(bool $condition, string $message): void
{
    if (!$condition) {
        throw new RuntimeException($message);
    }
}

function requestApi(string $path, int $expectedStatus = 200, string $method = 'GET'): array
{
    $headers = [];
    $request = curl_init('http://localhost' . $path);
    curl_setopt_array($request, [
        CURLOPT_CUSTOMREQUEST => $method,
        CURLOPT_NOBODY => $method === 'HEAD',
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_TIMEOUT => 20,
        CURLOPT_HEADERFUNCTION => static function ($handle, string $line) use (&$headers): int {
            if (str_contains($line, ':')) {
                [$name, $value] = explode(':', $line, 2);
                $headers[strtolower($name)] = trim($value);
            }
            return strlen($line);
        },
    ]);
    $body = curl_exec($request);
    expectApi($body !== false, "{$method} {$path} failed: " . curl_error($request));
    $status = curl_getinfo($request, CURLINFO_RESPONSE_CODE);
    expectApi($status === $expectedStatus, "{$method} {$path} returned {$status}, expected {$expectedStatus}");
    return [$body, $headers];
}

[$body] = requestApi('/get_all_shows.php');
$shows = json_decode($body, true, flags: JSON_THROW_ON_ERROR);
expectApi(count($shows) === 1 && $shows[0]['id'] === '101' && $shows[0]['showName'] === 'Fixture & Radio',
    'Unexpected show catalog: ' . $body);

$mediaUrl = 'http://localhost/media/ckut/201.mp3';
[$body, $headers] = requestApi('/get_show_episodes.php?showId=101');
expectApi(str_starts_with($headers['content-type'] ?? '', 'application/json'), 'Expected JSON episode response.');
$result = json_decode($body, true, flags: JSON_THROW_ON_ERROR);
expectApi($result['hasMore'] === false && count($result['episodes']) === 2, 'Expected two episodes.');
expectApi($result['episodes'][0] === [
    'id' => '201',
    'date' => '2025-01-01 10:00:00',
    'title' => 'First & Loud',
    'broadcastDate' => null,
    'publishedAt' => '2025-01-01T15:00:00Z',
    'audioUrl' => $mediaUrl,
], 'Unexpected episode fields or values.');
requestApi('/get_show_episodes.php?showId=invalid', 400);

[$body, $headers] = requestApi('/feed/101/fixture-radio');
expectApi(str_starts_with($headers['content-type'] ?? '', 'application/rss+xml'), 'Expected RSS.');
$rss = simplexml_load_string($body, options: LIBXML_NONET);
expectApi($rss !== false && $rss->getName() === 'rss', 'Expected valid RSS XML.');
expectApi((string) $rss->channel->title === 'Fixture & Radio' && count($rss->channel->item) === 2,
    'The feed should contain the show title and both episodes.');
expectApi((string) $rss->channel->item[0]->title === 'First & Loud'
    && (string) $rss->channel->item[0]->enclosure['url'] === $mediaUrl, 'Unexpected first RSS item.');

[, $headers] = requestApi('/feed/102/fixture-alias', 301);
expectApi(($headers['location'] ?? '') === 'http://localhost/feed/101/fixture-radio', 'Unexpected canonical URL.');
requestApi('/feed/999/missing-show', 404);

foreach (['GET', 'HEAD'] as $method) {
    [, $headers] = requestApi('/media/ckut/201.mp3', 307, $method);
    expectApi(($headers['location'] ?? '') === 'https://archives.ckut.ca/archives/128/20250101.10.00-11.00.mp3',
        "Unexpected CKUT {$method} redirect.");
}
requestApi('/media/ckut/999.mp3', 404);
[, $headers] = requestApi('/media/ckut/202.mp3', 503);
expectApi(($headers['retry-after'] ?? '') === '15', 'Expected a 15-second retry delay.');

echo "JSON endpoints, RSS feeds and CKUT redirects passed.\n";
