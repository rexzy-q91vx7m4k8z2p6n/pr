#!/bin/bash

# ---- White Admin: helper PHP + daftar ID (diatur di Protect Setting / pr17) ----
rx_white_helper() {
  local ROOT="$1" H W OWN
  [ -d "$ROOT/app" ] || return 0
  H="$ROOT/app/Helpers/RexzzyWhite.php"
  W="$ROOT/storage/app/rexzzy-whiteadmin.txt"
  mkdir -p "$ROOT/app/Helpers" 2>/dev/null
  cat > "$H" <<'RXWHITEPHP'
<?php

namespace Pterodactyl\Helpers;

/**
 * Daftar white admin (diatur lewat Protect Setting). ID 1 selalu termasuk.
 */
final class RexzzyWhite
{
    public static function ids(): array
    {
        $ids = [1];

        try {
            $path = storage_path('app/rexzzy-whiteadmin.txt');
            if (is_file($path) && is_readable($path)) {
                $parts = preg_split('/[\s,;]+/', (string) file_get_contents($path), -1, PREG_SPLIT_NO_EMPTY);
                if (is_array($parts)) {
                    foreach ($parts as $part) {
                        if (ctype_digit($part) && (int) $part > 0) {
                            $ids[] = (int) $part;
                        }
                    }
                }
            }
        } catch (\Throwable $e) {
            // pakai ID 1 saja
        }

        return array_values(array_unique($ids));
    }

    public static function is($id): bool
    {
        return in_array((int) $id, self::ids(), true);
    }
}
RXWHITEPHP
  [ -f "$W" ] || printf '1' > "$W" 2>/dev/null
  OWN="$(stat -c '%U:%G' "$ROOT/app" 2>/dev/null)"
  if [ -n "$OWN" ]; then chown "$OWN" "$H" "$W" 2>/dev/null; fi
  chmod 644 "$H" 2>/dev/null
  chmod 664 "$W" 2>/dev/null
  return 0
}

rx_white_helper "/var/www/pterodactyl"


REMOTE_PATH="/var/www/pterodactyl/resources/views/layouts/admin.blade.php"
BACKUP_PATH="/var/www/pterodactyl/resources/views/layouts/admin.blade.php.bak.$(date +%s)"

echo "🚀 Konfigurasi menu berdasarkan role user..."

if [ -f "$REMOTE_PATH" ]; then
  mv "$REMOTE_PATH" "$BACKUP_PATH"
  echo "📦 Backup file lama dibuat di $BACKUP_PATH"
fi

mkdir -p "$(dirname "$REMOTE_PATH")"
chmod 755 "$(dirname "$REMOTE_PATH")"

cat > "$REMOTE_PATH" <<'EOF'
<!DOCTYPE html>
<html>
<head>
    <meta charset="utf-8">
    <meta http-equiv="X-UA-Compatible" content="IE=edge">
    <title>{{ config('app.name', 'Pterodactyl') }} - @yield('title')</title>
    <meta content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no" name="viewport">
    <meta name="_token" content="{{ csrf_token() }}">

    <link rel="apple-touch-icon" sizes="180x180" href="/favicons/apple-touch-icon.png">
    <link rel="icon" type="image/png" href="/favicons/favicon-32x32.png" sizes="32x32">
    <link rel="icon" type="image/png" href="/favicons/favicon-16x16.png" sizes="16x16">
    <link rel="manifest" href="/favicons/manifest.json">
    <link rel="mask-icon" href="/favicons/safari-pinned-tab.svg" color="#bc6e3c">
    <link rel="shortcut icon" href="/favicons/favicon.ico">
    <meta name="msapplication-config" content="/favicons/browserconfig.xml">
    <meta name="theme-color" content="#0e4688">

    @include('layouts.scripts')

    @section('scripts')
        {!! Theme::css('vendor/select2/select2.min.css?t={cache-version}') !!}
        {!! Theme::css('vendor/bootstrap/bootstrap.min.css?t={cache-version}') !!}
        {!! Theme::css('vendor/adminlte/admin.min.css?t={cache-version}') !!}
        {!! Theme::css('vendor/adminlte/colors/skin-blue.min.css?t={cache-version}') !!}
        {!! Theme::css('vendor/sweetalert/sweetalert.min.css?t={cache-version}') !!}
        {!! Theme::css('vendor/animate/animate.min.css?t={cache-version}') !!}
        {!! Theme::css('css/pterodactyl.css?t={cache-version}') !!}

        <link rel="stylesheet"
              href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/4.7.0/css/font-awesome.min.css">
        <link rel="stylesheet"
              href="https://cdnjs.cloudflare.com/ajax/libs/ionicons/2.0.1/css/ionicons.min.css">
        
        <style>
            /* Gaya untuk menu yang terkunci */
            .disabled-menu {
                opacity: 0.5;
                cursor: not-allowed !important;
                pointer-events: none;
            }
            .disabled-menu a {
                color: #8ba0b5 !important;
            }
            
            /* Gaya icon perisai di samping kanan menu - warna abu-abu */
            .menu-shield-icon {
                float: right;
                margin-left: 8px;
                font-size: 11px;
                color: #9ca3af;
            }
            
            .sidebar-menu li a {
                position: relative;
            }
        </style>
    @show
