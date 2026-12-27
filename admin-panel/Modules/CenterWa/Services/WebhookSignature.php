<?php
declare(strict_types=1);
namespace Modules\CenterWa\Services;
/** HMAC-SHA256 signing/verification for gateway webhooks. Header: X-CenterWa-Signature: sha256=<hex>. GPL-3.0. */
final class WebhookSignature {
    public static function sign(string $payload, string $secret): string {
        if ($secret === '') throw new \InvalidArgumentException('webhook secret is empty');
        return 'sha256='.hash_hmac('sha256', $payload, $secret);
    }
    public static function verify(string $payload, string $signatureHeader, string $secret): bool {
        if ($secret === '' || $signatureHeader === '') return false;
        $expected = self::sign($payload, $secret);
        return hash_equals($expected, trim($signatureHeader));
    }
}
