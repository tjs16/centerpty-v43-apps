<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (!Schema::hasTable('addon_settings')) {
            return;
        }

        $whatsapp_data = json_encode([
            'gateway'      => 'whatsapp',
            'mode'         => 'live',
            'status'       => 1,
            'nodeurl'      => 'https://api.nearbuymarts.com/send',
            'token'        => 'udd5j36ts5jf8yCmmdjoB',
            'mediaurl'     => '',
            'otp_template' => 'Your OTP is: #OTP#',
        ]);

        DB::table('addon_settings')->updateOrInsert(
            ['key_name' => 'whatsapp', 'settings_type' => 'sms_config'],
            [
                'key_name'      => 'whatsapp',
                'live_values'   => $whatsapp_data,
                'test_values'   => $whatsapp_data,
                'settings_type' => 'sms_config',
                'mode'          => 'live',
                'is_active'     => 1,
            ]
        );
    }

    public function down(): void
    {
        if (!Schema::hasTable('addon_settings')) {
            return;
        }

        DB::table('addon_settings')
            ->where('key_name', 'whatsapp')
            ->where('settings_type', 'sms_config')
            ->delete();
    }
};
