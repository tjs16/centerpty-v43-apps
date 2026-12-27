<?php
declare(strict_types=1);
namespace Modules\CenterWa\Services;
use InvalidArgumentException;
/**
 * Low-volume send safety: opt-out set, per-hour cap, minimum gap between sends.
 * In-memory logic here is storage-agnostic; the Laravel layer persists counters/opt-outs.
 * GPL-3.0 original CenterWa code.
 */
final class SafetyLimiter {
    /** @var array<string,true> */ private array $optOut = [];
    /** @var list<int> unix timestamps of sends in window */ private array $sentAt = [];
    private int $lastSentAt = 0;
    public function __construct(private int $perHourCap = 30, private int $minGapSeconds = 2, private int $perDayCap = 500) {
        if ($perHourCap < 1 || $perDayCap < 1 || $minGapSeconds < 0) throw new InvalidArgumentException('invalid limiter config');
    }
    public function optOut(string $e164): void { $this->optOut[$e164] = true; }
    public function optIn(string $e164): void { unset($this->optOut[$e164]); }
    public function isOptedOut(string $e164): bool { return isset($this->optOut[$e164]); }
    /** Throws DomainException with a stable code when a send must not happen. */
    public function assertCanSend(string $e164, int $now): void {
        if ($this->isOptedOut($e164)) throw new \DomainException('opted_out');
        $hour = array_filter($this->sentAt, fn ($t) => $t > $now - 3600);
        if (count($hour) >= $this->perHourCap) throw new \DomainException('hourly_cap_reached');
        $day = array_filter($this->sentAt, fn ($t) => $t > $now - 86400);
        if (count($day) >= $this->perDayCap) throw new \DomainException('daily_cap_reached');
        if ($this->lastSentAt > 0 && ($now - $this->lastSentAt) < $this->minGapSeconds) throw new \DomainException('min_gap_not_elapsed');
    }
    public function recordSend(int $now): void { $this->sentAt[] = $now; $this->lastSentAt = $now; }
    public function sentLastHour(int $now): int { return count(array_filter($this->sentAt, fn ($t) => $t > $now - 3600)); }
}
