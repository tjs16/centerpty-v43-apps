<?php
declare(strict_types=1);
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
/** CenterWa tables: settings, contacts (CRM), messages, templates. GPL-3.0. Additive only. */
return new class extends Migration {
    public function up(): void {
        if (!Schema::hasTable('centerwa_settings')) {
            Schema::create('centerwa_settings', function (Blueprint $t) {
                $t->id(); $t->string('key')->unique(); $t->text('value')->nullable(); $t->timestamps();
            });
        }
        if (!Schema::hasTable('centerwa_contacts')) {
            Schema::create('centerwa_contacts', function (Blueprint $t) {
                $t->id(); $t->string('phone_e164')->unique(); $t->string('name')->nullable();
                $t->string('source')->default('whatsapp'); $t->string('stage')->default('new');
                $t->text('tags')->nullable(); $t->text('last_message')->nullable(); $t->timestamps();
            });
        }
        if (!Schema::hasTable('centerwa_messages')) {
            Schema::create('centerwa_messages', function (Blueprint $t) {
                $t->id(); $t->string('phone_e164'); $t->string('direction'); $t->string('type')->default('text');
                $t->text('body')->nullable(); $t->string('status')->default('queued');
                $t->boolean('dry_run')->default(true); $t->longText('gateway_response')->nullable(); $t->timestamps();
                $t->index(['phone_e164', 'created_at']);
            });
        }
        if (!Schema::hasTable('centerwa_templates')) {
            Schema::create('centerwa_templates', function (Blueprint $t) {
                $t->id(); $t->string('name')->unique(); $t->text('body'); $t->string('language')->default('en'); $t->timestamps();
            });
        }
    }
    public function down(): void {
        Schema::dropIfExists('centerwa_templates');
        Schema::dropIfExists('centerwa_messages');
        Schema::dropIfExists('centerwa_contacts');
        Schema::dropIfExists('centerwa_settings');
    }
};