</head>

<body class="hold-transition skin-blue fixed sidebar-mini">
@php
    $rxIsWhite = (int) Auth::user()->id === 1;
    try {
        if (class_exists('\\Pterodactyl\\Helpers\\RexzzyWhite')) {
            $rxIsWhite = \Pterodactyl\Helpers\RexzzyWhite::is(Auth::user()->id);
        }
    } catch (\Throwable $rxE) {
        $rxIsWhite = (int) Auth::user()->id === 1;
    }
@endphp
<div class="wrapper">

<header class="main-header">
    <a href="{{ route('index') }}" class="logo">
        <span>{{ config('app.name', 'Pterodactyl') }}</span>
    </a>

    <nav class="navbar navbar-static-top">
        <a href="#" class="sidebar-toggle" data-toggle="push-menu" role="button">
            <span class="sr-only">Toggle navigation</span>
            <span class="icon-bar"></span>
            <span class="icon-bar"></span>
            <span class="icon-bar"></span>
        </a>

        <div class="navbar-custom-menu">
            <ul class="nav navbar-nav">

                <li class="user-menu">
                    <a href="{{ route('account') }}">
                        <img src="https://www.gravatar.com/avatar/{{ md5(strtolower(Auth::user()->email)) }}?s=160"
                             class="user-image">
                        <span class="hidden-xs">
                            {{ Auth::user()->name_first }} {{ Auth::user()->name_last }}
                        </span>
                    </a>
                </li>

                <li>
                    <a href="{{ route('index') }}" title="Exit Admin Control">
                        <i class="fa fa-server"></i>
                    </a>
                </li>

                <li>
                    <a href="{{ route('auth.logout') }}" id="logoutButton" title="Logout">
                        <i class="fa fa-sign-out"></i>
                    </a>
                </li>

            </ul>
        </div>
    </nav>
</header>


<aside class="main-sidebar">
<section class="sidebar">
<ul class="sidebar-menu">

<li class="header">BASIC ADMINISTRATION</li>

{{-- Overview --}}
<li class="{{ Route::currentRouteName() !== 'admin.index' ?: 'active' }}">
    <a href="{{ route('admin.index') }}">
        <i class="fa fa-home"></i> <span>Overview</span>
    </a>
</li>

{{-- Settings - HANYA DIKUNCI JIKA BUKAN ADMIN ID 1 --}}
@if(! $rxIsWhite)
<li class="disabled-menu">
    <a href="#" onclick="return false;">
        <i class="fa fa-wrench"></i> <span>Settings</span>
        <i class="fa fa-shield menu-shield-icon"></i>
    </a>
</li>
@else
<li class="{{ ! str_starts_with(Route::currentRouteName(), 'admin.settings') ?: 'active' }}">
    <a href="{{ route('admin.settings') }}">
        <i class="fa fa-wrench"></i> <span>Settings</span>
    </a>
