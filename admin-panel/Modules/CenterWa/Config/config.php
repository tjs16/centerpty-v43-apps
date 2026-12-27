<?php
declare(strict_types=1);
/** CenterWa config. GPL-3.0. Defaults are staging-safe: dry_run ON, nothing live. */
return [
    'version' => env('CENTERWA_VERSION', '0.1.2'),
    'enabled' => filter_var(env('CENTERWA_ENABLED', false), FILTER_VALIDATE_BOOLEAN),
    // Staging safety: keep true until a separate, explicit live approval.
    'dry_run' => filter_var(env('CENTERWA_DRY_RUN', true), FILTER_VALIDATE_BOOLEAN),
    // Extra gate: even with dry_run off, sends stay blocked unless this is true in env.
    'allow_live_send' => filter_var(env('CENTERWA_ALLOW_LIVE_SEND', false), FILTER_VALIDATE_BOOLEAN),
    'gateway_base_url' => env('CENTERWA_GATEWAY_BASE_URL', ''),
    'gateway_api_key' => env('CENTERWA_GATEWAY_API_KEY', ''), // prefer admin settings table; env is fallback for local dev only
    'gateway_api_key_header' => env('CENTERWA_GATEWAY_API_KEY_HEADER', 'X-API-Key'),
    'sender_number' => env('CENTERWA_SENDER_NUMBER', ''), // display/label only in this build; the gateway owns the real sender session
    'otp_enabled' => filter_var(env('CENTERWA_OTP_ENABLED', false), FILTER_VALIDATE_BOOLEAN), // opt-in, default OFF
    // Order-notification events: all OFF by default (owner enables per event in admin).
    'order_events' => [
        'order_placed_customer' => false,
        'order_placed_admin' => false,
        'order_status_changed' => false,
        'order_delivered' => false,
        'delivery_assigned' => false,
    ],
    'webhook_secret' => env('CENTERWA_WEBHOOK_SECRET', ''),
    'default_country_code' => env('CENTERWA_DEFAULT_COUNTRY_CODE', '507'),
    'per_hour_cap' => (int) env('CENTERWA_PER_HOUR_CAP', 30),
    'per_day_cap' => (int) env('CENTERWA_PER_DAY_CAP', 500),
    'min_gap_seconds' => (int) env('CENTERWA_MIN_GAP_SECONDS', 2),
    'otp_per_hour_total' => (int) env('CENTERWA_OTP_PER_HOUR_TOTAL', 45),
    'otp_per_hour_per_phone' => (int) env('CENTERWA_OTP_PER_HOUR_PER_PHONE', 15),
    'otp_per_hour_per_ip' => (int) env('CENTERWA_OTP_PER_HOUR_PER_IP', 15),
    'admin_prefix' => env('CENTERWA_ADMIN_PREFIX', 'admin'),
];
