<?php
declare(strict_types=1);
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
/** OTP references only — no plaintext codes are ever stored. GPL-3.0. */
return new class extends Migration {
    public function up(): void {
        if (!Schema::hasTable('centerwa_otps')) {
            Schema::create('centerwa_otps', function (Blueprint $t) {
                $t->id(); $t->string('phone_e164'); $t->string('gateway_otp_id')->nullable();
                $t->timestamp('expires_at')->nullable(); $t->timestamp('consumed_at')->nullable(); $t->timestamps();
                $t->index(['phone_e164', 'created_at']);
            });
        }
    }
    public function down(): void { Schema::dropIfExists('centerwa_otps'); }
};
