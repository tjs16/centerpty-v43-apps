<?php
declare(strict_types=1);
namespace Modules\CenterWa\Http\Controllers\Admin;
use Illuminate\Http\Request;
use Modules\CenterWa\Repositories\SettingsRepository;
use Modules\CenterWa\Services\GatewayClient;
use Modules\CenterWa\Services\OrderNotificationTemplates;
use Modules\CenterWa\Services\PhoneNormalizer;
/**
 * Admin settings for CenterWa. Secrets are write-only here: they are never
 * rendered back to the page (only a masked "set / not set" hint).
 * Includes editable EN/ES templates (OTP, orders, vendor, delivery, custom),
 * multi-number rotation selection, and anti-ban controls. GPL-3.0.
 */
class SettingsController {
    public function __construct(private SettingsRepository $settings) {}

    public function index() {
        $s = $this->settings;
        $defaults = OrderNotificationTemplates::all();
        $savedTemplates = $s->get('templates', []);
        if (!is_array($savedTemplates)) $savedTemplates = [];
        $templates = [];
        foreach (OrderNotificationTemplates::ALL_TEMPLATE_KEYS as $key) {
            $templates[$key] = [
                'en' => (string)($savedTemplates[$key]['en'] ?? $defaults[$key]['en'] ?? ''),
                'es' => (string)($savedTemplates[$key]['es'] ?? $defaults[$key]['es'] ?? ''),
            ];
        }

        $customTemplates = [];
        try {
            if (class_exists(\Modules\CenterWa\Models\CenterWaTemplate::class) && class_exists(\Illuminate\Support\Facades\Schema::class) && \Illuminate\Support\Facades\Schema::hasTable('centerwa_templates')) {
                $customTemplates = \Modules\CenterWa\Models\CenterWaTemplate::orderBy('name')->get(['id', 'name', 'language', 'body'])->toArray();
            }
        } catch (\Throwable $e) {
            $customTemplates = [];
        }

        $gatewayUrl = (string)$s->get('gateway_base_url', config('centerwa.gateway_base_url', ''));
        $health = ['ok' => false, 'status' => 0, 'body' => ['error' => 'gateway_not_configured']];
        $gatewaySenders = [];
        if ($gatewayUrl !== '') {
            try {
                $client = $this->client();
                $health = $client->health();
                $senderRes = $client->getSenders();
                if (!empty($senderRes['ok']) && is_array($senderRes['body']['senders'] ?? null)) {
                    $gatewaySenders = $senderRes['body']['senders'];
                }
            } catch (\Throwable $e) {
                // Keep page rendering gracefully even if gateway is unreachable.
            }
        }

        $rotationSenderIds = $s->get('rotation_sender_ids', []);
        if (is_string($rotationSenderIds)) {
            $rotationSenderIds = array_values(array_filter(array_map('trim', explode(',', $rotationSenderIds))));
        } elseif (!is_array($rotationSenderIds)) {
            $rotationSenderIds = [];
        }

        return view('centerwa::admin.settings', [
            'enabled' => (bool)$s->get('enabled', config('centerwa.enabled', false)),
            'dry_run' => (bool)$s->get('dry_run', config('centerwa.dry_run', true)),
            'gateway_base_url' => $gatewayUrl,
            'api_key_set' => (string)$s->get('gateway_api_key', '') !== '',
            'webhook_secret_set' => (string)$s->get('webhook_secret', config('centerwa.webhook_secret', '')) !== '',
            'per_hour_cap' => (int)$s->get('per_hour_cap', config('centerwa.per_hour_cap', 30)),
            'per_day_cap' => (int)$s->get('per_day_cap', config('centerwa.per_day_cap', 500)),
            'min_gap_seconds' => (int)$s->get('min_gap_seconds', config('centerwa.min_gap_seconds', 2)),
            'jitter_seconds' => (int)$s->get('jitter_seconds', 4),
            'warmup_mode' => (bool)$s->get('warmup_mode', true),
            'auto_cooldown' => (bool)$s->get('auto_cooldown', true),
            'quiet_hours_enabled' => (bool)$s->get('quiet_hours_enabled', false),
            'quiet_hours_start' => (string)$s->get('quiet_hours_start', '22:00'),
            'quiet_hours_end' => (string)$s->get('quiet_hours_end', '08:00'),
            'rotation_mode' => (string)$s->get('rotation_mode', 'failover_only'),
            'rotation_sender_ids' => $rotationSenderIds,
            'otp_per_hour_total' => (int)$s->get('otp_per_hour_total', config('centerwa.otp_per_hour_total', 45)),
            'otp_per_hour_per_phone' => (int)$s->get('otp_per_hour_per_phone', config('centerwa.otp_per_hour_per_phone', 15)),
            'otp_per_hour_per_ip' => (int)$s->get('otp_per_hour_per_ip', config('centerwa.otp_per_hour_per_ip', 15)),
            'sender_number' => (string)$s->get('sender_number', config('centerwa.sender_number', '')),
            'gateway_api_key_header' => (string)$s->get('gateway_api_key_header', config('centerwa.gateway_api_key_header', 'X-API-Key')),
            'otp_enabled' => (bool)$s->get('otp_enabled', config('centerwa.otp_enabled', false)),
            'admin_alert_phone' => (string)$s->get('admin_alert_phone', ''),
            'events' => collect(OrderNotificationTemplates::EVENTS)->mapWithKeys(fn ($e) => [$e => (bool)$s->get('event_' . $e, config('centerwa.order_events.' . $e, false))])->all(),
            'templates' => $templates,
            'default_templates' => $defaults,
            'template_labels' => OrderNotificationTemplates::labels(),
            'custom_templates' => $customTemplates,
            'gateway_health' => $health,
            'gateway_senders' => $gatewaySenders,
            'allow_live_send' => (bool)config('centerwa.allow_live_send', false),
        ]);
    }

