<?php

namespace Modules\Nearbuy\Console;

use App\CentralLogics\SMS_module;
use Illuminate\Console\Command;
use Modules\Nearbuy\Services\NearbuySmsService;

class TestNearbuySmsCommand extends Command
{
    protected $signature = 'nearbuy:test-sms {phone : Receiver phone number} {--otp=123456 : OTP code to send}';

    protected $description = 'Send a test OTP through NearBuy (with SMS fallback)';

    public function handle(): int
    {
        $phone = $this->argument('phone');
        $otp = $this->option('otp');

        $this->info('NearBuy active: ' . (NearbuySmsService::isActive() ? 'yes' : 'no'));

        $nearbuyOnly = NearbuySmsService::send($phone, $otp);
        $this->line('NearBuy direct response: ' . $nearbuyOnly);

        $pipeline = SMS_module::send($phone, $otp);
        $this->line('Full pipeline response (NearBuy + fallback): ' . $pipeline);

        if ($pipeline === 'success') {
            $this->info('Test message dispatched successfully.');

            return self::SUCCESS;
        }

        $this->error('Message dispatch failed. Check storage/logs/laravel.log for NearBuy API details.');

        return self::FAILURE;
    }
}
