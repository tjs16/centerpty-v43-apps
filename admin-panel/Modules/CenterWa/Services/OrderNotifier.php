<?php
declare(strict_types=1);
namespace Modules\CenterWa\Services;
/**
 * Sends order notifications through the gateway, one event at a time.
 * Supports dashboard-saved template overrides and preferred rotation sender IDs.
 * Standalone by design (Option B): nothing here edits 6amMart core files. GPL-3.0.
 */
final class OrderNotifier {
    /**
     * @param array<string,bool> $enabledEvents event => enabled (missing = disabled)
     * @param array<string,array<string,string>> $templateOverrides event => locale => custom template
     * @param list<string> $senderIds optional sender IDs selected in dashboard for rotation
     */
    public function __construct(
        private GatewayClient $client,
        private array $enabledEvents = [],
        private SafetyLimiter $limiter = new SafetyLimiter(),
        private array $templateOverrides = [],
        private array $senderIds = [],
    ) {}
    /** @param array<string,scalar> $vars */
    public function notify(string $event, string $phone, array $vars, int $now = null, string $locale = 'en'): array {
        $now ??= time();
        if (empty($this->enabledEvents[$event])) return ['ok' => false, 'skipped' => 'event_disabled', 'event' => $event];
        $to = PhoneNormalizer::normalize($phone);
        try { $this->limiter->assertCanSend($to, $now); }
        catch (\DomainException $e) { return ['ok' => false, 'skipped' => $e->getMessage(), 'event' => $event]; }
        $text = TemplateRenderer::render(OrderNotificationTemplates::template($event, $locale, $this->templateOverrides), $vars);
        $res = $this->client->sendText($to, $text, $this->senderIds);
        if ($res['ok']) $this->limiter->recordSend($now);
        return ['ok' => (bool)$res['ok'], 'event' => $event, 'to' => $to, 'text' => $text, 'gateway_status' => $res['status']];
    }
}
