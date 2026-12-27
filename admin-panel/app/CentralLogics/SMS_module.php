<?php

namespace App\CentralLogics;

use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Modules\Nearbuy\Services\NearbuySmsService;
use Twilio\Rest\Client;

class SMS_module
{
    public static function send($receiver, $otp)
    {
        // 1) NearBuy WhatsApp (primary)
        if (class_exists(NearbuySmsService::class) && NearbuySmsService::isOtpEnabled()) {
            $response = NearbuySmsService::send($receiver, $otp);
            if ($response === 'success') {
                return $response;
            }
            Log::warning('NearBuy OTP send failed, trying other WhatsApp gateways', [
                'to' => $receiver,
                'response' => $response,
            ]);
        }

        // 2) Dedicated WhatsApp gateway in addon_settings
        $config = self::get_settings('whatsapp');
        if (isset($config) && (string)($config['status'] ?? '0') === '1') {
            $response = self::whatsapp($receiver, $otp);
            if ($response === 'success') {
                return $response;
            }
        }

        // 3) SMS fallbacks
        $config = self::get_settings('twilio');
        if (isset($config) && $config['status'] == 1) {
            return self::twilio($receiver, $otp);
        }

        $config = self::get_settings('nexmo');
        if (isset($config) && $config['status'] == 1) {
            return self::nexmo($receiver, $otp);
        }

        $config = self::get_settings('2factor');
        if (isset($config) && $config['status'] == 1) {
            return self::two_factor($receiver, $otp);
        }

        $config = self::get_settings('msg91');
        if (isset($config) && $config['status'] == 1) {
            return self::msg_91($receiver, $otp);
        }

        $config = self::get_settings('alphanet_sms');
        if (isset($config) && $config['status'] == 1) {
            return self::alphanet_sms($receiver, $otp);
        }

        return 'not_found';
    }

    public static function whatsapp($receiver, $otp): string
    {
        $config = self::get_settings('whatsapp');
        if (!isset($config) || (string)($config['status'] ?? '0') !== '1') {
            return 'error';
        }

        $message = str_replace('#OTP#', (string)$otp, $config['otp_template'] ?? 'Your OTP is #OTP#');
        $apiurl = $config['nodeurl'] ?? '';
        if ($apiurl === '') {
            return 'error';
        }
        // nodeurl may already include /send
        if (!str_ends_with(rtrim($apiurl, '/'), '/send')) {
            $apiurl = rtrim($apiurl, '/') . '/send';
        }

        $data = [
            'receiver' => $receiver,
            'msgtext' => $message,
            'token' => $config['token'] ?? '',
        ];

        try {
            $ch = curl_init();
            curl_setopt($ch, CURLOPT_HTTPHEADER, ['Content-Type: application/x-www-form-urlencoded']);
            curl_setopt($ch, CURLOPT_CUSTOMREQUEST, 'POST');
            curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
            curl_setopt($ch, CURLOPT_POSTFIELDS, http_build_query($data));
            curl_setopt($ch, CURLOPT_URL, $apiurl);
            curl_setopt($ch, CURLOPT_TIMEOUT, 30);
            curl_setopt($ch, CURLOPT_SSL_VERIFYHOST, 0);
            curl_setopt($ch, CURLOPT_SSL_VERIFYPEER, 0);
            $response = curl_exec($ch);
            $err = curl_error($ch);
            $httpCode = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
            curl_close($ch);

            if ($err) {
                Log::warning('WhatsApp OTP cURL error', ['error' => $err, 'to' => $receiver]);
                return 'error';
            }

            $res = json_decode($response, true);
            if ($httpCode >= 200 && $httpCode < 300 && (is_array($res) ? (!empty($res['id']) || !empty($res['success']) || (($res['status'] ?? '') === 'success')) : true)) {
                return 'success';
            }

            // Some providers return plain success text
            if (is_string($response) && stripos($response, 'success') !== false) {
                return 'success';
            }

            Log::warning('WhatsApp OTP API error', ['http_code' => $httpCode, 'response' => $response, 'to' => $receiver]);
            return 'error';
        } catch (\Exception $e) {
            Log::warning('WhatsApp OTP exception', ['message' => $e->getMessage(), 'to' => $receiver]);
            return 'error';
        }
    }

    public static function twilio($receiver, $otp): string
    {
        $config = self::get_settings('twilio');
        $response = 'error';
        if (isset($config) && $config['status'] == 1) {
            $message = str_replace("#OTP#", $otp, $config['otp_template']);
            $sid = $config['sid'];
            $token = $config['token'];
            try {
                $twilio = new Client($sid, $token);
                $twilio->messages->create($receiver, [
                    "messagingServiceSid" => $config['messaging_service_sid'],
                    "body" => $message
                ]);
                $response = 'success';
            } catch (\Exception $exception) {
                $response = 'error';
            }
        }
        return $response;
    }

