<?php
declare(strict_types=1);
namespace Modules\CenterWa\Http\Controllers\Api;
use Modules\CenterWa\Http\Requests\SendMessageRequest;
use Modules\CenterWa\Models\CenterWaMessage;
use Modules\CenterWa\Repositories\SettingsRepository;
use Modules\CenterWa\Services\GatewayClient;
use Modules\CenterWa\Services\PhoneNormalizer;
use Modules\CenterWa\Services\SafetyLimiter;
/**
 * Single-message send endpoint used by Centerpty admin actions (and order hooks later).
 * Hard safety gates, in order: module enabled -> live-send env gate -> opt-out/caps/gap -> gateway.
 * GPL-3.0 original CenterWa code.
 */
class MessageController {
    public function __construct(private SettingsRepository $settings) {}
    public function sendText(SendMessageRequest $request) {
        $dryRun = (bool)$this->settings->get('dry_run', config('centerwa.dry_run', true));
        $envAllowsLive = (bool)config('centerwa.allow_live_send', false);
        if (!$dryRun && (!$envAllowsLive || !$request->boolean('confirm_live'))) {
            return response()->json(['ok' => false, 'error' => 'live_send_blocked_staging', 'message' => 'Live sending is blocked in staging. Set CENTERWA_ALLOW_LIVE_SEND=true in env and pass confirm_live=true only after explicit approval.'], 403);
        }
        $to = PhoneNormalizer::normalize($request->input('to'), (string)config('centerwa.default_country_code', '507'));
        $limiter = new SafetyLimiter((int)$this->settings->get('per_hour_cap', config('centerwa.per_hour_cap', 30)), (int)$this->settings->get('min_gap_seconds', config('centerwa.min_gap_seconds', 2)));
        try { $limiter->assertCanSend($to, time()); }
        catch (\DomainException $e) { return response()->json(['ok' => false, 'error' => $e->getMessage()], 429); }
        $client = new GatewayClient(
            (string)$this->settings->get('gateway_base_url', config('centerwa.gateway_base_url', '')),
            (string)$this->settings->get('gateway_api_key', ''),
            $dryRun,
            null,
            (string)$this->settings->get('gateway_api_key_header', config('centerwa.gateway_api_key_header', 'X-API-Key')),
        );
        $text = (string)$request->input('text', '');
        $template = $request->input('template');
        $res = $template ? $client->sendTemplate($to, (string)$template, (array)$request->input('vars', [])) : $client->sendText($to, $text);
        if ($res['ok']) $limiter->recordSend(time());
        CenterWaMessage::query()->create([
            'phone_e164' => $to, 'direction' => 'out', 'type' => $template ? 'template' : 'text',
            'body' => $template ? (string)$template : $text, 'status' => $res['ok'] ? 'sent' : 'failed',
            'dry_run' => $dryRun, 'gateway_response' => json_encode($res['body']),
        ]);
        return response()->json(['ok' => $res['ok'], 'dry_run' => $dryRun, 'gateway_status' => $res['status'], 'gateway' => $res['body']], $res['ok'] ? 200 : 502);
    }
}
