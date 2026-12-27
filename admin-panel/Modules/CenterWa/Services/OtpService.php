<?php
declare(strict_types=1);
namespace Modules\CenterWa\Services;
/**
 * OTP send/verify via the CenterWa gateway. The plugin never generates or
 * logs the plaintext code: the gateway issues a hashed, expiring code and
 * delivers it over WhatsApp; this service only relays send/verify calls.
 * GPL-3.0 original CenterWa code.
 */
final class OtpService {
    public function __construct(private GatewayClient $client, private string $defaultCountryCode = '507') {}
    /** @return array{ok:bool,status:int,body:array,otp_id:?string,expires_at:?string} */
    public function send(string $phone): array {
        $to = PhoneNormalizer::normalize($phone, $this->defaultCountryCode);
        $res = $this->client->sendOtp($to);
        $body = is_array($res['body'] ?? null) ? $res['body'] : [];
        return ['ok' => (bool)$res['ok'], 'status' => (int)$res['status'], 'body' => $body,
                'otp_id' => isset($body['otp_id']) ? (string)$body['otp_id'] : null,
                'expires_at' => isset($body['expires_at']) ? (string)$body['expires_at'] : null];
    }
    public function verify(?string $otpId, string $phone, string $code): bool {
        $to = PhoneNormalizer::normalize($phone, $this->defaultCountryCode);
        $res = $this->client->verifyOtp($otpId, $to, $code);
        return (bool)($res['ok'] ?? false);
    }
}
