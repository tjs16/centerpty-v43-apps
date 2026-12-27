<?php
declare(strict_types=1);
namespace Modules\CenterWa\Services;

/**
 * Failsafe bridge from 6amMart core hooks to the CenterWa gateway.
 * Plugin-owned gates: enabled, dry_run, per-event toggles, otp_enabled.
 * No method here may throw: orders and OTP must never break.
 * Original GPL-3.0 CenterWa code.
 */
final class CenterWaNotifier
{
    private static function settings(): array
    {
        try {
            $repo = app(\Modules\CenterWa\Repositories\SettingsRepository::class);
            $all = $repo->all();
            return is_array($all) ? $all : [];
        } catch (\Throwable $e) {
            return [];
        }
    }

    private static function active(array $s): bool
    {
        return !empty($s['enabled']) && empty($s['dry_run']);
    }

    private static function locale(): string
    {
        try {
            return app()->getLocale() === 'es' ? 'es' : 'en';
        } catch (\Throwable $e) {
            return 'en';
        }
    }

    private static function client(array $s): GatewayClient
    {
        $client = new GatewayClient(
            (string) ($s['gateway_base_url'] ?? ''),
            (string) ($s['gateway_api_key'] ?? ''),
            false,
            null,
            (string) ($s['gateway_api_key_header'] ?? 'X-API-KEY')
        );
        // v0.1.2: dash-saved jitter, quiet hours and warm-up now reach the
        // gateway send path instead of being saved-only toggles.
        $client->setSendOptions([
            'jitter_seconds' => isset($s['jitter_seconds']) ? (int) $s['jitter_seconds'] : 4,
            'quiet_hours_enabled' => !empty($s['quiet_hours_enabled']),
            'quiet_hours_start' => (string) ($s['quiet_hours_start'] ?? '22:00'),
            'quiet_hours_end' => (string) ($s['quiet_hours_end'] ?? '08:00'),
            'warmup_mode' => !isset($s['warmup_mode']) ? true : (bool) $s['warmup_mode'],
        ]);
        return $client;
    }

    private static function enabledEvents(array $s): array
    {
        $map = [];
        foreach (OrderNotificationTemplates::EVENTS as $event) {
            $map[$event] = !empty($s['event_' . $event]);
        }
        return $map;
    }


    private static function templateOverrides(array $s): array
    {
        $raw = $s['templates'] ?? [];
        return is_array($raw) ? $raw : [];
    }

    private static function senderIds(array $s): array
    {
        $raw = $s['rotation_sender_ids'] ?? '';
        if (is_array($raw)) {
            return array_values(array_filter(array_map('strval', $raw)));
        }
        $parts = array_filter(array_map('trim', explode(',', (string)$raw)));
        return array_values($parts);
    }

    private static function limiter(array $s): SafetyLimiter
    {
        $perHour = max(1, (int)($s['per_hour_cap'] ?? config('centerwa.per_hour_cap', 30)));
        $perDay = max(1, (int)($s['per_day_cap'] ?? config('centerwa.per_day_cap', 500)));
        $minGap = max(0, (int)($s['min_gap_seconds'] ?? config('centerwa.min_gap_seconds', 2)));
        return new SafetyLimiter($perHour, $minGap, $perDay);
    }

    private static function logMessage(string $to, string $body, string $status, $gatewayBody, string $type = 'text', ?string $ip = null): void
    {
        try {
            \Illuminate\Support\Facades\DB::table('centerwa_messages')->insert([
                'phone_e164' => $to,
                'direction' => 'out',
                'type' => $type, 'ip_address' => $ip,
                'body' => $body,
                'status' => $status,
                'dry_run' => 0,
                'gateway_response' => is_string($gatewayBody) ? $gatewayBody : json_encode($gatewayBody),
                'created_at' => now(),
                'updated_at' => now(),
            ]);
        } catch (\Throwable $e) {
        }
    }