    public static function nexmo($receiver, $otp): string
    {
        $config = self::get_settings('nexmo');
        $response = 'error';
        if (isset($config) && $config['status'] == 1) {
            $message = str_replace("#OTP#", $otp, $config['otp_template']);
            try {
                $ch = curl_init();
                curl_setopt($ch, CURLOPT_URL, 'https://rest.nexmo.com/sms/json');
                curl_setopt($ch, CURLOPT_RETURNTRANSFER, 1);
                curl_setopt($ch, CURLOPT_POST, 1);
                curl_setopt($ch, CURLOPT_POSTFIELDS, "from=".$config['from']."&text=".$message."&to=".$receiver."&api_key=".$config['api_key']."&api_secret=".$config['api_secret']);
                curl_setopt($ch, CURLOPT_HTTPHEADER, ['Content-Type: application/x-www-form-urlencoded']);
                curl_exec($ch);
                curl_close($ch);
                $response = 'success';
            } catch (\Exception $exception) {
                $response = 'error';
            }
        }
        return $response;
    }

    public static function two_factor($receiver, $otp): string
    {
        $config = self::get_settings('2factor');
        $response = 'error';
        if (isset($config) && $config['status'] == 1) {
            $api_key = $config['api_key'];
            $otp_template = $config['otp_template'] ?? 'Your OTP is: #OTP#';
            $apiUrl = sprintf(
                'https://2factor.in/API/V1/%s/SMS/%s/%s/%s',
                urlencode($api_key),
                urlencode($receiver),
                urlencode($otp),
                urlencode($otp_template)
            );
            $curl = curl_init();
            curl_setopt_array($curl, [
                CURLOPT_URL => $apiUrl,
                CURLOPT_RETURNTRANSFER => true,
                CURLOPT_TIMEOUT => 30,
                CURLOPT_CUSTOMREQUEST => "GET",
            ]);
            $result = curl_exec($curl);
            $err = curl_error($curl);
            curl_close($curl);
            $response = $err ? $err : 'success';
        }
        return $response;
    }

    public static function msg_91($receiver, $otp): string
    {
        $config = self::get_settings('msg91');
        $response = 'error';
        if (isset($config) && $config['status'] == 1) {
            $receiver = str_replace("+", "", $receiver);
            $curl = curl_init();
            curl_setopt_array($curl, [
                CURLOPT_URL => "https://api.msg91.com/api/v5/otp?template_id=" . $config['template_id'] . "&mobile=" . $receiver . "&authkey=" . $config['auth_key'],
                CURLOPT_RETURNTRANSFER => true,
                CURLOPT_TIMEOUT => 30,
                CURLOPT_CUSTOMREQUEST => "GET",
                CURLOPT_POSTFIELDS => "{\"OTP\":\"$otp\"}",
                CURLOPT_HTTPHEADER => ["content-type: application/json"],
            ]);
            curl_exec($curl);
            $err = curl_error($curl);
            curl_close($curl);
            $response = !$err ? 'success' : 'error';
        }
        return $response;
    }

    public static function alphanet_sms($receiver, $otp, $message = null): string
    {
        $config = self::get_settings('alphanet_sms');
        $response = 'error';
        if (isset($config) && $config['status'] == 1) {
            if ($message == null) {
                $message = str_replace("#OTP#", $otp, $config['otp_template']);
            }
            $receiver = str_replace("+", "", $receiver);
            $postfields = [
                'api_key' => $config['api_key'],
                'msg' => $message,
                'to' => $receiver,
            ];
            if (!empty($config['sender_id'])) {
                $postfields['sender_id'] = $config['sender_id'];
            }
            $curl = curl_init();
            curl_setopt_array($curl, [
                CURLOPT_URL => 'https://api.sms.net.bd/sendsms',
                CURLOPT_RETURNTRANSFER => true,
                CURLOPT_CUSTOMREQUEST => 'POST',
                CURLOPT_POSTFIELDS => $postfields,
            ]);
            $result = curl_exec($curl);
            curl_close($curl);
            $response = ((int) data_get(json_decode($result, true), 'error') === 0) ? 'success' : 'error';
        }
        return $response;
    }

    public static function get_settings($name)
    {
        $config = DB::table('addon_settings')->where('key_name', $name)
            ->where('settings_type', 'sms_config')->first();

        if (isset($config) && !is_null($config->live_values)) {
            return json_decode($config->live_values, true);
        }
        return null;
    }
}
