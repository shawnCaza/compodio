<?php

$path = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
if ($_SERVER['HTTP_HOST'] === 'www.google-analytics.com'
    && $_SERVER['REQUEST_METHOD'] === 'POST'
    && in_array($path, ['/debug/mp/collect', '/mp/collect'], true)
) {
    http_response_code(204);
    return;
}

if ($path === '/archives/128/20250101.10.00-11.00.mp3'
    && ($_SERVER['HTTP_RANGE'] ?? '') === 'bytes=0-1'
) {
    http_response_code(206);
    header('Content-Type: audio/mpeg');
    header('Content-Range: bytes 0-1/100');
    echo 'ID';
    return;
}

http_response_code(404);
