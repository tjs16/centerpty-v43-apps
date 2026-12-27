<?php
declare(strict_types=1);
namespace Modules\CenterWa\Models;
use Illuminate\Database\Eloquent\Model;
/** Gateway OTP reference (never stores the plaintext code). GPL-3.0. */
class CenterWaOtp extends Model {
    protected $table = 'centerwa_otps';
    protected $fillable = ['phone_e164', 'gateway_otp_id', 'expires_at', 'consumed_at'];
    protected $casts = ['expires_at' => 'datetime', 'consumed_at' => 'datetime'];
}