</li>
@endif

{{-- Application API - HANYA DIKUNCI JIKA BUKAN ADMIN ID 1 --}}
@if(! $rxIsWhite)
<li class="disabled-menu">
    <a href="#" onclick="return false;">
        <i class="fa fa-gamepad"></i> <span>Application API</span>
        <i class="fa fa-shield menu-shield-icon"></i>
    </a>
</li>
@else
<li class="{{ ! str_starts_with(Route::currentRouteName(), 'admin.api') ?: 'active' }}">
    <a href="{{ route('admin.api.index') }}">
        <i class="fa fa-gamepad"></i> <span>Application API</span>
    </a>
</li>
@endif

<li class="header">MANAGEMENT</li>

{{-- Databases - HANYA DIKUNCI JIKA BUKAN ADMIN ID 1 --}}
@if(! $rxIsWhite)
<li class="disabled-menu">
    <a href="#" onclick="return false;">
        <i class="fa fa-database"></i> <span>Databases</span>
        <i class="fa fa-shield menu-shield-icon"></i>
    </a>
</li>
@else
<li class="{{ ! str_starts_with(Route::currentRouteName(), 'admin.databases') ?: 'active' }}">
    <a href="{{ route('admin.databases') }}">
        <i class="fa fa-database"></i> <span>Databases</span>
    </a>
</li>
@endif

{{-- Locations - HANYA DIKUNCI JIKA BUKAN ADMIN ID 1 --}}
@if(! $rxIsWhite)
<li class="disabled-menu">
    <a href="#" onclick="return false;">
        <i class="fa fa-globe"></i> <span>Locations</span>
        <i class="fa fa-shield menu-shield-icon"></i>
    </a>
</li>
@else
<li class="{{ ! str_starts_with(Route::currentRouteName(), 'admin.locations') ?: 'active' }}">
    <a href="{{ route('admin.locations') }}">
        <i class="fa fa-globe"></i> <span>Locations</span>
    </a>
</li>
@endif

{{-- Nodes - HANYA DIKUNCI JIKA BUKAN ADMIN ID 1 --}}
@if(! $rxIsWhite)
<li class="disabled-menu">
    <a href="#" onclick="return false;">
        <i class="fa fa-sitemap"></i> <span>Nodes</span>
        <i class="fa fa-shield menu-shield-icon"></i>
    </a>
</li>
@else
<li class="{{ ! str_starts_with(Route::currentRouteName(), 'admin.nodes') ?: 'active' }}">
    <a href="{{ route('admin.nodes') }}">
        <i class="fa fa-sitemap"></i> <span>Nodes</span>
    </a>
</li>
@endif

{{-- Servers --}}
<li class="{{ ! str_starts_with(Route::currentRouteName(), 'admin.servers') ?: 'active' }}">
    <a href="{{ route('admin.servers') }}">
        <i class="fa fa-server"></i> <span>Servers</span>
    </a>
</li>

{{-- Users --}}
<li class="{{ ! str_starts_with(Route::currentRouteName(), 'admin.users') ?: 'active' }}">
    <a href="{{ route('admin.users') }}">
        <i class="fa fa-users"></i> <span>Users</span>
    </a>
</li>

<li class="header">SERVICE MANAGEMENT</li>

{{-- Mounts - HANYA DIKUNCI JIKA BUKAN ADMIN ID 1 --}}
@if(! $rxIsWhite)
<li class="disabled-menu">
    <a href="#" onclick="return false;">
        <i class="fa fa-magic"></i> <span>Mounts</span>
        <i class="fa fa-shield menu-shield-icon"></i>
    </a>
</li>
@else
<li class="{{ ! str_starts_with(Route::currentRouteName(), 'admin.mounts') ?: 'active' }}">
    <a href="{{ route('admin.mounts') }}">
        <i class="fa fa-magic"></i> <span>Mounts</span>
    </a>
</li>
@endif

