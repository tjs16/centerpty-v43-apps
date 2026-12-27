<?php
declare(strict_types=1);
namespace Modules\CenterWa\Models;
use Illuminate\Database\Eloquent\Model;
/** CRM contact created from inbound WhatsApp. GPL-3.0. */
class CenterWaContact extends Model {
    protected $table = 'centerwa_contacts';
    protected $fillable = ['phone_e164', 'name', 'source', 'stage', 'tags', 'last_message'];
}