    public function update(Request $request) {
        $data = $request->validate([
            'enabled' => ['nullable', 'boolean'],
            'dry_run' => ['nullable', 'boolean'],
            'gateway_base_url' => ['nullable', 'url', 'max:255'],
            'sender_number' => ['nullable', 'string', 'max:32'],
            'gateway_api_key_header' => ['nullable', 'string', 'max:64', 'regex:/^[A-Za-z][A-Za-z0-9-]*$/'],
            'otp_enabled' => ['nullable', 'boolean'],
            'admin_alert_phone' => ['nullable', 'string', 'max:32'],
            'gateway_api_key' => ['nullable', 'string', 'max:255'],
            'webhook_secret' => ['nullable', 'string', 'max:255'],
            'per_hour_cap' => ['nullable', 'integer', 'min:1', 'max:10000'],
            'per_day_cap' => ['nullable', 'integer', 'min:1', 'max:100000'],
            'min_gap_seconds' => ['nullable', 'integer', 'min:0', 'max:3600'],
            'jitter_seconds' => ['nullable', 'integer', 'min:0', 'max:600'],
            'warmup_mode' => ['nullable', 'boolean'],
            'auto_cooldown' => ['nullable', 'boolean'],
            'quiet_hours_enabled' => ['nullable', 'boolean'],
            'quiet_hours_start' => ['nullable', 'string', 'max:5'],
            'quiet_hours_end' => ['nullable', 'string', 'max:5'],
            'rotation_mode' => ['nullable', 'in:round_robin,least_used_hour,failover_only'],
            'rotation_sender_ids' => ['nullable', 'array'],
            'rotation_sender_ids.*' => ['string', 'max:64'],
            'otp_per_hour_total' => ['nullable', 'integer', 'min:1', 'max:10000'],
            'otp_per_hour_per_phone' => ['nullable', 'integer', 'min:1', 'max:10000'],
            'otp_per_hour_per_ip' => ['nullable', 'integer', 'min:1', 'max:10000'],
            'templates' => ['nullable', 'array'],
        ]);

        $this->settings->set('enabled', (bool)($data['enabled'] ?? false));
        // Safety: dry-run can only be turned OFF in the UI when env also allows live sends.
        $wantLive = !($data['dry_run'] ?? false);
        $envAllowsLive = (bool)config('centerwa.allow_live_send', false);
        $this->settings->set('dry_run', $wantLive && !$envAllowsLive ? true : ($data['dry_run'] ?? false));
        if (array_key_exists('gateway_base_url', $data)) $this->settings->set('gateway_base_url', $data['gateway_base_url'] ?? '');
        // Blank secret fields mean "keep existing", never "clear silently".
        if (!empty($data['gateway_api_key'])) $this->settings->set('gateway_api_key', $data['gateway_api_key']);
        if (!empty($data['webhook_secret'])) $this->settings->set('webhook_secret', $data['webhook_secret']);
        if (array_key_exists('sender_number', $data)) $this->settings->set('sender_number', $data['sender_number'] ?? '');
        if (!empty($data['gateway_api_key_header'])) $this->settings->set('gateway_api_key_header', $data['gateway_api_key_header']);
        $this->settings->set('admin_alert_phone', $data['admin_alert_phone'] ?? '');
        $this->settings->set('otp_enabled', (bool)($data['otp_enabled'] ?? false));

        foreach (OrderNotificationTemplates::EVENTS as $event) {
            $this->settings->set('event_' . $event, (bool)$request->boolean('event_' . $event));
        }

        if (isset($data['per_hour_cap'])) $this->settings->set('per_hour_cap', (int)$data['per_hour_cap']);
        if (isset($data['per_day_cap'])) $this->settings->set('per_day_cap', (int)$data['per_day_cap']);
        if (isset($data['min_gap_seconds'])) $this->settings->set('min_gap_seconds', (int)$data['min_gap_seconds']);
        if (isset($data['jitter_seconds'])) $this->settings->set('jitter_seconds', (int)$data['jitter_seconds']);
        $this->settings->set('warmup_mode', (bool)$request->boolean('warmup_mode'));
        $this->settings->set('auto_cooldown', (bool)$request->boolean('auto_cooldown'));
        $this->settings->set('quiet_hours_enabled', (bool)$request->boolean('quiet_hours_enabled'));
        if (!empty($data['quiet_hours_start'])) $this->settings->set('quiet_hours_start', $data['quiet_hours_start']);
        if (!empty($data['quiet_hours_end'])) $this->settings->set('quiet_hours_end', $data['quiet_hours_end']);
        if (!empty($data['rotation_mode'])) $this->settings->set('rotation_mode', $data['rotation_mode']);
        $this->settings->set('rotation_sender_ids', array_values(array_map('strval', $request->input('rotation_sender_ids', []))));

        if (isset($data['otp_per_hour_total'])) $this->settings->set('otp_per_hour_total', (int)$data['otp_per_hour_total']);
        if (isset($data['otp_per_hour_per_phone'])) $this->settings->set('otp_per_hour_per_phone', (int)$data['otp_per_hour_per_phone']);
        if (isset($data['otp_per_hour_per_ip'])) $this->settings->set('otp_per_hour_per_ip', (int)$data['otp_per_hour_per_ip']);

        // Save editable EN/ES templates for OTP and all order/vendor/delivery events
        $inputTemplates = $request->input('templates', []);
        if (is_array($inputTemplates)) {
            $cleanTemplates = [];
            foreach (OrderNotificationTemplates::ALL_TEMPLATE_KEYS as $key) {
                if (isset($inputTemplates[$key]) && is_array($inputTemplates[$key])) {
                    $cleanTemplates[$key] = [
                        'en' => trim((string)($inputTemplates[$key]['en'] ?? '')),
                        'es' => trim((string)($inputTemplates[$key]['es'] ?? '')),
                    ];
                }
            }
            if ($cleanTemplates) {
                $this->settings->set('templates', $cleanTemplates);
            }
        }

        return redirect()->route('centerwa.admin.settings')->with('status', 'CenterWa settings saved.');
    }

