<?php
declare(strict_types=1);
namespace Modules\CenterWa\Console;
use Illuminate\Console\Command;
use Modules\CenterWa\Repositories\SettingsRepository;
use Modules\CenterWa\Services\GatewayClient;
/** `php artisan centerwa:health` — read-only gateway health check. GPL-3.0. */
class CheckGatewayHealth extends Command {
    protected $signature = 'centerwa:health';
    protected $description = 'Check the configured CenterWa WhatsApp gateway health (read-only)';
    public function handle(SettingsRepository $settings): int {
        $client = new GatewayClient(
            (string)($settings->get('gateway_base_url') ?: config('centerwa.gateway_base_url', '')),
            (string)($settings->get('gateway_api_key') ?: config('centerwa.gateway_api_key', '')),
            (bool)config('centerwa.dry_run', true),
        );
        $res = $client->health();
        $this->info('CenterWa gateway health: '.($res['ok'] ? 'OK' : 'NOT OK').' (HTTP '.$res['status'].')');
        $this->line(json_encode($res['body']));
        return $res['ok'] ? self::SUCCESS : self::FAILURE;
    }
}
