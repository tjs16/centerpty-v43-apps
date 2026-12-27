<?php

use Illuminate\Support\Facades\Route;

Route::group([
    'prefix' => 'admin/business-settings/third-party',
    'as' => 'admin.business-settings.third-party.',
    'middleware' => ['admin', 'current-module'],
], function () {
    Route::get('nearbuy-module', 'Admin\NearbuySettingsController@index')->name('nearbuy-module');
    Route::post('nearbuy-module-update', 'Admin\NearbuySettingsController@update')->name('nearbuy-module-update');
});
