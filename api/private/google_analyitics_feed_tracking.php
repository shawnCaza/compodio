<?php

/**
 * Test the Google Analytics tracking manually
 * Call this function directly to test GA tracking
 */
function testGaTracking()
{
    trackFeedRequest('test-feed', 'Test User Agent', '127.0.0.1');
    return "Test tracking request sent. Check server logs for details.";
}

/**
 * Track a feed request in Google Analytics
 */
function trackFeedRequest($feedName, $userAgent, $ipAddress)
{
    $clientId = md5($ipAddress . $userAgent);
    $measurementId = getenv('RSS_GA_MEASUREMENT_ID');
    $apiSecret = getenv('RSS_GA_API_SECRET');

    // Debug environment variables
    error_log("GA Measurement ID: " . ($measurementId ?: 'Not set'));
    error_log("GA API Secret: " . ($apiSecret ? 'Is set (not showing for security)' : 'Not set'));

    $postData = [
        'client_id' => $clientId,
        'ip_override' => $ipAddress,
        'events' => [
            [
                'name' => 'feed_request',
                'params' => [
                    'feed_name' => $feedName,
                    'user_agent' => $userAgent,
                    'engagement_time_msec' => 1,

                ]
            ]
        ]
    ];

    // Debug the payload
    $jsonPayload = json_encode($postData);
    error_log("GA Payload: " . $jsonPayload);

    // Debug the URL
    $url = "https://www.google-analytics.com/mp/collect?measurement_id={$measurementId}&api_secret={$apiSecret}";
    error_log("GA URL: " . str_replace($apiSecret, '[SECRET]', $url));

    $ch = curl_init();
    curl_setopt($ch, CURLOPT_URL, $url);
    curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
    curl_setopt($ch, CURLOPT_POST, true);
    curl_setopt($ch, CURLOPT_POSTFIELDS, $jsonPayload);
    curl_setopt($ch, CURLOPT_HTTPHEADER, ['Content-Type: application/json']);

    // Add additional debugging options
    curl_setopt($ch, CURLOPT_VERBOSE, true);
    $verbose = fopen('php://temp', 'w+');
    curl_setopt($ch, CURLOPT_STDERR, $verbose);

    // Try the debug endpoint first
    curl_setopt($ch, CURLOPT_URL, "https://www.google-analytics.com/debug/mp/collect?measurement_id={$measurementId}&api_secret={$apiSecret}");
    $debugResponse = curl_exec($ch);

    // Get curl error if any
    $curlError = curl_errno($ch) ? 'cURL Error: ' . curl_error($ch) : 'No cURL errors';
    $httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);

    // Get verbose information
    rewind($verbose);
    $verboseLog = stream_get_contents($verbose);

    // Log debug info
    error_log("GA Debug Response: " . $debugResponse);
    error_log("cURL Status: " . $curlError);
    error_log("HTTP Code: " . $httpCode);
    error_log("Verbose Log: " . $verboseLog);

    // Now try the regular endpoint
    curl_setopt($ch, CURLOPT_URL, $url);
    $response = curl_exec($ch);

    // Log the real response
    error_log("GA Response: " . ($response ?: 'Empty response (expected for successful GA hits)'));
    curl_close($ch);
}
