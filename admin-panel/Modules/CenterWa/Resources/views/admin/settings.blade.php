@extends('layouts.admin.app')
@section('title', 'CenterWa Settings')
@section('content')
@php
    $gwOk = !empty($gateway_health['ok']);
    $gwBody = is_array($gateway_health['body'] ?? null) ? $gateway_health['body'] : [];
    $gwPairing = (string)($gwBody['pairing'] ?? ($gwOk ? 'connected' : 'unreachable'));
    $gwMasked = (string)($gwBody['connected_number_masked'] ?? $gwBody['sender_number_masked'] ?? '');
    $gwCapacity = (int)($gwBody['total_capacity_per_hour'] ?? $per_hour_cap);
    $gwSendersCount = (int)($gwBody['active_senders'] ?? count($gateway_senders ?? []) ?: 1);
@endphp

<style>
  .cw-admin {
    --cw-bg: #f1f5f9;
    --cw-surface: #ffffff;
    --cw-surface-muted: #f8fafc;
    --cw-border: #dbe3ec;
    --cw-border-strong: #94a3b8;
    --cw-text: #0f172a;
    --cw-muted: #475569;
    --cw-primary: #0b5ea8;
    --cw-primary-hover: #084880;
    --cw-ok-bg: #dcfce7;
    --cw-ok-fg: #14532d;
    --cw-warn-bg: #fef3c7;
    --cw-warn-fg: #78350f;
    --cw-err-bg: #fee2e2;
    --cw-err-fg: #7f1d1d;
    --cw-info-bg: #e0f2fe;
    --cw-info-fg: #0c4a6e;
    --cw-t-xl: 28px;
    --cw-t-lg: 18px;
    --cw-t-md: 14px;
    --cw-t-sm: 12px;
    color: var(--cw-text);
    font-size: var(--cw-t-md);
    line-height: 1.5;
    padding-bottom: 88px;
    overflow-x: hidden;
  }
  .cw-admin *, .cw-admin *::before, .cw-admin *::after { box-sizing: border-box; }
  .cw-t-xl { font-size: var(--cw-t-xl); font-weight: 700; line-height: 1.2; margin: 0; }
  .cw-t-lg { font-size: var(--cw-t-lg); font-weight: 600; line-height: 1.3; margin: 0; }
  .cw-t-md { font-size: var(--cw-t-md); font-weight: 400; line-height: 1.5; margin: 0; }
  .cw-t-sm { font-size: var(--cw-t-sm); font-weight: 400; line-height: 1.4; margin: 0; }
  .cw-muted { color: var(--cw-muted); }

  /* Rule 4, 5, 6: Full-bleed top status strip + single floating layered panel */
  .cw-hero {
    margin: -16px -16px 24px -16px;
    padding: 24px 24px 32px 24px;
    background:
      radial-gradient(circle at 10% 0%, rgba(56, 189, 248, 0.28), transparent 48%),
      linear-gradient(135deg, #0b3c68 0%, #0f4c81 60%, #0e606e 100%);
    color: #ffffff;
  }
  .cw-hero-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 16px;
    flex-wrap: wrap;
    margin-bottom: 16px;
  }
  .cw-status-panel {
    background: rgba(255, 255, 255, 0.94);
    backdrop-filter: blur(12px);
    -webkit-backdrop-filter: blur(12px);
    border: 1px solid rgba(255, 255, 255, 0.72);
    border-radius: 16px;
    padding: 24px;
    color: var(--cw-text);
    box-shadow: 0 16px 40px -12px rgba(15, 23, 42, 0.22);
  }
  .cw-status-grid {
    display: grid;
    grid-template-columns: minmax(0, 1.5fr) repeat(3, minmax(0, 1fr));
    gap: 16px;
    align-items: center;
  }
  .cw-status-row { display: flex; align-items: center; gap: 8px; flex-wrap: wrap; }
  .cw-dot { width: 12px; height: 12px; border-radius: 999px; background: #64748b; flex-shrink: 0; }
  .cw-dot.is-ok { background: #16a34a; }
  .cw-dot.is-warn { background: #d97706; }
  .cw-dot.is-err { background: #dc2626; }
  .cw-stat {
    border-left: 1px solid var(--cw-border);
    padding-left: 16px;
    display: flex;
    flex-direction: column;
    gap: 4px;
  }

  .cw-badge {
    display: inline-flex;
    align-items: center;
    padding: 4px 8px;
    border-radius: 999px;
    font-size: var(--cw-t-sm);
    font-weight: 600;
    background: var(--cw-info-bg);
    color: var(--cw-info-fg);
    white-space: nowrap;
  }
  .cw-badge.is-ok { background: var(--cw-ok-bg); color: var(--cw-ok-fg); }
  .cw-badge.is-warn { background: var(--cw-warn-bg); color: var(--cw-warn-fg); }
  .cw-badge.is-err { background: var(--cw-err-bg); color: var(--cw-err-fg); }

  /* Alert */
  .cw-alert {
    padding: 16px;
    border-radius: 8px;
    background: var(--cw-ok-bg);
    color: var(--cw-ok-fg);
    font-weight: 600;
    margin-bottom: 24px;
    border: 1px solid #86efac;
  }

  /* Solid white cards ONLY below top strip — no glass behind inputs */
  .cw-stack { display: flex; flex-direction: column; gap: 24px; }
  .cw-card {
    background: var(--cw-surface);
    border: 1px solid var(--cw-border);
    border-radius: 12px;
    padding: 24px;
  }
  .cw-card-head {
    display: flex;
    align-items: flex-start;
    justify-content: space-between;
    gap: 16px;
    flex-wrap: wrap;
    margin-bottom: 16px;
    padding-bottom: 16px;
    border-bottom: 1px solid var(--cw-border);
  }
  .cw-grid-2 { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 16px; }
  .cw-grid-3 { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 16px; }
  .cw-field { display: flex; flex-direction: column; gap: 4px; }
  .cw-field label {
    font-size: var(--cw-t-md);
    font-weight: 600;
    color: var(--cw-text);
    margin: 0;
  }
  .cw-admin input[type="text"],
  .cw-admin input[type="url"],
  .cw-admin input[type="password"],
  .cw-admin input[type="number"],
  .cw-admin input[type="time"],
  .cw-admin select,
  .cw-admin textarea {
    width: 100%;
    min-height: 44px;
    padding: 8px 16px;
    border: 1px solid var(--cw-border-strong);
    border-radius: 8px;
    background: var(--cw-surface);
    color: var(--cw-text);
    font-size: var(--cw-t-md);
    font-family: inherit;
  }
  .cw-admin textarea { min-height: 80px; padding: 16px; resize: vertical; }
  .cw-admin input:focus, .cw-admin select:focus, .cw-admin textarea:focus {
    outline: 2px solid var(--cw-primary);
    outline-offset: 2px;
    border-color: var(--cw-primary);
  }

  /* Toggle rows (44px min tap target) */
  .cw-toggle-grid { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 8px; }
  .cw-toggle {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 16px;
    min-height: 48px;
    padding: 8px 16px;
    border: 1px solid var(--cw-border);
    border-radius: 8px;
    background: var(--cw-surface-muted);
    cursor: pointer;
    margin: 0;
  }
  .cw-toggle input[type="checkbox"] {
    width: 20px;
    height: 20px;
    margin: 0;
    accent-color: var(--cw-primary);
    flex-shrink: 0;
  }

  /* Buttons */
  .cw-btn {
    display: inline-flex;
    align-items: center;
    justify-content: center;
    min-height: 44px;
    padding: 8px 16px;
    border-radius: 8px;
    border: 1px solid var(--cw-border-strong);
    background: var(--cw-surface);
    color: var(--cw-text);
    font-size: var(--cw-t-md);
    font-weight: 600;
    cursor: pointer;
    text-decoration: none;
    white-space: nowrap;
  }
  .cw-btn:hover { background: var(--cw-surface-muted); }
  .cw-btn-primary {
    background: var(--cw-primary);
    border-color: var(--cw-primary);
    color: #ffffff;
  }
  .cw-btn-primary:hover { background: var(--cw-primary-hover); color: #ffffff; }
  .cw-btn-on-dark {
    background: rgba(255, 255, 255, 0.14);
    border-color: rgba(255, 255, 255, 0.36);
    color: #ffffff;
  }
  .cw-btn-on-dark:hover { background: rgba(255, 255, 255, 0.24); color: #ffffff; }

  /* Sticky primary Save bar */
  .cw-save-bar {
    position: sticky;
    bottom: 16px;
    z-index: 20;
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 16px;
    flex-wrap: wrap;
    padding: 16px 24px;
    background: var(--cw-surface);
    border: 1px solid var(--cw-border);
    border-radius: 12px;
    box-shadow: 0 8px 24px -8px rgba(15, 23, 42, 0.16);
    margin-top: 24px;
  }

  /* Template accordion cards */
  .cw-tpl-item {
    border: 1px solid var(--cw-border);
    border-radius: 8px;
    background: var(--cw-surface-muted);
    padding: 16px;
  }
  .cw-tpl-item summary {
    cursor: pointer;
    min-height: 44px;
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    font-weight: 600;
    color: var(--cw-text);
  }
  .cw-tpl-body { margin-top: 16px; }
  .cw-pre {
    background: #0f172a;
    color: #e2e8f0;
    padding: 16px;
    border-radius: 8px;
    font-size: var(--cw-t-sm);
    white-space: pre-wrap;
    word-break: break-word;
    margin-top: 16px;
  }
  .cw-sender-chip {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 8px;
    min-height: 48px;
    padding: 8px 16px;
    border: 1px solid var(--cw-border);
    border-radius: 8px;
    background: var(--cw-surface-muted);
    margin: 0;
    cursor: pointer;
  }
  .cw-sender-chip input[type="checkbox"] {
    width: 20px;
    height: 20px;
    margin: 0;
    accent-color: var(--cw-primary);
  }

  @media (max-width: 900px) {
    .cw-hero { margin: -8px -8px 16px -8px; padding: 16px 16px 24px 16px; }
    .cw-status-grid { grid-template-columns: 1fr; gap: 16px; }
    .cw-stat { border-left: 0; border-top: 1px solid var(--cw-border); padding-left: 0; padding-top: 16px; }
    .cw-grid-2, .cw-grid-3, .cw-toggle-grid { grid-template-columns: 1fr; }
    .cw-card { padding: 16px; }
    .cw-save-bar { padding: 16px; }
  }
</style>

<div class="container-fluid cw-admin">
  <!-- Full-bleed top status strip -->
  <div class="cw-hero">
    <div class="cw-hero-head">
      <div>
        <h1 class="cw-t-xl" style="color:#ffffff;">CenterWa settings <span class="cw-badge">v0.1.2</span></h1>
        <p class="cw-t-sm" style="color:#dbeafe; margin-top:4px;">Standalone WhatsApp connector for Centerpty admin (6amMart v4.3 safe, no core edits).</p>
      </div>
      <div style="display:flex; gap:8px; flex-wrap:wrap;">
        <a href="{{ route('centerwa.admin.health') }}" class="cw-btn cw-btn-on-dark" target="_blank" rel="noopener">Check health JSON</a>
      </div>
    </div>

    <!-- Layered status panel -->
    <div class="cw-status-panel" role="region" aria-label="Gateway health status">
      <div class="cw-status-grid">
        <div style="display:flex; flex-direction:column; gap:8px;">
          <div class="cw-status-row">
            <span class="cw-dot {{ $gwOk ? 'is-ok' : 'is-err' }}" aria-hidden="true"></span>
            <span class="cw-t-xl">{{ $gwOk ? ($gwPairing === 'connected' ? 'Gateway healthy' : 'Gateway online') : 'Gateway unreachable' }}</span>
          </div>
          <div class="cw-status-row">
            <span class="cw-badge {{ $enabled ? 'is-ok' : 'is-warn' }}">{{ $enabled ? 'CenterWa ON' : 'CenterWa OFF' }}</span>
            <span class="cw-badge {{ $dry_run ? 'is-warn' : 'is-ok' }}">{{ $dry_run ? 'Dry-run ON' : 'Live mode' }}</span>
            <span class="cw-badge {{ $otp_enabled ? 'is-ok' : '' }}">{{ $otp_enabled ? 'OTP ON' : 'OTP OFF' }}</span>
          </div>
        </div>
        <div class="cw-stat">
          <span class="cw-t-sm cw-muted">Sender ending</span>
          <span class="cw-t-lg">{{ $gwMasked !== '' ? $gwMasked : ($sender_number !== '' ? $sender_number : 'Unset') }}</span>
        </div>
        <div class="cw-stat">
          <span class="cw-t-sm cw-muted">Rotation capacity</span>
          <span class="cw-t-lg">{{ $gwCapacity }}/hr ({{ $gwSendersCount }})</span>
        </div>
        <div class="cw-stat">
          <span class="cw-t-sm cw-muted">Live env gate</span>
          <span class="cw-t-lg">{{ !empty($allow_live_send) ? 'Allowed' : 'Blocked' }}</span>
        </div>
      </div>
    </div>
  </div>

  @if (session('status'))
    <div class="cw-alert">{{ session('status') }}</div>
  @endif

  <form method="POST" action="{{ route('centerwa.admin.settings.update') }}" id="centerwa-settings-form">
    @csrf
    <div class="cw-stack">

      <!-- 1. Connection & Safety -->
      <section class="cw-card">
        <div class="cw-card-head">
          <div>
            <h2 class="cw-t-lg">Connection &amp; safety</h2>
            <p class="cw-t-sm cw-muted">Secrets stay write-only and server-side. Leave blank to keep existing keys.</p>
          </div>
        </div>

        <div class="cw-toggle-grid" style="margin-bottom:16px;">
          <label class="cw-toggle">
            <span class="cw-t-md"><strong>Enable CenterWa</strong></span>
            <input type="checkbox" name="enabled" value="1" @checked($enabled)>
          </label>
          <label class="cw-toggle">
            <span class="cw-t-md"><strong>Dry-run</strong> <span class="cw-t-sm cw-muted">(send nothing real)</span></span>
            <input type="checkbox" name="dry_run" value="1" @checked($dry_run)>
          </label>
        </div>

        <div class="cw-grid-2">
          <div class="cw-field">
            <label for="cw_gateway_base_url">Gateway base URL</label>
            <input id="cw_gateway_base_url" type="url" name="gateway_base_url" value="{{ $gateway_base_url }}" placeholder="https://gateway.example.com or http://127.0.0.1:3099">
          </div>
          <div class="cw-field">
            <label for="cw_api_key_header">Gateway API key header</label>
            <input id="cw_api_key_header" type="text" name="gateway_api_key_header" value="{{ $gateway_api_key_header }}" placeholder="X-API-Key">
          </div>
          <div class="cw-field">
            <label for="cw_sender_number">Sender number label</label>
            <input id="cw_sender_number" type="text" name="sender_number" value="{{ $sender_number }}" placeholder="+507 ...">
          </div>
          <div class="cw-field">
            <label for="cw_admin_alert_phone">Admin alert WhatsApp</label>
            <input id="cw_admin_alert_phone" type="text" name="admin_alert_phone" value="{{ $admin_alert_phone }}" placeholder="+507 ...">
          </div>
          <div class="cw-field">
            <label for="cw_gateway_api_key">Gateway API key <span class="cw-t-sm cw-muted">{{ $api_key_set ? '(set — blank to keep)' : '(not set)' }}</span></label>
            <input id="cw_gateway_api_key" type="password" name="gateway_api_key" value="" autocomplete="new-password" placeholder="Leave blank to keep">
          </div>
          <div class="cw-field">
            <label for="cw_webhook_secret">Webhook secret <span class="cw-t-sm cw-muted">{{ $webhook_secret_set ? '(set — blank to keep)' : '(not set)' }}</span></label>
            <input id="cw_webhook_secret" type="password" name="webhook_secret" value="" autocomplete="new-password" placeholder="Leave blank to keep">
          </div>
        </div>
      </section>

      <!-- 2. Multi-Number Rotation & Anti-Ban -->
      <section class="cw-card">
        <div class="cw-card-head">
          <div>
            <h2 class="cw-t-lg">Multi-number rotation &amp; anti-ban</h2>
            <p class="cw-t-sm cw-muted">Rotate sends across multiple WhatsApp numbers so 3 numbers at 30/hr give 90/hr safely.</p>
          </div>
        </div>

        <div class="cw-grid-3" style="margin-bottom:16px;">
          <div class="cw-field">
            <label for="cw_rotation_mode">Rotation mode</label>
            <select id="cw_rotation_mode" name="rotation_mode">
              <option value="failover_only" @selected(($rotation_mode ?? 'failover_only') === 'failover_only')>Failover only (first number, then next)</option>
              <option value="round_robin" @selected(($rotation_mode ?? '') === 'round_robin')>Round-robin (even spread)</option>
              <option value="least_used_hour" @selected(($rotation_mode ?? '') === 'least_used_hour')>Least used this hour</option>
            </select>
          </div>
          <div class="cw-field">
            <label for="cw_per_hour_cap">Per-hour cap (per line)</label>
            <input id="cw_per_hour_cap" type="number" name="per_hour_cap" value="{{ $per_hour_cap }}" min="1" max="10000">
          </div>
          <div class="cw-field">
            <label for="cw_per_day_cap">Per-day cap (per line)</label>
            <input id="cw_per_day_cap" type="number" name="per_day_cap" value="{{ $per_day_cap ?? 500 }}" min="1" max="100000">
          </div>
          <div class="cw-field">
            <label for="cw_min_gap_seconds">Min gap seconds</label>
            <input id="cw_min_gap_seconds" type="number" name="min_gap_seconds" value="{{ $min_gap_seconds }}" min="0" max="3600">
          </div>
          <div class="cw-field">
            <label for="cw_jitter_seconds">Random jitter (s)</label>
            <input id="cw_jitter_seconds" type="number" name="jitter_seconds" value="{{ $jitter_seconds ?? 4 }}" min="0" max="600">
          </div>
          <div class="cw-field">
            <label for="cw_quiet_hours_start">Quiet hours (start / end)</label>
            <div style="display:grid; grid-template-columns:1fr 1fr; gap:8px;">
              <input id="cw_quiet_hours_start" type="time" name="quiet_hours_start" value="{{ $quiet_hours_start ?? '22:00' }}">
              <input id="cw_quiet_hours_end" type="time" name="quiet_hours_end" value="{{ $quiet_hours_end ?? '08:00' }}">
            </div>
          </div>
        </div>

        <div class="cw-toggle-grid" style="margin-bottom:16px;">
          <label class="cw-toggle">
            <span class="cw-t-md">Warm-up mode <span class="cw-t-sm cw-muted">(ramp new numbers)</span></span>
            <input type="checkbox" name="warmup_mode" value="1" @checked($warmup_mode ?? true)>
          </label>
          <label class="cw-toggle">
            <span class="cw-t-md">Auto-cooldown <span class="cw-t-sm cw-muted">(pause on 3 failures)</span></span>
            <input type="checkbox" name="auto_cooldown" value="1" @checked($auto_cooldown ?? true)>
          </label>
          <label class="cw-toggle">
            <span class="cw-t-md">Quiet hours <span class="cw-t-sm cw-muted">(skip promos at night)</span></span>
            <input type="checkbox" name="quiet_hours_enabled" value="1" @checked($quiet_hours_enabled ?? false)>
          </label>
        </div>

        @if (!empty($gateway_senders))
          <div class="cw-t-sm cw-muted" style="margin-bottom:8px;">Select gateway numbers allowed in rotation:</div>
          <div class="cw-grid-2">
            @foreach ($gateway_senders as $gs)
              @php $sid = (string)($gs['id'] ?? ''); @endphp
              <label class="cw-sender-chip">
                <span>
                  <strong class="cw-t-md">{{ $gs['label'] ?? $sid }}</strong>
                  <span class="cw-t-sm cw-muted"> {{ $gs['number_masked'] ?? 'Unpaired' }} ({{ $gs['state'] ?? 'unknown' }})</span>
                </span>
                <input type="checkbox" name="rotation_sender_ids[]" value="{{ $sid }}" @checked(empty($rotation_sender_ids) || in_array($sid, $rotation_sender_ids, true))>
              </label>
            @endforeach
          </div>
        @else
          <p class="cw-t-sm cw-muted">Connect the gateway to list and select multiple WhatsApp sender lines here.</p>
        @endif
      </section>

      <!-- 3. OTP Toggles & Limits -->
      <section class="cw-card">
        <div class="cw-card-head">
          <div>
            <h2 class="cw-t-lg">OTP toggles &amp; limits</h2>
            <p class="cw-t-sm cw-muted">Gateway generates hashed OTP codes; edit the OTP message text below.</p>
          </div>
        </div>
        <div style="margin-bottom:16px;">
          <label class="cw-toggle">
            <span class="cw-t-md"><strong>Enable WhatsApp OTP via CenterWa gateway</strong></span>
            <input type="checkbox" name="otp_enabled" value="1" @checked($otp_enabled)>
          </label>
        </div>
        <div class="cw-grid-3">
          <div class="cw-field">
            <label for="cw_otp_total">OTP per hour (total)</label>
            <input id="cw_otp_total" type="number" name="otp_per_hour_total" value="{{ $otp_per_hour_total }}" min="1" max="10000">
          </div>
          <div class="cw-field">
            <label for="cw_otp_phone">OTP per hour per phone</label>
            <input id="cw_otp_phone" type="number" name="otp_per_hour_per_phone" value="{{ $otp_per_hour_per_phone }}" min="1" max="10000">
          </div>
          <div class="cw-field">
            <label for="cw_otp_ip">OTP per hour per IP</label>
            <input id="cw_otp_ip" type="number" name="otp_per_hour_per_ip" value="{{ $otp_per_hour_per_ip }}" min="1" max="10000">
          </div>
        </div>
      </section>

      <!-- 4. Order & Vendor Notification Toggles -->
      <section class="cw-card">
        <div class="cw-card-head">
          <div>
            <h2 class="cw-t-lg">Order &amp; vendor notifications</h2>
            <p class="cw-t-sm cw-muted">All off by default. Enable each event individually.</p>
          </div>
        </div>
        <div class="cw-toggle-grid">
          @foreach ($events as $event => $on)
            <label class="cw-toggle">
              <span class="cw-t-md">{{ $template_labels[$event] ?? $event }}</span>
              <input type="checkbox" name="event_{{ $event }}" value="1" @checked($on)>
            </label>
          @endforeach
        </div>
      </section>

      <!-- 5. Editable WhatsApp Templates (OTP + Orders + Vendor + Delivery) -->
      <section class="cw-card">
        <div class="cw-card-head">
          <div>
            <h2 class="cw-t-lg">Editable message templates (EN / ES)</h2>
            <p class="cw-t-sm cw-muted">OTP vars: {code} {minutes}. Order vars: {name} {order_id} {store} {total} {status} {phone}.</p>
          </div>
          <button type="button" class="cw-btn" id="cw-reset-all-tpl">Reset all defaults</button>
        </div>

        <div style="display:flex; flex-direction:column; gap:8px;">
          @foreach (($templates ?? []) as $key => $pair)
            <details class="cw-tpl-item" @if ($key === 'otp' || $key === 'order_placed_customer') open @endif>
              <summary>
                <span class="cw-t-md">{{ $template_labels[$key] ?? $key }}</span>
                <span class="cw-badge">{{ $key }}</span>
              </summary>
              <div class="cw-tpl-body cw-grid-2">
                <div class="cw-field">
                  <label for="cw_tpl_{{ $key }}_en">English (en)</label>
                  <textarea id="cw_tpl_{{ $key }}_en" name="templates[{{ $key }}][en]" data-default="{{ $default_templates[$key]['en'] ?? '' }}">{{ $pair['en'] ?? '' }}</textarea>
                </div>
                <div class="cw-field">
                  <label for="cw_tpl_{{ $key }}_es">Español (es)</label>
                  <textarea id="cw_tpl_{{ $key }}_es" name="templates[{{ $key }}][es]" data-default="{{ $default_templates[$key]['es'] ?? '' }}">{{ $pair['es'] ?? '' }}</textarea>
                </div>
              </div>
              <div style="margin-top:8px;">
                <button type="button" class="cw-btn cw-reset-one-tpl" data-tpl-key="{{ $key }}">Reset this template</button>
              </div>
            </details>
          @endforeach
        </div>
      </section>

    </div>

    <!-- One primary Save button pinned with the form -->
    <div class="cw-save-bar">
      <span class="cw-t-sm cw-muted">All CenterWa fields, toggles, rotation rules, and templates save together.</span>
      <button type="submit" class="cw-btn cw-btn-primary">Save settings</button>
    </div>
  </form>

  <!-- 6. Test send (outside settings form, solid card, placed last) -->
  <section class="cw-card" style="margin-top:24px;">
    <div class="cw-card-head">
      <div>
        <h2 class="cw-t-lg">Test send</h2>
        <p class="cw-t-sm cw-muted">Dry-run unless live env gate is ON and you check confirm live.</p>
      </div>
    </div>
    <form id="centerwa-test-form">
      @csrf
      <div class="cw-grid-2" style="margin-bottom:16px;">
        <div class="cw-field">
          <label for="cw-to">To (E.164)</label>
          <input type="text" name="to" id="cw-to" placeholder="+50767000000">
        </div>
        <div class="cw-field">
          <label for="cw-text">Message text</label>
          <input type="text" name="text" id="cw-text" placeholder="CenterWa test (dry-run)">
        </div>
      </div>
      <div style="display:flex; align-items:center; justify-content:space-between; gap:16px; flex-wrap:wrap;">
        <label class="cw-toggle" style="min-width:260px;">
          <span class="cw-t-md">Send for real (confirm live)</span>
          <input type="checkbox" id="cw-confirm-live">
        </label>
        <button type="submit" class="cw-btn cw-btn-primary">Send test</button>
      </div>
    </form>
    <pre id="cw-test-out" class="cw-pre" style="display:none;"></pre>
  </section>
</div>

<script>
(function () {
  var f = document.getElementById('centerwa-test-form');
  if (f) {
    f.addEventListener('submit', async function (e) {
      e.preventDefault();
      var out = document.getElementById('cw-test-out');
      var tokEl = f.querySelector('input[name="_token"]') || document.querySelector('input[name="_token"]');
      var tok = tokEl ? tokEl.value : '';
      var body = {
        to: document.getElementById('cw-to').value,
        text: document.getElementById('cw-text').value,
        confirm_live: document.getElementById('cw-confirm-live').checked ? 1 : 0
      };
      out.style.display = 'block';
      out.textContent = 'Sending...';
      try {
        var r = await fetch(@json(route('centerwa.admin.test-send')), {
          method: 'POST',
          headers: { 'Content-Type': 'application/json', 'X-CSRF-TOKEN': tok, 'Accept': 'application/json' },
          credentials: 'same-origin',
          body: JSON.stringify(body)
        });
        out.textContent = JSON.stringify(await r.json(), null, 2);
      } catch (err) {
        out.textContent = 'Error: ' + err.message;
      }
    });
  }

  document.querySelectorAll('.cw-reset-one-tpl').forEach(function (btn) {
    btn.addEventListener('click', function () {
      var key = btn.getAttribute('data-tpl-key');
      ['en', 'es'].forEach(function (loc) {
        var ta = document.getElementById('cw_tpl_' + key + '_' + loc);
        if (ta) ta.value = ta.getAttribute('data-default') || '';
      });
    });
  });

  var resetAll = document.getElementById('cw-reset-all-tpl');
  if (resetAll) {
    resetAll.addEventListener('click', function () {
      document.querySelectorAll('textarea[data-default]').forEach(function (ta) {
        ta.value = ta.getAttribute('data-default') || '';
      });
    });
  }
})();
</script>
@endsection
