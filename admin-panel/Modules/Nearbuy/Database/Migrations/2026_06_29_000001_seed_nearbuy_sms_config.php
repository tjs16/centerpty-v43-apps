<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

return new class extends Migration
{
    public function up(): void
    {
        $exists = DB::table('addon_settings')
            ->where('key_name', 'nearbuy')
            ->where('settings_type', 'sms_config')
            ->exists();

        if ($exists) {
            return;
        }

        $defaults = json_encode([
            'gateway' => 'nearbuy',
            'mode' => 'test',
            'status' => 0,
            'appkey' => '',
            'authkey' => '',
            'sandbox' => 0,
            'otp_template' => 'Your verification code is #OTP#',
            'otp_status' => 1,
        ]);

        DB::table('addon_settings')->insert([
            'id' => (string) Str::uuid(),
            'key_name' => 'nearbuy',
            'live_values' => $defaults,
            'test_values' => $defaults,
            'settings_type' => 'sms_config',
            'mode' => 'test',
            'is_active' => 0,
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    public function down(): void
    {
        DB::table('addon_settings')
            ->where('key_name', 'nearbuy')
            ->where('settings_type', 'sms_config')
            ->delete();
    }
};
