<?php
declare(strict_types=1);
namespace Modules\CenterWa\Services;
/**
 * Thin client for the CenterWa gateway HTTP contract.
 * Supports optional sender_ids for multi-number rotation and custom OTP templates.
 * Transport is injectable for tests. Original CenterWa code, GPL-3.0.
 */
final class GatewayClient {
    /** @var callable(string,string,array<string,string>,string):array{status:int,body:string} */
    private $transport;
    /** @var array<string,mixed> dash-saved global send options forwarded to the gateway */
    private array $sendOptions = [];
    public function __construct(
        private string $baseUrl = '',
        private string $apiKey = '',
        private bool $dryRun = true,
        ?callable $transport = null,
        private string $apiKeyHeader = 'X-API-Key',
    ) { $this->transport = $transport ?? self::defaultTransport(...); }
    public static function defaultTransport(string $method, string $url, array $headers, string $body): array {
        $ctx = stream_context_create(['http' => ['method' => $method, 'header' => implode("\r\n", array_map(fn ($k,$v)=>"$k: $v", array_keys($headers), $headers)), 'content' => $body, 'ignore_errors' => true, 'timeout' => 15]]);
        $raw = @file_get_contents($url, false, $ctx) ?: '';
        $status = 0;
        if (isset($http_response_header[0]) && preg_match('/\s(\d{3})\s/', $http_response_header[0], $m)) $status = (int)$m[1];
        return ['status' => $status, 'body' => $raw];
    }
    /** Forward dash-saved jitter / quiet hours / warm-up to the gateway send path (v0.1.2). */
    public function setSendOptions(array $options): self {
        $allowed = ['jitter_seconds', 'quiet_hours_enabled', 'quiet_hours_start', 'quiet_hours_end', 'warmup_mode'];
        $this->sendOptions = array_intersect_key($options, array_flip($allowed));
        return $this;
    }
    private function call(string $path, array $payload): array {
        if ($this->baseUrl === '') throw new \RuntimeException('gateway_not_configured');
        $payload['dry_run'] = $this->dryRun;
        $payload = array_merge($payload, $this->sendOptions);
        $headers = ['Content-Type' => 'application/json', 'Accept' => 'application/json'];
        if ($this->apiKey !== '') $headers[$this->apiKeyHeader] = $this->apiKey;
        $res = ($this->transport)('POST', rtrim($this->baseUrl, '/').$path, $headers, json_encode($payload, JSON_UNESCAPED_SLASHES) ?: '{}');
        $decoded = json_decode($res['body'], true);
        if (!is_array($decoded)) $decoded = ['raw' => $res['body']];
        $httpOk = ((int)$res['status']) >= 200 && ((int)$res['status']) < 300;
        $bodyOk = !array_key_exists('ok', $decoded) || $decoded['ok'] !== false;
        return ['status' => (int)$res['status'], 'body' => $decoded, 'ok' => $httpOk && $bodyOk];
    }
    private function get(string $path): array {
        if ($this->baseUrl === '') return ['status' => 0, 'body' => ['error' => 'gateway_not_configured'], 'ok' => false];
        $headers = ['Accept' => 'application/json'];
        if ($this->apiKey !== '') $headers[$this->apiKeyHeader] = $this->apiKey;
        $res = ($this->transport)('GET', rtrim($this->baseUrl, '/').$path, $headers, '');
        $decoded = json_decode($res['body'], true);
        return ['status' => (int)$res['status'], 'body' => is_array($decoded) ? $decoded : ['raw' => $res['body']], 'ok' => ((int)$res['status']) >= 200 && ((int)$res['status']) < 300];
    }
    public function health(): array { return $this->get('/health'); }
    public function getSession(): array { return $this->get('/v1/session'); }
    public function getSenders(): array { return $this->get('/v1/senders'); }
    /** @param list<string> $senderIds */
    public function sendText(string $toE164, string $text, array $senderIds = []): array {
        $payload = ['to' => $toE164, 'text' => $text, 'type' => 'text'];
        if ($senderIds) $payload['sender_ids'] = array_values($senderIds);
        return $this->call('/v1/messages/text', $payload);
    }
    /** @param list<string> $senderIds */
    public function sendOtp(string $toE164, ?string $template = null, string $locale = 'en', array $senderIds = []): array {
        $payload = ['to' => $toE164, 'type' => 'otp', 'locale' => $locale];
        if ($template !== null && trim($template) !== '') $payload['template'] = $template;
        if ($senderIds) $payload['sender_ids'] = array_values($senderIds);
        return $this->call('/v1/otp/send', $payload);
    }
    public function verifyOtp(?string $otpId, string $toE164, string $code): array {
        return $this->call('/v1/otp/verify', ['otp_id' => $otpId, 'to' => $toE164, 'code' => $code]);
    }
    /** @param array<string,scalar> $vars @param list<string> $senderIds */
    public function sendTemplate(string $toE164, string $templateBody, array $vars, array $senderIds = []): array {
        $rendered = TemplateRenderer::render($templateBody, $vars);
        $payload = ['to' => $toE164, 'template' => $templateBody, 'vars' => $vars, 'rendered' => $rendered, 'type' => 'template'];
        if ($senderIds) $payload['sender_ids'] = array_values($senderIds);
        return $this->call('/v1/messages/template', $payload);
    }
}