    private static function sendTo(array $s, string $event, string $phone, array $vars, array &$seen): void
    {
        if (empty($s['event_' . $event]) || trim($phone) === '') {
            return;
        }
        try {
            $to = PhoneNormalizer::normalize($phone, '507');
        } catch (\Throwable $e) {
            return;
        }
        if (isset($seen[$to])) {
            return;
        }
        $seen[$to] = true;
        try {
            $notifier = new OrderNotifier(
                self::client($s),
                self::enabledEvents($s),
                self::limiter($s),
                self::templateOverrides($s),
                self::senderIds($s),
            );
            $res = $notifier->notify($event, $to, $vars, null, self::locale());
            if (!empty($res['ok'])) {
                self::logMessage($to, (string) ($res['text'] ?? ''), 'sent', $res);
            }
        } catch (\Throwable $e) {
        }
    }

    private static function val($target, string $key)
    {
        try {
            if (is_array($target)) {
                return $target[$key] ?? null;
            }
            if (is_object($target)) {
                return $target->{$key} ?? null;
            }
        } catch (\Throwable $e) {
        }
        return null;
    }

    public static function orderVars($order): array
    {
        $cust = self::val($order, 'customer');
        if ($cust === null) {
            $cust = self::val($order, 'user');
        }
        $name = trim((string)(self::val($cust, 'f_name') ?? '') . ' ' . (string)(self::val($cust, 'l_name') ?? ''));
        if ($name === '') {
            $name = (string)(self::val($cust, 'name') ?? self::val($order, 'contact_person_name') ?? 'Customer');
        }
        $amt = self::val($order, 'order_amount');
        $phone = self::val($order, 'contact_person_phone');
        if ($phone === null || $phone === '') {
            $phone = self::val($cust, 'phone') ?? '';
        }
        return [
            'name' => $name,
            'order_id' => (string)(self::val($order, 'id') ?? ''),
            'store' => (string)(self::val(self::val($order, 'store'), 'name') ?? ''),
            'total' => $amt === null ? '' : '$' . number_format((float)$amt, 2),
            'phone' => (string)$phone,
            'status' => (string)(self::val($order, 'order_status') ?? self::val($order, 'status') ?? ''),
        ];
    }

    public static function vendorPhone($order)
    {
        try {
            $store = self::val($order, 'store');
            $vendor = self::val($store, 'vendor');
            $phone = self::val($vendor, 'phone');
            if (!empty($phone)) {
                return (string)$phone;
            }
            $vendorId = self::val($order, 'vendor_id');
            if (empty($vendorId)) {
                $vendorId = self::val($store, 'vendor_id');
            }
            if (empty($vendorId)) {
                $storeId = self::val($order, 'store_id');
                if (empty($storeId)) {
                    $storeId = self::val($store, 'id');
                }
                if (!empty($storeId)) {
                    $vendorId = \Illuminate\Support\Facades\DB::table('stores')->where('id', $storeId)->value('vendor_id');
                }
            }
            if (!empty($vendorId)) {
                $p = \Illuminate\Support\Facades\DB::table('vendors')->where('id', $vendorId)->value('phone');
                return ($p !== null && $p !== '') ? (string)$p : null;
            }
        } catch (\Throwable $e) {
        }
        return null;
    }

    public static function orderPlaced($order): void
    {
        try {
            $s = self::settings();
            if (!self::active($s)) {
                return;
            }
            $v = self::orderVars($order);
            $seen = [];
            if (!empty($v['phone'])) {
                self::sendTo($s, 'order_placed_customer', (string)$v['phone'], $v, $seen);
            }
            $admin = trim((string)($s['admin_alert_phone'] ?? ''));
            if ($admin !== '') {
                self::sendTo($s, 'order_placed_admin', $admin, $v, $seen);
            }
            $vp = self::vendorPhone($order);
            if (!empty($vp)) {
                self::sendTo($s, 'order_placed_vendor', (string)$vp, $v, $seen);
            }
        } catch (\Throwable $e) {
        }
    }

