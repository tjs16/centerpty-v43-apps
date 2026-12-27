<?php
declare(strict_types=1);
namespace Modules\CenterWa\Http\Requests;
use Illuminate\Foundation\Http\FormRequest;
use Modules\CenterWa\Services\PhoneNormalizer;
/** Validation for single-message sends. GPL-3.0. */
class SendMessageRequest extends FormRequest {
    public function authorize(): bool {
 if ((bool)config('centerwa.enabled', false)) return true;
 try { return (bool)app(\Modules\CenterWa\Repositories\SettingsRepository::class)->get('enabled', false); }
 catch (\Throwable $e) { return false; }
 }
    public function rules(): array {
        return [
            'to' => ['required', 'string', function ($attr, $value, $fail) {
                if (!PhoneNormalizer::isValid((string)$value, (string)config('centerwa.default_country_code', '507'))) $fail('Invalid phone number.');
            }],
            'text' => ['required_without:template', 'nullable', 'string', 'max:4096'],
            'template' => ['required_without:text', 'nullable', 'string', 'max:4096'],
            'vars' => ['nullable', 'array'],
            'confirm_live' => ['nullable', 'boolean'],
        ];
    }
}
