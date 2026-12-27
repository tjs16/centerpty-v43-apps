@extends('layouts.admin.app')

@section('title', translate('NearBuy SMS Gateway'))

@push('css_or_js')
@endpush

@section('content')
    <div class="content container-fluid">
        <div class="page-header">
            <h1 class="page-header-title">
                <span class="page-header-icon">
                    <img src="{{ asset('public/assets/admin/img/sms.png') }}" class="w--26" alt="">
                </span>
                <span>{{ translate('NearBuy SMS Gateway') }}</span>
            </h1>
            @include('admin-views.business-settings.partials.third-party-links')
        </div>

        <div class="alert alert-soft-info mb-4">
            {{ translate('NearBuy acts as the primary messaging gateway. If NearBuy fails, the system automatically falls back to your active SMS gateway. Both can remain enabled at the same time.') }}
        </div>

        <div class="row g-3">
            <div class="col-md-8">
                <div class="card">
                    <div class="card-header">
                        <h4 class="page-title mb-0">{{ translate('NearBuy Marts Configuration') }}</h4>
                    </div>
                    <div class="card-body p-30">
                        @php($values = $nearbuy?->live_values ?? [
                            'status' => 0,
                            'appkey' => '',
                            'authkey' => '',
                            'sandbox' => 0,
                            'otp_template' => 'Your verification code is #OTP#',
                            'otp_status' => 1,
                            'order_whatsapp_status' => 1,
                            'order_whatsapp_customer' => 1,
                            'order_whatsapp_vendor' => 1,
                            'order_whatsapp_deliveryman' => 1,
                            'order_whatsapp_admin' => 1,
                        ])

                        <form action="{{ route('admin.business-settings.third-party.nearbuy-module-update') }}" method="POST">
                            @csrf
                            <div class="d-flex align-items-center gap-4 gap-xl-5 mb-30">
                                <div class="custom-radio">
                                    <input class="{{ \App\Models\BusinessSetting::where('key', 'firebase_otp_verification')->first()?->value == 1 ? 'firebase-check' : '' }}"
                                           type="radio" id="nearbuy-active" name="status" value="1"
                                           {{ (int) ($values['status'] ?? 0) === 1 ? 'checked' : '' }}>
                                    <label for="nearbuy-active">{{ translate('messages.Active') }}</label>
                                </div>
                                <div class="custom-radio">
                                    <input type="radio" id="nearbuy-inactive" name="status" value="0"
                                           {{ (int) ($values['status'] ?? 0) === 1 ? '' : 'checked' }}>
                                    <label for="nearbuy-inactive">{{ translate('messages.Inactive') }}</label>
                                </div>
                            </div>

                            <div class="row g-3 mb-4">
                                <div class="col-md-6">
                                    <div class="form-floating">
                                        <label for="appkey" class="form-label">{{ translate('App Key') }} *</label>
                                        <input id="appkey" type="text" class="form-control" name="appkey"
                                               value="{{ env('APP_ENV') == 'demo' ? '' : ($values['appkey'] ?? '') }}" required>
                                    </div>
                                </div>

                                <div class="col-md-6">
                                    <div class="form-floating">
                                        <label for="authkey" class="form-label">{{ translate('Auth Key') }} *</label>
                                        <input id="authkey" type="text" class="form-control" name="authkey"
                                               value="{{ env('APP_ENV') == 'demo' ? '' : ($values['authkey'] ?? '') }}" required>
                                    </div>
                                </div>

                                <div class="col-12">
                                    <div class="form-floating">
                                        <label for="otp_template" class="form-label">{{ translate('OTP Template') }} *</label>
                                        <input id="otp_template" type="text" class="form-control" name="otp_template"
                                               placeholder="{{ translate('Your_Security_Pin_is') }} #OTP#"
                                               value="{{ env('APP_ENV') == 'demo' ? '' : ($values['otp_template'] ?? 'Your verification code is #OTP#') }}" required>
                                    </div>
                                </div>
                            </div>

                            <div class="row g-3 mb-4">
                                <div class="col-6 col-lg-4">
                                    <label class="toggle-switch toggle-switch-sm d-flex justify-content-between border rounded px-3 py-2 form-control">
                                        <span class="pr-2">{{ translate('Sandbox Mode') }}</span>
                                        <input type="checkbox" class="toggle-switch-input" name="sandbox" value="1"
                                               {{ (int) ($values['sandbox'] ?? 0) === 1 ? 'checked' : '' }}>
                                        <span class="toggle-switch-label text">
                                            <span class="toggle-switch-indicator"></span>
                                        </span>
                                    </label>
                                </div>

                                <div class="col-6 col-lg-4">
                                    <label class="toggle-switch toggle-switch-sm d-flex justify-content-between border rounded px-3 py-2 form-control">
                                        <span class="pr-2">{{ translate('WhatsApp OTP') }}</span>
                                        <input type="checkbox" class="toggle-switch-input" name="otp_status" value="1"
                                               {{ (int) ($values['otp_status'] ?? 1) === 1 ? 'checked' : '' }}>
                                        <span class="toggle-switch-label text">
                                            <span class="toggle-switch-indicator"></span>
                                        </span>
                                    </label>
                                </div>

                                <div class="col-6 col-lg-4">
                                    <label class="toggle-switch toggle-switch-sm d-flex justify-content-between border rounded px-3 py-2 form-control">
                                        <span class="pr-2">{{ translate('Order WhatsApp Notifications') }}</span>
                                        <input type="checkbox" class="toggle-switch-input" name="order_whatsapp_status" value="1"
                                               {{ (int) ($values['order_whatsapp_status'] ?? 1) === 1 ? 'checked' : '' }}>
                                        <span class="toggle-switch-label text">
                                            <span class="toggle-switch-indicator"></span>
                                        </span>
                                    </label>
                                </div>
                            </div>

                            <div class="row g-3 mb-4">
                                @foreach([
                                    'customer' => translate('Customer'),
                                    'vendor' => translate('Vendor'),
                                    'deliveryman' => translate('Deliveryman'),
                                    'admin' => translate('Admin'),
                                ] as $key => $label)
                                    <div class="col-6 col-lg-3">
                                        <label class="toggle-switch toggle-switch-sm d-flex justify-content-between border rounded px-3 py-2 form-control">
                                            <span class="pr-2">{{ $label }}</span>
                                            <input type="checkbox" class="toggle-switch-input" name="order_whatsapp_{{ $key }}" value="1"
                                                   {{ (int) ($values['order_whatsapp_' . $key] ?? 1) === 1 ? 'checked' : '' }}>
                                            <span class="toggle-switch-label text">
                                                <span class="toggle-switch-indicator"></span>
                                            </span>
                                        </label>
                                    </div>
                                @endforeach
                            </div>

                            <div class="d-flex justify-content-end">
                                <button type="submit" class="btn btn--primary demo_check">
                                    {{ translate('messages.Update') }}
                                </button>
                            </div>
                        </form>
                    </div>
                </div>
            </div>

            <div class="col-md-4">
                <div class="card">
                    <div class="card-body p-30">
                        <h5 class="mb-3">{{ translate('Fallback SMS Status') }}</h5>
                        @if($fallbackSmsActive)
                            <span class="badge badge-soft-success">{{ translate('Active SMS fallback configured') }}</span>
                            <p class="mt-3 mb-0 text-muted">
                                {{ translate('Configure fallback providers from the SMS Module page.') }}
                            </p>
                            <a href="{{ route('admin.business-settings.third-party.sms-module') }}" class="btn btn-outline-primary mt-3">
                                {{ translate('SMS Module') }}
                            </a>
                        @else
                            <span class="badge badge-soft-warning">{{ translate('No fallback SMS gateway active') }}</span>
                            <p class="mt-3 mb-0 text-muted">
                                {{ translate('Enable at least one SMS provider as fallback when NearBuy is unavailable.') }}
                            </p>
                            <a href="{{ route('admin.business-settings.third-party.sms-module') }}" class="btn btn-outline-primary mt-3">
                                {{ translate('Configure SMS Fallback') }}
                            </a>
                        @endif
                    </div>
                </div>
            </div>
        </div>
    </div>

    <div class="modal fade" id="firebase-modal">
        <div class="modal-dialog status-warning-modal">
            <div class="modal-content">
                <div class="modal-header">
                    <button type="button" class="close" data-dismiss="modal">
                        <span aria-hidden="true" class="tio-clear"></span>
                    </button>
                </div>
                <div class="modal-body pb-5 pt-0">
                    <div class="max-349 mx-auto mb-20">
                        <div class="text-center">
                            <img src="{{ asset('/public/assets/admin/img/modal/order-delivery-verification-on.png') }}" class="mb-20">
                            <h5 class="modal-title">{{ translate('messages.Note') }}</h5>
                            <p class="text--danger">
                                {{ translate('Currently_Your_FireBase_OTP_System_is_Active.Users_won’t_get_any_OTP_from_this_SMS_Gateway') }}
                            </p>
                        </div>
                        <div class="btn--container justify-content-center">
                            <button type="button" data-dismiss="modal" class="btn btn--primary min-w-120">{{ translate('OK') }}</button>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </div>
@endsection

@push('script_2')
    <script>
        "use strict";
        $(document).on('click', '.firebase-check', function (event) {
            event.preventDefault();
            $('#firebase-modal').modal('show');
        });
    </script>
@endpush
