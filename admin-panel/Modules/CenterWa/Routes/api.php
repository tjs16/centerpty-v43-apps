<?php
declare(strict_types=1);
use Illuminate\Support\Facades\Route;
use Modules\CenterWa\Http\Controllers\Api\MessageController;
use Modules\CenterWa\Http\Controllers\WebhookController;
/** CenterWa API + webhook routes. GPL-3.0. */
Route::middleware(['api'])->prefix('api/centerwa')->name('centerwa.api.')->group(function () {
    Route::post('/messages/text', [MessageController::class, 'sendText'])->name('messages.send');
});
Route::post('/webhooks/centerwa', WebhookController::class)->name('centerwa.webhook');