    public function health() {
        $client = $this->client();
        return response()->json($client->health());
    }

    /** Admin test-send. Same staging gates as the API: dry-run unless env allows live AND confirm_live=1. */
    public function testSend(Request $request) {
        $data = $request->validate(['to' => ['required', 'string'], 'text' => ['required', 'string', 'max:4096'], 'confirm_live' => ['nullable', 'boolean']]);
        $dryRun = (bool)$this->settings->get('dry_run', config('centerwa.dry_run', true));
        if (!$dryRun && (!config('centerwa.allow_live_send', false) || !$request->boolean('confirm_live'))) {
            return response()->json(['ok' => false, 'error' => 'live_send_blocked_staging'], 403);
        }
        $to = PhoneNormalizer::normalize($data['to'], (string)config('centerwa.default_country_code', '507'));
        $senderIds = $this->settings->get('rotation_sender_ids', []);
        if (!is_array($senderIds)) $senderIds = [];
        $res = $this->client()->sendText($to, $data['text'], $senderIds);
        return response()->json(['ok' => $res['ok'], 'dry_run' => $dryRun, 'gateway_status' => $res['status'], 'gateway' => $res['body']], $res['ok'] ? 200 : 502);
    }

    private function client(): GatewayClient {
        return new GatewayClient(
            (string)$this->settings->get('gateway_base_url', config('centerwa.gateway_base_url', '')),
            (string)$this->settings->get('gateway_api_key', ''),
            (bool)$this->settings->get('dry_run', config('centerwa.dry_run', true)),
            null,
            (string)$this->settings->get('gateway_api_key_header', config('centerwa.gateway_api_key_header', 'X-API-Key')),
        );
    }
}
