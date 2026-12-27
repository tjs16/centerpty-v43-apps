<?php
declare(strict_types=1);
namespace Modules\CenterWa\Http\Controllers;
use Illuminate\Http\Request;
use Modules\CenterWa\Models\CenterWaContact;
use Modules\CenterWa\Models\CenterWaMessage;
use Modules\CenterWa\Repositories\SettingsRepository;
use Modules\CenterWa\Services\CrmContactMapper;
use Modules\CenterWa\Services\WebhookSignature;
/**
 * Inbound gateway webhook. Verifies HMAC, maps the sender to a CRM contact,
 * records the inbound message, and honors STOP opt-outs. GPL-3.0.
 */
class WebhookController {
    public function __construct(private SettingsRepository $settings) {}
    public function __invoke(Request $request) {
        $secret = (string)$this->settings->get('webhook_secret', config('centerwa.webhook_secret', ''));
        $payload = $request->getContent();
        $sig = (string)$request->header('X-CenterWa-Signature', '');
        if (!WebhookSignature::verify($payload, $sig, $secret)) {
            return response()->json(['ok' => false, 'error' => 'invalid_signature'], 401);
        }
        $event = json_decode($payload, true);
        if (!is_array($event) || empty($event['from'])) return response()->json(['ok' => false, 'error' => 'invalid_payload'], 422);
        $contact = CrmContactMapper::fromInbound($event);
        CenterWaContact::query()->updateOrCreate(
            ['phone_e164' => $contact['phone_e164']],
            ['name' => $contact['name'], 'source' => 'whatsapp', 'stage' => $contact['stage'], 'tags' => json_encode($contact['tags']), 'last_message' => $contact['last_message']]
        );
        CenterWaMessage::query()->create([
            'phone_e164' => $contact['phone_e164'], 'direction' => 'in', 'type' => $contact['raw_event_type'],
            'body' => $contact['last_message'], 'status' => 'received', 'dry_run' => false,
            'gateway_response' => $payload,
        ]);
        return response()->json(['ok' => true, 'contact_stage' => $contact['stage'], 'opted_out' => $contact['opted_out']]);
    }
}
