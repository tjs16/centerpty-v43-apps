<?php
declare(strict_types=1);
namespace Modules\CenterWa\Services;
/** Maps an inbound WhatsApp event to a simple CRM lead/contact row. GPL-3.0 original code. */
final class CrmContactMapper {
    /** @param array<string,mixed> $event @return array<string,mixed> */
    public static function fromInbound(array $event): array {
        $from = PhoneNormalizer::normalize((string)($event['from'] ?? ''));
        $text = trim((string)($event['text'] ?? ''));
        $lower = strtolower($text);
        $tags = ['whatsapp'];
        if (str_contains($lower, 'price') || str_contains($lower, 'precio')) $tags[] = 'pricing';
        if (str_contains($lower, 'order') || str_contains($lower, 'pedido')) $tags[] = 'order';
        $isOptOut = in_array($lower, ['stop', 'baja', 'salir'], true);
        if ($isOptOut) $tags[] = 'opt-out';
        return [
            'phone_e164' => $from,
            'name' => (string)($event['push_name'] ?? ''),
            'source' => 'whatsapp',
            'stage' => $isOptOut ? 'opted_out' : 'new',
            'tags' => $tags,
            'last_message' => $text,
            'opted_out' => $isOptOut,
            'raw_event_type' => (string)($event['type'] ?? 'message'),
        ];
    }
}
