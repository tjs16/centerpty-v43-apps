<?php
declare(strict_types=1);
namespace Modules\CenterWa\Repositories;
/** Laravel DB implementation. Only used when Illuminate is present. */
final class EloquentSettingsRepository implements SettingsRepository {
    public function get(string $key, mixed $default = null): mixed {
        if (!class_exists(\Illuminate\Support\Facades\DB::class)) return $default;
        $row = \Illuminate\Support\Facades\DB::table('centerwa_settings')->where('key', $key)->first();
        if (!$row) return $default;
        $v = $row->value ?? null;
        $decoded = json_decode((string)$v, true);
        return json_last_error() === JSON_ERROR_NONE ? $decoded : $v;
    }
    public function set(string $key, mixed $value): void {
        \Illuminate\Support\Facades\DB::table('centerwa_settings')->updateOrInsert(
            ['key' => $key],
            ['value' => json_encode($value), 'updated_at' => date('Y-m-d H:i:s')]
        );
    }
    public function all(): array {
        $out = [];
        foreach (\Illuminate\Support\Facades\DB::table('centerwa_settings')->get() as $row) {
            $d = json_decode((string)$row->value, true);
            $out[$row->key] = json_last_error() === JSON_ERROR_NONE ? $d : $row->value;
        }
        return $out;
    }
}
