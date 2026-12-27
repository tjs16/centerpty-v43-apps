<?php
declare(strict_types=1);
namespace Modules\CenterWa\Services;
use InvalidArgumentException;
/** Normalises a phone number to E.164 digits-only form (no '+'). Original CenterWa code, GPL-3.0. */
final class PhoneNormalizer {
    public static function normalize(string $raw, string $defaultCountryCode = '507'): string {
        $raw = trim($raw);
        if ($raw === '') throw new InvalidArgumentException('phone is empty');
        $hasPlus = str_starts_with($raw, '+');
        $digits = preg_replace('/\D+/', '', $raw) ?? '';
        if ($digits === '') throw new InvalidArgumentException('phone has no digits');
        if (!$hasPlus && str_starts_with($digits, '00')) { $digits = substr($digits, 2); $hasPlus = true; }
        if (!$hasPlus) {
            // Local number without country code: assume the configured default (Panama 507 for Centerpty).
            if (strlen($digits) === 8 && $defaultCountryCode === '507') $digits = $defaultCountryCode . $digits;
            elseif (strlen($digits) <= 10) $digits = $defaultCountryCode . $digits;
        }
        if (strlen($digits) < 8 || strlen($digits) > 15) throw new InvalidArgumentException('phone length invalid for E.164: '.$digits);
        return $digits;
    }
    public static function isValid(string $raw, string $defaultCountryCode = '507'): bool {
        try { self::normalize($raw, $defaultCountryCode); return true; } catch (\Throwable) { return false; }
    }
}
