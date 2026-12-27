<?php
declare(strict_types=1);
namespace Modules\CenterWa\Services;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
/** Layered OTP limits (dash settings) counted from centerwa_messages sent OTP rows, last hour. GPL-3.0 original CenterWa. */
final class OtpLimiter {
public static function blockedReason(array $s, string $to, ?string $ip): ?string {
$since = now()->subHour();
$base = fn() => DB::table('centerwa_messages')->where('status', 'sent')->where('created_at', '>=', $since)->where(fn($q) => $q->where('type', 'otp')->orWhere('body', 'OTP sent via WhatsApp'));
$tc = (int) ($s['otp_per_hour_total'] ?? config('centerwa.otp_per_hour_total', 45));
if ($tc > 0 && $base()->count() >= $tc) { return 'total'; }
$pc = (int) ($s['otp_per_hour_per_phone'] ?? config('centerwa.otp_per_hour_per_phone', 15));
if ($pc > 0 && $base()->where('phone_e164', $to)->count() >= $pc) { return 'phone'; }
$ic = (int) ($s['otp_per_hour_per_ip'] ?? config('centerwa.otp_per_hour_per_ip', 15));
if ($ic > 0 && $ip !== null && $ip !== '' && Schema::hasColumn('centerwa_messages', 'ip_address') && $base()->where('ip_address', $ip)->count() >= $ic) { return 'ip'; }
return null; }
public static function requestIp(): ?string {
try { $ip = request()->ip(); } catch (\Throwable $e) { return null; }
if (!is_string($ip) || $ip === '' || $ip === '127.0.0.1' || $ip === '::1') { return null; }
return $ip; } }
