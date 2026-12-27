<?php
declare(strict_types=1);
use Illuminate\Support\Facades\Route;
use Modules\CenterWa\Http\Controllers\Admin\SettingsController;
/**
 * CenterWa admin routes. NOTE for test install: 6amMart admin pages live under
 * the existing admin auth/middleware. Verify the exact admin middleware name on
 * test.centerpty.com before enabling (see docs/ADMIN-INTEGRATION.md). GPL-3.0.
 */
Route::middleware(['web','admin'])->prefix(config('centerwa.admin_prefix', 'admin').'/centerwa')->name('centerwa.admin.')->group(function () {
    Route::get('/settings', [SettingsController::class, 'index'])->name('settings');
    Route::post('/settings', [SettingsController::class, 'update'])->name('settings.update');
    Route::get('/health', [SettingsController::class, 'health'])->name('health');
    Route::post('/test-send', [SettingsController::class, 'testSend'])->name('test-send');
});