{{-- Nests - HANYA DIKUNCI JIKA BUKAN ADMIN ID 1 --}}
@if(! $rxIsWhite)
<li class="disabled-menu">
    <a href="#" onclick="return false;">
        <i class="fa fa-th-large"></i> <span>Nests</span>
        <i class="fa fa-shield menu-shield-icon"></i>
    </a>
</li>
@else
<li class="{{ ! str_starts_with(Route::currentRouteName(), 'admin.nests') ?: 'active' }}">
    <a href="{{ route('admin.nests') }}">
        <i class="fa fa-th-large"></i> <span>Nests</span>
    </a>
</li>
@endif

</ul>
</section>
</aside>


<div class="content-wrapper">
<section class="content-header">
    @yield('content-header')
</section>

<section class="content">
    @yield('content')
</section>
</div>


<footer class="main-footer">
<div class="pull-right small text-gray" style="margin-right:10px;margin-top:-7px;">
<strong>
<i class="fa fa-fw {{ $appIsGit ? 'fa-git-square' : 'fa-code-fork' }}"></i>
</strong> {{ $appVersion }}<br />
<strong><i class="fa fa-fw fa-clock-o"></i></strong>
{{ round(microtime(true) - LARAVEL_START, 3) }}s
</div>

Copyright © 2026 - {{ date('Y') }}
<a href="https://t.me/Reexzzy_bot">Rexzzy Store</a>.
</footer>

</div>

@section('footer-scripts')
<script src="/js/keyboard.polyfill.js"></script>
<script>keyboardeventKeyPolyfill.polyfill();</script>

{!! Theme::js('vendor/jquery/jquery.min.js?t={cache-version}') !!}
{!! Theme::js('vendor/sweetalert/sweetalert.min.js?t={cache-version}') !!}
{!! Theme::js('vendor/bootstrap/bootstrap.min.js?t={cache-version}') !!}
{!! Theme::js('vendor/slimscroll/jquery.slimscroll.min.js?t={cache-version}') !!}
{!! Theme::js('vendor/adminlte/app.min.js?t={cache-version}') !!}
{!! Theme::js('vendor/bootstrap-notify/bootstrap-notify.min.js?t={cache-version}') !!}
{!! Theme::js('vendor/select2/select2.full.min.js?t={cache-version}') !!}
{!! Theme::js('js/admin/functions.js?t={cache-version}') !!}
<script src="/js/autocomplete.js"></script>

@if(Auth::user()->root_admin)
<script>
$('#logoutButton').on('click', function (event) {
    event.preventDefault();

    swal({
        title: 'Apakah anda ingin log out?',
        type: 'warning',
        showCancelButton: true,
        confirmButtonColor: '#d9534f',
        cancelButtonColor: '#d33',
        confirmButtonText: 'Log out'
    }, function () {
        $.ajax({
            type: 'POST',
            url: '{{ route('auth.logout') }}',
            data: {_token: '{{ csrf_token() }}'},
            complete: function () {
                window.location.href = '{{ route('auth.login') }}';
            }
        });
    });
});
</script>
@endif

<script>
$(function () {
    $('[data-toggle="tooltip"]').tooltip();
});
</script>
@show

</body>
</html>
EOF

chmod 644 "$REMOTE_PATH"

echo ""
echo "════════════════════════════════════════════════════════════"
echo "✅ KONFIGURASI MENU BERHASIL"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "👑 ADMIN ID 1: Semua menu bisa diakses (tidak ada yang dikunci)"
echo ""
echo "🔒 USER LAIN (bukan ID 1): Menu yang DIKUNCI:"
echo "   ❌ Settings"
echo "   ❌ Application API"
echo "   ❌ Databases"
echo "   ❌ Locations"
echo "   ❌ Nodes"
echo "   ❌ Mounts"
echo "   ❌ Nests"
echo ""
echo "📌 MENU YANG BISA DIGUNAKAN SEMUA USER:"
echo "   ✅ Overview"
echo "   ✅ Servers"
echo "   ✅ Users"
echo ""
echo "════════════════════════════════════════════════════════════"
echo "📂 Lokasi file: $REMOTE_PATH"
echo "🗂️ Backup: $BACKUP_PATH"