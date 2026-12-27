<?php
declare(strict_types=1);
namespace Modules\CenterWa\Services;
/**
 * Order-notification & OTP templates (English + Spanish) with {placeholder} vars:
 * Order events: {name} {order_id} {store} {total} {status} {phone}
 * OTP event:    {code} {minutes}
 * Every event is OFF by default in settings; the owner enables and customizes each one.
 * GPL-3.0 original CenterWa text.
 */
final class OrderNotificationTemplates {
    public const EVENTS = [
        'order_placed_customer',
        'order_placed_admin',
        'order_status_changed',
        'order_delivered',
        'delivery_assigned',
        'order_placed_vendor',
        'order_status_changed_vendor',
        'order_delivered_vendor',
    ];

    public const ALL_TEMPLATE_KEYS = [
        'otp',
        'order_placed_customer',
        'order_placed_admin',
        'order_status_changed',
        'order_delivered',
        'delivery_assigned',
        'order_placed_vendor',
        'order_status_changed_vendor',
        'order_delivered_vendor',
    ];

    /** @return array<string,string> human-readable labels */
    public static function labels(): array {
        return [
            'otp' => 'WhatsApp OTP Verification',
            'order_placed_customer' => 'Order Placed — Customer',
            'order_placed_admin' => 'Order Placed — Admin Alert',
            'order_status_changed' => 'Order Status Changed — Customer',
            'order_delivered' => 'Order Delivered — Customer',
            'delivery_assigned' => 'Delivery Driver Assigned — Customer',
            'order_placed_vendor' => 'Order Placed — Vendor',
            'order_status_changed_vendor' => 'Order Status Changed — Vendor',
            'order_delivered_vendor' => 'Order Delivered — Vendor',
        ];
    }

    /** @return array<string,array<string,string>> key => locale => template */
    public static function all(): array {
        return [
            'otp' => [
                'en' => 'Your Center PTY verification code is {code}. It expires in {minutes} minutes.',
                'es' => 'Tu código de verificación de Center PTY es {code}. Expira en {minutes} minutos.',
            ],
            'order_placed_customer' => [
                'en' => 'Hola {name}, we received your Center PTY order {order_id} from {store}. Total: {total}. We will confirm shortly.',
                'es' => 'Hola {name}, recibimos tu pedido {order_id} de Center PTY en {store}. Total: {total}. Te confirmaremos pronto.',
            ],
            'order_placed_admin' => [
                'en' => 'New Center PTY order {order_id} at {store}. Total: {total}. Customer: {name} ({phone}).',
                'es' => 'Nuevo pedido {order_id} en Center PTY, tienda {store}. Total: {total}. Cliente: {name} ({phone}).',
            ],
            'order_status_changed' => [
                'en' => 'Hola {name}, your Center PTY order {order_id} is now: {status}.',
                'es' => 'Hola {name}, tu pedido {order_id} de Center PTY ahora está: {status}.',
            ],
            'order_delivered' => [
                'en' => 'Hola {name}, your Center PTY order {order_id} was delivered. Gracias!',
                'es' => 'Hola {name}, tu pedido {order_id} de Center PTY fue entregado. ¡Gracias!',
            ],
            'delivery_assigned' => [
                'en' => 'Hola {name}, a driver was assigned to your Center PTY order {order_id}.',
                'es' => 'Hola {name}, se asignó un repartidor a tu pedido {order_id} de Center PTY.',
            ],
            'order_placed_vendor' => [
                'en' => 'New order {order_id} at {store}. Total: {total}. Customer: {name} ({phone}). Please confirm promptly.',
                'es' => 'Nuevo pedido {order_id} en {store}. Total: {total}. Cliente: {name} ({phone}). Por favor confirma pronto.',
            ],
            'order_status_changed_vendor' => [
                'en' => 'Order {order_id} at {store} status updated to: {status}.',
                'es' => 'El estado del pedido {order_id} en {store} cambió a: {status}.',
            ],
            'order_delivered_vendor' => [
                'en' => 'Order {order_id} at {store} was delivered to {name}. Total: {total}.',
                'es' => 'El pedido {order_id} en {store} fue entregado a {name}. Total: {total}.',
            ],
        ];
    }

    /**
     * Resolve template text with optional dashboard-saved overrides.
     * Falls back cleanly to built-in EN/ES defaults when override is empty.
     * @param array<string,array<string,string>> $overrides
     */
    public static function template(string $event, string $locale = 'en', array $overrides = []): string {
        $all = self::all();
        if (!isset($all[$event])) {
            throw new \InvalidArgumentException('unknown event: ' . $event);
        }
        $custom = trim((string)($overrides[$event][$locale] ?? ''));
        if ($custom !== '') {
            return $custom;
        }
        $customEn = trim((string)($overrides[$event]['en'] ?? ''));
        if ($locale !== 'en' && isset($all[$event][$locale])) {
            return $all[$event][$locale];
        }
        if ($customEn !== '') {
            return $customEn;
        }
        return $all[$event][$locale] ?? $all[$event]['en'];
    }
}