    public static function orderStatusChanged($order): void
    {
        try {
            $s = self::settings();
            if (!self::active($s)) {
                return;
            }
            $v = self::orderVars($order);
            if (strtolower((string)$v['status']) === 'delivered') {
                return;
            }
            $seen = [];
            if (!empty($v['phone'])) {
                self::sendTo($s, 'order_status_changed', (string)$v['phone'], $v, $seen);
            }
            $vp = self::vendorPhone($order);
            if (!empty($vp)) {
                self::sendTo($s, 'order_status_changed_vendor', (string)$vp, $v, $seen);
            }
        } catch (\Throwable $e) {
        }
    }

    public static function orderDelivered($order): void
    {
        try {
            $s = self::settings();
            if (!self::active($s)) {
                return;
            }
            $v = self::orderVars($order);
            $seen = [];
            if (!empty($v['phone'])) {
                self::sendTo($s, 'order_delivered', (string)$v['phone'], $v, $seen);
            }
            $vp = self::vendorPhone($order);
            if (!empty($vp)) {
                self::sendTo($s, 'order_delivered_vendor', (string)$vp, $v, $seen);
            }
        } catch (\Throwable $e) {
        }
    }

    public static function deliveryAssigned($order): void
    {
        try {
            $s = self::settings();
            if (!self::active($s)) {
                return;
            }
            $v = self::orderVars($order);
            $seen = [];
            if (!empty($v['phone'])) {
                self::sendTo($s, 'delivery_assigned', (string)$v['phone'], $v, $seen);
            }
        } catch (\Throwable $e) {
        }
    }

    public static function otpActive($s = null): bool
    {
        try {
            if ($s === null) {
                $s = self::settings();
            }
            return self::active($s) && !empty($s['otp_enabled']);
        } catch (\Throwable $e) {
            return false;
        }
    }

    public static function sendOtpCode(string $phone): bool
    {
        try {
            $s = self::settings();
            if (!self::otpActive($s)) {
                return false;
            }
            $svc = new OtpService(self::client($s), '507');
            $toOtp = PhoneNormalizer::normalize($phone, '507');
            $otpIp = OtpLimiter::requestIp();
            $blocked = OtpLimiter::blockedReason($s, $toOtp, $otpIp);
            if ($blocked !== null) {
                self::logMessage($toOtp, 'OTP blocked by rate limit: ' . $blocked, 'blocked', ['blocked_reason' => $blocked], 'otp', $otpIp);
                return false;
            }
            $res = $svc->send($phone);
            if (!empty($res['ok'])) {
                $to = PhoneNormalizer::normalize($phone, '507');
                try {
                    \Illuminate\Support\Facades\Cache::put('centerwa_otp_' . $to, $res['otp_id'] ?? null, 600);
                } catch (\Throwable $e2) {
                }
                self::logMessage($to, 'OTP sent via WhatsApp', 'sent', $res, 'otp', $otpIp);
                return true;
            }
        } catch (\Throwable $e) {
        }
        return false;
    }

    public static function verifyOtpCode(string $phone, string $code, $otpId = null): bool
    {
        try {
            $s = self::settings();
            if (!self::otpActive($s)) {
                return false;
            }
            $svc = new OtpService(self::client($s), '507');
            $to = PhoneNormalizer::normalize($phone, '507');
            $id = $otpId;
            if (empty($id)) {
                try {
                    $id = \Illuminate\Support\Facades\Cache::get('centerwa_otp_' . $to);
                } catch (\Throwable $e2) {
                }
            }
            if ($svc->verify($id !== null && $id !== '' ? (string)$id : null, $phone, $code)) {
                try {
                    \Illuminate\Support\Facades\Cache::forget('centerwa_otp_' . $to);
                } catch (\Throwable $e3) {
                }
                return true;
            }
        } catch (\Throwable $e) {
        }
        return false;
    }
}
