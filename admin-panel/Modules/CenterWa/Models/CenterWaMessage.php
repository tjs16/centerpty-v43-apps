<?php
declare(strict_types=1);
namespace Modules\CenterWa\Models;
use Illuminate\Database\Eloquent\Model;
/** One inbound or outbound CenterWa message log row. GPL-3.0. */
class CenterWaMessage extends Model {
    protected $table = 'centerwa_messages';
    protected $fillable = ['phone_e164', 'direction', 'type', 'body', 'status', 'dry_run', 'gateway_response'];
    protected $casts = ['dry_run' => 'boolean'];
}
