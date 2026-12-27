<?php
declare(strict_types=1);
namespace Modules\CenterWa\Repositories;
/**
 * Settings storage abstraction. The Laravel implementation reads the
 * centerwa_settings table; the in-memory implementation is for tests/staging.
 * Secrets are never returned in plain text to views: see masked() in the controller.
 * GPL-3.0 original CenterWa code.
 */
interface SettingsRepository {
    public function get(string $key, mixed $default = null): mixed;
    public function set(string $key, mixed $value): void;
    /** @return array<string,mixed> */
    public function all(): array;
}
final class InMemorySettingsRepository implements SettingsRepository {
    public function __construct(private array $data = []) {}
    public function get(string $key, mixed $default = null): mixed { return $this->data[$key] ?? $default; }
    public function set(string $key, mixed $value): void { $this->data[$key] = $value; }
    public function all(): array { return $this->data; }
}
