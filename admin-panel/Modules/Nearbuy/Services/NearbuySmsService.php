<?php

namespace Modules\Nearbuy\Services;

use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

class NearbuySmsService
{
    public const ORDER_RECIPIENTS = ['customer', 'vendor', 'deliveryman', 'admin'];

    public static function send($receiver, $otp = null, ?string $message = null): string
    {
        $config = self::getSettings();

        if (!isset($config) || (int) ($config['status'] ?? 0) !== 1) {
            return 'inactive';
        }

        if ($message === null) {
            $template = $config['otp_template'] ?? 'Your verification code is #OTP#';
            $message = str_replace('#OTP#', (string) $otp, $template);
        }

        if (trim($message) === '') {
            return 'error';
        }

        if (filter_var(env('NEARBUY_MOCK', false), FILTER_VALIDATE_BOOLEAN) && app()->environment('local')) {
            Log::info('NearBuy SMS mock send', ['to' => $receiver, 'message' => $message]);

            return 'success';
        }

        $maxAttempts = max(1, min(5, (int) ($config['max_attempts'] ?? config('nearbuy.max_attempts', 2))));
        $lastResult = 'error';

        for ($attempt = 1; $attempt <= $maxAttempts; $attempt++) {
            [$lastResult, $retryable] = self::dispatch($config, $receiver, $message);

            if ($lastResult === 'success' || !$retryable) {
                return $lastResult;
            }

            if ($attempt < $maxAttempts) {
                Log::warning('NearBuy SMS transient failure, retrying', [
                    'to' => $receiver,
                    'attempt' => $attempt,
                    'max_attempts' => $maxAttempts,
                ]);
                // Short linear backoff (0.5s, 1s, …) — kept small because order
                // notifications are dispatched synchronously in the request.
                usleep($attempt * 500_000);
            }
        }

        return $lastResult;
    }

    /**
     * Single HTTP attempt.
     *
     * @return array{0: string, 1: bool} [result, isRetryable]
     */
    private static function dispatch(array $config, $receiver, string $message): array
    {
        try {
            $curl = curl_init();

            curl_setopt_array($curl, [
                CURLOPT_URL => config('nearbuy.api_url', 'https://nearbuymarts.com/api/create-message'),
                CURLOPT_RETURNTRANSFER => true,
                CURLOPT_ENCODING => '',
                CURLOPT_MAXREDIRS => 10,
                CURLOPT_TIMEOUT => 30,
                CURLOPT_CONNECTTIMEOUT => 10,
                CURLOPT_FOLLOWLOCATION => true,
                CURLOPT_HTTP_VERSION => CURL_HTTP_VERSION_1_1,
                CURLOPT_CUSTOMREQUEST => 'POST',
                CURLOPT_POSTFIELDS => [
                    'appkey' => $config['appkey'] ?? '',
                    'authkey' => $config['authkey'] ?? '',
                    'to' => $receiver,
                    'message' => $message,
                    'sandbox' => self::resolveSandboxFlag($config),
                ],
            ]);

            $response = curl_exec($curl);
            $httpCode = (int) curl_getinfo($curl, CURLINFO_HTTP_CODE);
            $curlError = curl_error($curl);
            $curlErrno = curl_errno($curl);
            curl_close($curl);

            if ($curlError) {
                Log::warning('NearBuy SMS cURL error', ['error' => $curlError, 'errno' => $curlErrno, 'to' => $receiver]);

                // Only retry failures that happened before the request could have
                // been delivered (DNS / connect / TLS handshake). A timeout after
                // the request was sent is ambiguous — retrying it is the main way
                // a recipient ends up with duplicate WhatsApp messages — so treat
                // it as final.
                $preSendErrors = [
                    CURLE_COULDNT_RESOLVE_PROXY,
                    CURLE_COULDNT_RESOLVE_HOST,
                    CURLE_COULDNT_CONNECT,
                    CURLE_SSL_CONNECT_ERROR,
                ];

                return ['error', in_array($curlErrno, $preSendErrors, true)];
            }

            // 5xx and 429 are transient; 4xx (bad key, bad number) are not.
            $retryable = $httpCode === 0 || $httpCode === 429 || $httpCode >= 500;

            return [self::parseResponse($response, $httpCode), $retryable];
        } catch (\Exception $exception) {
            Log::warning('NearBuy SMS exception', ['message' => $exception->getMessage(), 'to' => $receiver]);

            return ['error', true];
        }
    }

    public static function isActive(): bool
    {
        $config = self::getSettings();

        return isset($config) && (int) ($config['status'] ?? 0) === 1;
    }

    public static function isOtpEnabled(): bool
    {
        $config = self::getSettings();

        if (!isset($config) || (int) ($config['status'] ?? 0) !== 1) {
            return false;
        }

        return (int) ($config['otp_status'] ?? 1) === 1;
    }

    public static function sendOrderNotification($receiver, string $message): string
    {
        return self::send($receiver, null, $message);
    }

    public static function isOrderNotificationEnabled(string $recipient): bool
    {
        $config = self::getSettings();

        if (!isset($config) || (int) ($config['status'] ?? 0) !== 1) {
            return false;
        }

        if (!in_array($recipient, self::ORDER_RECIPIENTS, true)) {
            return false;
        }

        $recipientKey = "order_whatsapp_{$recipient}";

        return (int) ($config['order_whatsapp_status'] ?? 1) === 1
            && (int) ($config[$recipientKey] ?? 1) === 1;
    }

    public static function getSettings(): ?array
    {
        $config = DB::table('addon_settings')
            ->where('key_name', 'nearbuy')
            ->where('settings_type', 'sms_config')
            ->first();

        if (isset($config) && !is_null($config->live_values)) {
            return json_decode($config->live_values, true);
        }

        return null;
    }

    private static function resolveSandboxFlag(array $config): string
    {
        $sandbox = $config['sandbox'] ?? false;

        if (is_string($sandbox)) {
            return in_array(strtolower($sandbox), ['1', 'true', 'yes'], true) ? 'true' : 'false';
        }

        return $sandbox ? 'true' : 'false';
    }

    private static function parseResponse($response, int $httpCode): string
    {
        if ($httpCode < 200 || $httpCode >= 300) {
            Log::warning('NearBuy SMS HTTP error', ['http_code' => $httpCode, 'response' => $response]);

            return 'error';
        }

        if (!is_string($response) || trim($response) === '') {
            return 'success';
        }

        $decoded = json_decode($response, true);

        if (json_last_error() === JSON_ERROR_NONE && is_array($decoded)) {
            if (self::responseIndicatesFailure($decoded)) {
                Log::warning('NearBuy SMS API error', ['response' => $decoded]);

                return 'error';
            }

            return 'success';
        }

        $normalized = strtolower(trim($response));

        if (str_contains($normalized, 'error') || str_contains($normalized, 'fail')) {
            Log::warning('NearBuy SMS textual error', ['response' => $response]);

            return 'error';
        }

        return 'success';
    }

    private static function responseIndicatesFailure(array $decoded): bool
    {
        foreach (['error', 'errors', 'failed', 'failure'] as $key) {
            if (!empty($decoded[$key])) {
                return true;
            }
        }

        if (isset($decoded['success']) && filter_var($decoded['success'], FILTER_VALIDATE_BOOLEAN) === false) {
            return true;
        }

        if (isset($decoded['status'])) {
            $status = strtolower((string) $decoded['status']);

            if (in_array($status, ['error', 'failed', 'fail', 'false', '0'], true)) {
                return true;
            }
        }

        return false;
    }
}
