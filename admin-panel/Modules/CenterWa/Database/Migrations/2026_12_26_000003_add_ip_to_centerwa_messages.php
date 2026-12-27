<?php
declare(strict_types=1);
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
/** Add nullable request IP to centerwa_messages for OTP per-IP limits. GPL-3.0 original CenterWa. */
return new class extends Migration {
public function up(): void {
if (Schema::hasTable('centerwa_messages') && !Schema::hasColumn('centerwa_messages', 'ip_address')) {
Schema::table('centerwa_messages', function (Blueprint $t) { $t->string('ip_address', 45)->nullable(); $t->index(['ip_address', 'created_at']); });
}
}
public function down(): void {
if (Schema::hasTable('centerwa_messages') && Schema::hasColumn('centerwa_messages', 'ip_address')) {
Schema::table('centerwa_messages', function (Blueprint $t) { $t->dropIndex(['ip_address', 'created_at']); $t->dropColumn('ip_address'); });
}
}
};
