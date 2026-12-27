<?php
declare(strict_types=1);
namespace Modules\CenterWa\Models;
use Illuminate\Database\Eloquent\Model;
/** Reusable message template with {placeholder} vars. GPL-3.0. */
class CenterWaTemplate extends Model {
    protected $table = 'centerwa_templates';
    protected $fillable = ['name', 'body', 'language'];
}
