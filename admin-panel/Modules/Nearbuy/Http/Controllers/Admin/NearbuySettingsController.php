<?php

namespace Modules\Nearbuy\Http\Controllers\Admin;

use App\CentralLogics\Helpers;
use App\Http\Controllers\Controller;
use App\Models\Setting;
use Brian2694\Toastr\Facades\Toastr;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class NearbuySettingsController extends Controller
{
    public function index()
    {
        $nearbuy = Setting::where('settings_type', 'sms_config')
            ->where('key_name', 'nearbuy')
            ->first();

        $fallbackSmsActive = Setting::where('settings_type', 'sms_config')
            ->where('key_name', '!=', 'nearbuy')
            ->whereJsonContains('live_values->status', '1')
            ->exists();

        $module_type = 'settings';

        return view('nearbuy::admin.settings', compact('nearbuy', 'fallbackSmsActive', 'module_type'));
    }

    public function update(Request $request)
    {
        $loginSetupStatus = Helpers::get_business_settings('otp_login_status') ?? 0;
        $isFirebaseActive = Helpers::get_business_settings('firebase_otp_verification') ?? 0;
        $phoneVerificationStatus = Helpers::get_business_settings('phone_verification_status') ?? 0;

        $fallbackSmsActive = Setting::where('settings_type', 'sms_config')
            ->where('key_name', '!=', 'nearbuy')
            ->whereJsonContains('live_values->status', '1')
            ->exists();

        // Either switching the gateway off or switching its OTP off leaves phone
        // logins with no way to deliver a code, so both are gated the same way.
        $otpDeliveryDisabled = ((int) $request['status'] === 0) || !$request->has('otp_status');

        if (!$isFirebaseActive && !$fallbackSmsActive && $loginSetupStatus && $otpDeliveryDisabled) {
            Toastr::warning(translate('otp_login_status_is_enabled_in_login_setup._First_disable_from_login_setup.'));

            return redirect()->back();
        }

        if (!$isFirebaseActive && !$fallbackSmsActive && $phoneVerificationStatus && $otpDeliveryDisabled) {
            Toastr::warning(translate('phone_verification_status_is_enabled_in_login_setup._First_disable_from_login_setup.'));

            return redirect()->back();
        }

        $credentials = json_encode([
            'gateway' => 'nearbuy',
            'mode' => $request['status'] == 1 ? 'live' : 'test',
            'status' => $request['status'],
            'appkey' => $request['appkey'],
            'authkey' => $request['authkey'],
            'sandbox' => $request['sandbox'] ?? 0,
            'otp_template' => $request['otp_template'] ?? 'Your verification code is #OTP#',
            'otp_status' => $request->has('otp_status') ? 1 : 0,
            'order_whatsapp_status' => $request->has('order_whatsapp_status') ? 1 : 0,
            'order_whatsapp_customer' => $request->has('order_whatsapp_customer') ? 1 : 0,
            'order_whatsapp_vendor' => $request->has('order_whatsapp_vendor') ? 1 : 0,
            'order_whatsapp_deliveryman' => $request->has('order_whatsapp_deliveryman') ? 1 : 0,
            'order_whatsapp_admin' => $request->has('order_whatsapp_admin') ? 1 : 0,
        ]);

        DB::table('addon_settings')->updateOrInsert(
            ['key_name' => 'nearbuy', 'settings_type' => 'sms_config'],
            [
                'key_name' => 'nearbuy',
                'live_values' => $credentials,
                'test_values' => $credentials,
                'settings_type' => 'sms_config',
                'mode' => $request['status'] == 1 ? 'live' : 'test',
                'is_active' => $request['status'] == 1 ? 1 : 0,
            ]
        );

        Toastr::success(translate('messages.configuration_updated_successfully'));

        return back();
    }
}
