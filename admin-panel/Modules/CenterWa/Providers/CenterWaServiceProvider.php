<?php
declare(strict_types=1);
namespace Modules\CenterWa\Providers;
use Illuminate\Support\ServiceProvider;
/**
 * CenterWa service provider (nWidart-style Laravel module).
 * Registers ONLY this module's config/routes/views/migrations/commands.
 * It edits no 6amMart core file. Original CenterWa code, GPL-3.0.
 */
class CenterWaServiceProvider extends ServiceProvider {
    public function register(): void {
        $this->mergeConfigFrom(__DIR__.'/../Config/config.php', 'centerwa');
        $this->app->bind(\Modules\CenterWa\Repositories\SettingsRepository::class, \Modules\CenterWa\Repositories\EloquentSettingsRepository::class);
    }
    public function boot(): void {
        $this->loadRoutesFrom(__DIR__.'/../Routes/web.php');
        $this->loadRoutesFrom(__DIR__.'/../Routes/api.php');
        $this->loadViewsFrom(__DIR__.'/../Resources/views', 'centerwa');
        $this->loadMigrationsFrom(__DIR__.'/../Database/Migrations');
        if ($this->app->runningInConsole()) {
            $this->commands([\Modules\CenterWa\Console\CheckGatewayHealth::class]);
        }
    }
}
