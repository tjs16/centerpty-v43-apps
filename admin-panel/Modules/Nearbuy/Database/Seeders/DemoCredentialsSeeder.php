<?php

namespace Modules\Nearbuy\Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class DemoCredentialsSeeder extends Seeder
{
    public function run(): void
    {
        if (!DB::table('admins')->where('email', 'admin@admin.com')->exists()) {
            DB::table('admins')->insert([
                'id' => 1,
                'f_name' => 'Demo',
                'l_name' => 'Admin',
                'phone' => '08012345678',
                'email' => 'admin@admin.com',
                'image' => 'def.png',
                'password' => bcrypt('12345678'),
                'role_id' => 1,
                'remember_token' => Str::random(10),
                'created_at' => now(),
                'updated_at' => now(),
            ]);
        } else {
            DB::table('admins')->where('email', 'admin@admin.com')->update([
                'role_id' => 1,
                'password' => bcrypt('12345678'),
                'updated_at' => now(),
            ]);
        }

        $nearbuyCredentials = json_encode([
            'gateway' => 'nearbuy',
            'mode' => 'live',
            'status' => 1,
            'appkey' => env('NEARBUY_DEMO_APPKEY', '13863f99-be45-4b4a-a6a8-488f826dc511'),
            'authkey' => env('NEARBUY_DEMO_AUTHKEY', 'GwIM59T2D4IahEAux3TyhhDjwdLcLNXbNZdqiOEOESk2sF6L40'),
            'sandbox' => env('NEARBUY_DEMO_SANDBOX', 1),
            'otp_template' => 'Your NearBuy test code is #OTP#',
        ]);

        DB::table('addon_settings')->updateOrInsert(
            ['key_name' => 'nearbuy', 'settings_type' => 'sms_config'],
            [
                'key_name' => 'nearbuy',
                'live_values' => $nearbuyCredentials,
                'test_values' => $nearbuyCredentials,
                'settings_type' => 'sms_config',
                'mode' => 'live',
                'is_active' => 1,
                'updated_at' => now(),
            ]
        );

        $fallbackCredentials = json_encode([
            'gateway' => 'twilio',
            'mode' => 'live',
            'status' => 1,
            'sid' => 'demo_sid',
            'messaging_service_sid' => 'demo_messaging_sid',
            'token' => 'demo_token',
            'from' => '+10000000000',
            'otp_template' => 'Fallback SMS code: #OTP#',
        ]);

        DB::table('addon_settings')->updateOrInsert(
            ['key_name' => 'twilio', 'settings_type' => 'sms_config'],
            [
                'live_values' => $fallbackCredentials,
                'test_values' => $fallbackCredentials,
                'mode' => 'live',
                'is_active' => 1,
                'updated_at' => now(),
            ]
        );

        foreach ([
            'otp_login_status' => '1',
            'phone_verification_status' => '1',
            'firebase_otp_verification' => '0',
        ] as $key => $value) {
            DB::table('business_settings')->updateOrInsert(
                ['key' => $key],
                ['value' => $value, 'updated_at' => now(), 'created_at' => now()]
            );
        }
    }
}
