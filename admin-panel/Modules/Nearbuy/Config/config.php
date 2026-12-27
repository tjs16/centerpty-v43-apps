<?php

return [
    'name' => 'Nearbuy',
    'api_url' => env('NEARBUY_API_URL', 'https://nearbycg.uk/api/create-message'),

    // Total send attempts (1 = no retry) when the gateway fails transiently
    // (connection error / timeout / HTTP 429 / 5xx). 4xx responses are not retried.
    'max_attempts' => (int) env('NEARBUY_MAX_ATTEMPTS', 2),
];
