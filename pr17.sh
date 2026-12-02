#!/usr/bin/env bash
set -Eeuo pipefail

# ============================================================
# BAGIAN 0 - VARIABEL & PENGECEKAN AWAL
# ============================================================
PTERO="/var/www/pterodactyl"
TS="$(date +%Y%m%d_%H%M%S)"

REMOTE_PATH="$PTERO/resources/views/layouts/admin.blade.php"
BACKUP_PATH="$PTERO/resources/views/layouts/admin.blade.php.bak.$(date +%s)"

VIEW="$PTERO/resources/views/admin/index.blade.php"
MARKER="REXZZY_PROTECT_OVERVIEW_BUTTON"
OVERVIEW_BACKUP="${VIEW}.bak.${TS}"

# Theme
WRAPPER="$PTERO/resources/views/templates/wrapper.blade.php"
ROUTES="$PTERO/routes/admin.php"
PARTIAL_DIR="$PTERO/resources/views/rexzzy"
PARTIAL="$PARTIAL_DIR/theme.blade.php"
THEME_VIEW="$PTERO/resources/views/admin/rexzzy-theme.blade.php"
CONTROLLER="$PTERO/app/Http/Controllers/Admin/RexzzyThemeController.php"
THEME_FILE="$PTERO/storage/app/rexzzy-theme.txt"
ROUTE_MARKER="REXZZY_THEME_ROUTES"
WHITE_ROUTE_MARKER="REXZZY_WHITEADMIN_ROUTES"
WHITE_FILE="$PTERO/storage/app/rexzzy-whiteadmin.txt"
TOOLS_CONTROLLER="$PTERO/app/Http/Controllers/Admin/RexzzyToolsController.php"
TOOLS_VIEW="$PTERO/resources/views/admin/rexzzy-tools.blade.php"
TOOLS_FILE="$PTERO/storage/app/rexzzy-tools.json"
TOOLS_ROUTE_MARKER="REXZZY_TOOLS_ROUTES"
TOOLS_CLEAR_MARKER="REXZZY_TOOLS_CLEAR_ROUTE"

# Anti DDoS / Guard
GUARD_CONTROLLER="$PTERO/app/Http/Controllers/Admin/RexzzyGuardController.php"
GUARD_VIEW="$PTERO/resources/views/admin/rexzzy-guard.blade.php"
GUARD_ROUTE_MARKER="REXZZY_GUARD_ROUTES"
GUARD_DIR="/var/lib/rexzzy-guard"
GUARD_BIN="/usr/local/bin/rexzzy-guard"
GUARD_UNIT="/etc/systemd/system/rexzzy-guard.service"
CAPTCHA_DIR="/usr/local/share/rexzzy-guard"

if [[ "$EUID" -ne 0 ]]; then
    echo "Jalankan sebagai root."
    exit 1
fi

if [[ ! -f "$VIEW" ]]; then
    echo "ERROR: File Overview tidak ditemukan: $VIEW"
    exit 1
fi

if [[ ! -f "$WRAPPER" ]]; then
    echo "ERROR: File wrapper panel tidak ditemukan: $WRAPPER"
    exit 1
fi

if [[ ! -f "$ROUTES" ]]; then
    echo "ERROR: File routes admin tidak ditemukan: $ROUTES"
    exit 1
fi

if [[ ! -d "$PTERO/storage/app" ]]; then
    echo "ERROR: Folder storage/app tidak ditemukan."
    exit 1
fi

command -v python3 >/dev/null 2>&1 || {
    echo "ERROR: Python3 belum terinstall."
    exit 1
}

command -v php >/dev/null 2>&1 || {
    echo "ERROR: PHP belum terinstall."
    exit 1
}

OWNER="$(stat -c '%U:%G' "$PTERO/resources/views" 2>/dev/null || echo 'www-data:www-data')"

# ============================================================
# BAGIAN 1 - FILE THEME (dibuat lebih dulu agar layout tidak error)
# ============================================================
echo "🎨 Memasang Protect Setting (tema KHUSUS, DARK, NOOBE, NORMAL + White Admin + Tools + Anti DDoS)..."

mkdir -p "$PARTIAL_DIR"

# ---------- 1a. Partial CSS (dipakai login, panel, admin) ----------
cat > "$PARTIAL" <<'RXPARTIAL'
{{-- REXZZY_THEME_PARTIAL --}}
@php
    $rxCtx = isset($rexzzyContext) ? $rexzzyContext : 'panel';
    $rxTheme = 'normal';
    try {
        $rxFile = storage_path('app/rexzzy-theme.txt');
        if (is_file($rxFile) && is_readable($rxFile)) {
            $rxRaw = strtolower(trim((string) file_get_contents($rxFile)));
            if (in_array($rxRaw, ['khusus', 'dark', 'noobe', 'normal'], true)) {
                $rxTheme = $rxRaw;
            }
        }
    } catch (\Throwable $rxE) {
        $rxTheme = 'normal';
    }
@endphp
@if($rxTheme !== 'normal')
<style id="rexzzy-theme-css">
@if($rxCtx === 'panel')
{{-- ===== PANEL USER + HALAMAN LOGIN (React) ===== --}}
::selection{background:rgba(125,160,255,.35);color:#ffffff;}
::-webkit-scrollbar{width:10px;height:10px;}
::-webkit-scrollbar-track{background:rgba(0,0,0,.20);}
::-webkit-scrollbar-thumb{background:rgba(148,163,184,.40);border-radius:10px;border:2px solid transparent;background-clip:padding-box;}
::-webkit-scrollbar-thumb:hover{background:rgba(148,163,184,.65);background-clip:padding-box;}
html::before,html::after{content:"";position:fixed;top:0;right:0;bottom:0;left:0;pointer-events:none;z-index:2147483000;}

@if($rxTheme === 'khusus')
html{filter:hue-rotate(-8deg) saturate(2.2) contrast(1.06) brightness(.96);}
html img{filter:saturate(.45) hue-rotate(8deg);}
html::before{mix-blend-mode:screen;background:radial-gradient(900px 520px at 100% 0%,rgba(56,189,248,.12),transparent 62%),radial-gradient(800px 600px at 0% 100%,rgba(37,99,235,.14),transparent 60%);}
@elseif($rxTheme === 'noobe')
html{filter:hue-rotate(38deg) saturate(1.6) contrast(1.1) brightness(.8);}
html img{filter:saturate(.7) hue-rotate(-38deg);}
html::before{mix-blend-mode:screen;background:radial-gradient(900px 520px at 0% 0%,rgba(139,92,246,.26),transparent 62%),radial-gradient(800px 600px at 100% 100%,rgba(236,72,153,.14),transparent 60%);}
html::after{background:radial-gradient(ellipse at center,transparent 50%,rgba(6,4,14,.5) 100%);}
@else
html{filter:grayscale(.5) brightness(.7) contrast(1.2) saturate(1.2);}
html::before{mix-blend-mode:screen;background:radial-gradient(900px 520px at 0% 0%,rgba(99,102,241,.20),transparent 62%),radial-gradient(800px 600px at 100% 100%,rgba(14,165,233,.12),transparent 60%);}
html::after{background:radial-gradient(ellipse at center,transparent 55%,rgba(0,0,0,.38) 100%);}
@endif
@else
{{-- ===== PANEL ADMIN (AdminLTE) ===== --}}
@if($rxTheme === 'khusus')
:root{
    --rx-head-grad:linear-gradient(90deg,#0a3a8a 0%,#1565d8 60%,#2b8cff 100%);--rx-logo:#082f73;
    --rx-side-bg:linear-gradient(180deg,#0a2150 0%,#071636 100%);--rx-side-text:#b8c8e6;--rx-side-muted:#7f93b8;
    --rx-active:linear-gradient(90deg,rgba(43,140,255,.32),rgba(43,140,255,0));--rx-icon:#6cb2ff;
    --rx-accent:#1e6fe0;--rx-accent-dark:#1558b8;--rx-grad:linear-gradient(135deg,#2b8cff,#1558b8);
    --rx-ring:rgba(30,111,224,.25);--rx-glow:rgba(30,111,224,.40);
    --rx-bg:#edf2fa;--rx-bg-image:radial-gradient(900px 420px at 100% -10%,rgba(43,140,255,.12),transparent 60%);
    --rx-box:#ffffff;--rx-text:#1f2a3d;--rx-muted:#6b7a90;--rx-border:#dbe5f4;--rx-input:#ffffff;
    --rx-hover:#f1f6fe;--rx-stripe:#f7faff;--rx-link:#1558b8;--rx-shadow:0 4px 18px rgba(20,60,140,.10);
}
@elseif($rxTheme === 'noobe')
:root{
    --rx-head-grad:linear-gradient(90deg,#120d20 0%,#1c1433 55%,#2a1b4d 100%);--rx-logo:#0d0919;
    --rx-side-bg:linear-gradient(180deg,rgba(20,15,34,.94) 0%,rgba(10,8,18,.97) 100%);--rx-side-text:#b9b0d6;--rx-side-muted:#7b7298;
    --rx-active:linear-gradient(90deg,rgba(139,92,246,.34),rgba(139,92,246,0));--rx-icon:#c4b5fd;
    --rx-accent:#8b5cf6;--rx-accent-dark:#7c3aed;--rx-grad:linear-gradient(135deg,#a78bfa,#7c3aed);
    --rx-ring:rgba(139,92,246,.32);--rx-glow:rgba(139,92,246,.40);
    --rx-bg:#0b0813;--rx-bg-image:radial-gradient(900px 500px at 0% -10%,rgba(139,92,246,.22),transparent 60%),radial-gradient(800px 600px at 100% 110%,rgba(236,72,153,.12),transparent 60%);
    --rx-box:rgba(28,22,46,.66);--rx-text:#ece8f8;--rx-muted:#9c94b8;--rx-border:rgba(255,255,255,.09);--rx-input:rgba(255,255,255,.06);
    --rx-hover:rgba(139,92,246,.15);--rx-stripe:rgba(255,255,255,.03);--rx-link:#c4b5fd;--rx-shadow:0 8px 30px rgba(0,0,0,.50);
}
html{color-scheme:dark;}
@else
:root{
    --rx-head-grad:linear-gradient(90deg,#0f131a 0%,#161c26 100%);--rx-logo:#0b0e13;
    --rx-side-bg:linear-gradient(180deg,#0c1017 0%,#080b10 100%);--rx-side-text:#a9b4c2;--rx-side-muted:#66717f;
    --rx-active:linear-gradient(90deg,rgba(59,130,246,.28),rgba(59,130,246,0));--rx-icon:#6aa8ff;
    --rx-accent:#3b82f6;--rx-accent-dark:#2563eb;--rx-grad:linear-gradient(135deg,#4f8ff8,#2563eb);
    --rx-ring:rgba(59,130,246,.30);--rx-glow:rgba(59,130,246,.35);
    --rx-bg:#0f131a;--rx-bg-image:radial-gradient(900px 420px at 0% -10%,rgba(99,102,241,.14),transparent 60%),radial-gradient(800px 500px at 100% 110%,rgba(14,165,233,.08),transparent 60%);
    --rx-box:#171d27;--rx-text:#dbe2ec;--rx-muted:#8b97a7;--rx-border:#263040;--rx-input:#1d2531;
    --rx-hover:#202938;--rx-stripe:#1a212c;--rx-link:#6aa8ff;--rx-shadow:0 6px 22px rgba(0,0,0,.45);
}
html{color-scheme:dark;}
@endif

::selection{background:var(--rx-accent);color:#ffffff;}
::-webkit-scrollbar{width:10px;height:10px;}
::-webkit-scrollbar-track{background:var(--rx-bg);}
::-webkit-scrollbar-thumb{background:var(--rx-border);border-radius:10px;border:2px solid transparent;background-clip:padding-box;}
::-webkit-scrollbar-thumb:hover{background:var(--rx-accent);background-clip:padding-box;}

@keyframes rxfade{from{opacity:0;}to{opacity:1;}}
body.skin-blue .content-wrapper .content{animation:rxfade .35s ease;}

{{-- Header --}}
body.skin-blue .main-header{box-shadow:0 2px 18px var(--rx-glow);}
body.skin-blue .main-header .logo{background:var(--rx-logo)!important;font-weight:700;letter-spacing:.4px;}
body.skin-blue .main-header .navbar{background:var(--rx-head-grad)!important;}
body.skin-blue .main-header .logo:hover,
body.skin-blue .main-header .navbar .sidebar-toggle:hover,
body.skin-blue .main-header .navbar .nav>li>a:hover,
body.skin-blue .main-header .navbar .nav>li>a:focus,
body.skin-blue .main-header .navbar .nav .open>a{background-color:rgba(255,255,255,.14)!important;}
body.skin-blue .main-header .navbar .user-image{box-shadow:0 0 0 2px rgba(255,255,255,.35);}

{{-- Sidebar --}}
body.skin-blue .wrapper{background-color:var(--rx-bg)!important;}
body.skin-blue .main-sidebar,
body.skin-blue .left-side{background:var(--rx-side-bg)!important;box-shadow:2px 0 18px rgba(0,0,0,.25);}
body.skin-blue .sidebar-menu>li.header{color:var(--rx-side-muted)!important;background:rgba(0,0,0,.22)!important;font-size:11px;font-weight:600;letter-spacing:.14em;}
body.skin-blue .sidebar-menu>li>a{color:var(--rx-side-text)!important;border-left:3px solid transparent;transition:background .2s ease,color .2s ease,border-color .2s ease;}
body.skin-blue .sidebar-menu>li:hover>a,
body.skin-blue .sidebar-menu>li.active>a{color:#ffffff!important;background:var(--rx-active)!important;border-left-color:var(--rx-accent)!important;}
body.skin-blue .sidebar-menu>li.active>a>.fa,
body.skin-blue .sidebar-menu>li:hover>a>.fa{color:var(--rx-icon);}
body.skin-blue .sidebar-menu>li.disabled-menu>a{border-left-color:transparent!important;background:transparent!important;}

{{-- Konten --}}
body.skin-blue .content-wrapper,
body.skin-blue .right-side{background-color:var(--rx-bg)!important;background-image:var(--rx-bg-image);background-repeat:no-repeat;background-attachment:fixed;color:var(--rx-text);}
body.skin-blue .main-footer{background:var(--rx-box)!important;color:var(--rx-muted);border-top:1px solid var(--rx-border);}
.content-wrapper a:not(.btn):not(.label){color:var(--rx-link);}
.content-header>h1{color:var(--rx-text);font-weight:600;}
.content-header>h1>small{color:var(--rx-muted);}
.content-header>.breadcrumb{background:transparent;}
.content-header>.breadcrumb>li>a{color:var(--rx-muted);}
.content-header>.breadcrumb>.active{color:var(--rx-text);}

{{-- Box --}}
body.skin-blue .box{background:var(--rx-box);border-radius:10px;border-top-color:var(--rx-border);color:var(--rx-text);box-shadow:var(--rx-shadow);}
body.skin-blue .box.box-primary{border-top-color:var(--rx-accent);}
body.skin-blue .box-header.with-border,
body.skin-blue .box-footer{border-color:var(--rx-border);}
.box-header .box-title,.modal-title{color:var(--rx-text);font-weight:600;}
.content-wrapper .text-muted,.content-wrapper .help-block{color:var(--rx-muted);}
.content-wrapper hr{border-top-color:var(--rx-border);}
.content-wrapper code{background:var(--rx-input);color:var(--rx-link);border-radius:6px;}
.well{background:var(--rx-input);border-color:var(--rx-border);color:var(--rx-text);border-radius:10px;}
.info-box{background:var(--rx-box);color:var(--rx-text);border-radius:10px;box-shadow:var(--rx-shadow);}

{{-- Tabel --}}
.table>thead>tr>th,.table>tbody>tr>th,.table>tfoot>tr>th,
.table>thead>tr>td,.table>tbody>tr>td,.table>tfoot>tr>td{border-top-color:var(--rx-border);}
.table>thead>tr>th{border-bottom-color:var(--rx-border);color:var(--rx-muted);}
.table-hover>tbody>tr:hover{background-color:var(--rx-hover);}
.table-striped>tbody>tr:nth-of-type(odd){background-color:var(--rx-stripe);}

{{-- Form & tombol --}}
.form-control,.input-group-addon{background-color:var(--rx-input);color:var(--rx-text);border-color:var(--rx-border);border-radius:8px;}
.input-group .form-control:not(:first-child):not(:last-child){border-radius:0;}
.form-control::placeholder{color:var(--rx-muted);}
.form-control:focus{border-color:var(--rx-accent);box-shadow:0 0 0 3px var(--rx-ring);}
.form-control[disabled],.form-control[readonly]{background-color:var(--rx-hover);}
.btn{border-radius:8px;transition:filter .18s ease,box-shadow .18s ease,background-color .18s ease;}
.btn-default{background-color:var(--rx-input);color:var(--rx-text);border-color:var(--rx-border);}
.btn-default:hover,.btn-default:focus{background-color:var(--rx-hover);color:var(--rx-text);}
.btn-primary,.btn-primary:hover,.btn-primary:focus,.btn-primary:active{background:var(--rx-grad);border-color:transparent;color:#ffffff;}
.btn-primary{box-shadow:0 2px 10px var(--rx-glow);}
.btn-primary:hover,.btn-primary:focus{filter:brightness(1.1);box-shadow:0 4px 16px var(--rx-glow);}
.label-primary,.bg-blue,.bg-light-blue{background:var(--rx-grad)!important;}
.progress-bar-primary{background:var(--rx-grad);}
.nav-pills>li.active>a,.nav-pills>li.active>a:hover,.nav-pills>li.active>a:focus{background:var(--rx-grad);color:#ffffff;}

{{-- Tab, modal, dropdown, pagination --}}
.nav-tabs-custom{background:var(--rx-box);border-radius:10px;box-shadow:var(--rx-shadow);}
.nav-tabs-custom>.nav-tabs{border-bottom-color:var(--rx-border);}
.nav-tabs-custom>.nav-tabs>li>a{color:var(--rx-muted);}
.nav-tabs-custom>.nav-tabs>li.active{border-top-color:var(--rx-accent);}
.nav-tabs-custom>.nav-tabs>li.active>a{background:var(--rx-box);color:var(--rx-text);border-color:var(--rx-border);}
.nav-tabs-custom>.tab-content{background:var(--rx-box);color:var(--rx-text);}
.modal-content{background:var(--rx-box);color:var(--rx-text);border-radius:12px;box-shadow:var(--rx-shadow);}
.modal-header,.modal-footer{border-color:var(--rx-border);}
.dropdown-menu{background:var(--rx-box);border-color:var(--rx-border);border-radius:10px;}
.dropdown-menu>li>a{color:var(--rx-text);}
.dropdown-menu>li>a:hover{background:var(--rx-hover);}
.pagination>li>a,.pagination>li>span{background:var(--rx-box);border-color:var(--rx-border);color:var(--rx-link);}
.pagination>.active>a,.pagination>.active>span{background:var(--rx-grad);border-color:transparent;color:#ffffff;}

{{-- Select2 & SweetAlert --}}
.select2-container--default .select2-selection--single,
.select2-container--default .select2-selection--multiple{background-color:var(--rx-input);border-color:var(--rx-border);border-radius:8px;}
.select2-container--default .select2-selection--single .select2-selection__rendered{color:var(--rx-text);}
.select2-container--default .select2-selection--multiple .select2-selection__choice{background:var(--rx-hover);border-color:var(--rx-border);color:var(--rx-text);}
.select2-dropdown{background-color:var(--rx-box);border-color:var(--rx-border);color:var(--rx-text);}
.select2-container--default .select2-search--dropdown .select2-search__field{background:var(--rx-input);color:var(--rx-text);border-color:var(--rx-border);}
.select2-container--default .select2-results__option[aria-selected=true]{background:var(--rx-hover);}
.select2-container--default .select2-results__option--highlighted[aria-selected]{background:var(--rx-accent);color:#ffffff;}
.sweet-alert{background:var(--rx-box);color:var(--rx-text);border-radius:12px;}
.sweet-alert h2,.sweet-alert p{color:var(--rx-text);}

@if($rxTheme === 'noobe')
{{-- ===== Ekstra gaya NOOBE: dark glass (blur) ===== --}}
body.skin-blue .box,.nav-tabs-custom,.info-box,.well{-webkit-backdrop-filter:blur(14px) saturate(1.25);backdrop-filter:blur(14px) saturate(1.25);border:1px solid var(--rx-border);}
body.skin-blue .box{border-radius:14px;}
body.skin-blue .box.box-primary{border-top:2px solid var(--rx-accent);}
body.skin-blue .main-sidebar,body.skin-blue .left-side{-webkit-backdrop-filter:blur(16px);backdrop-filter:blur(16px);}
body.skin-blue .sidebar-menu>li.active>a,body.skin-blue .sidebar-menu>li:hover>a{border-radius:0 12px 12px 0;}
body.skin-blue .main-header .navbar{-webkit-backdrop-filter:blur(12px);backdrop-filter:blur(12px);}
.modal-content,.dropdown-menu,.select2-dropdown,.sweet-alert{background:#1a142b!important;border:1px solid var(--rx-border);}
.btn,.form-control,.input-group-addon{border-radius:10px;}
.label-success{background:linear-gradient(135deg,#34d399,#059669)!important;}
.progress{background:rgba(255,255,255,.08);}
@keyframes rxglow{0%,100%{box-shadow:0 0 0 0 rgba(139,92,246,0);}50%{box-shadow:0 0 18px 0 rgba(139,92,246,.22);}}
body.skin-blue .box.box-primary:hover{animation:rxglow 2.4s ease-in-out infinite;}
@media (prefers-reduced-motion:reduce){body.skin-blue .box.box-primary:hover{animation:none;}}
@endif

@endif
</style>
@endif
RXPARTIAL

# ---------- 1b. Controller ----------
cat > "$CONTROLLER" <<'RXCTRL'
<?php

namespace Pterodactyl\Http\Controllers\Admin;

use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Pterodactyl\Http\Controllers\Controller;

class RexzzyThemeController extends Controller
{
    private const THEMES = ['khusus', 'dark', 'noobe', 'normal'];

    private static function themeFile(): string
    {
        return storage_path('app/rexzzy-theme.txt');
    }

    private static function whiteFile(): string
    {
        return storage_path('app/rexzzy-whiteadmin.txt');
    }

    /**
     * Daftar ID white admin (selalu termasuk ID 1).
     */
    public static function whiteAdmins(): array
    {
        $ids = [1];

        try {
            $path = self::whiteFile();
            if (is_file($path) && is_readable($path)) {
                $raw = (string) file_get_contents($path);
                $parts = preg_split('/[\s,;]+/', $raw, -1, PREG_SPLIT_NO_EMPTY);
                foreach ($parts as $part) {
                    if (ctype_digit($part) && (int) $part > 0) {
                        $ids[] = (int) $part;
                    }
                }
            }
        } catch (\Throwable $e) {
            // abaikan, pakai ID 1 saja
        }

        $ids = array_values(array_unique($ids));
        sort($ids);

        return $ids;
    }

    public static function isWhiteAdmin($id): bool
    {
        return in_array((int) $id, self::whiteAdmins(), true);
    }

    private static function saveWhiteAdmins(array $ids): bool
    {
        $ids[] = 1;
        $ids = array_values(array_unique(array_map('intval', $ids)));
        sort($ids);

        return @file_put_contents(self::whiteFile(), implode(',', $ids), LOCK_EX) !== false;
    }

    private function authorizeOwner(Request $request): void
    {
        $user = $request->user();

        if (!$user || (int) $user->id !== 1) {
            abort(403);
        }
    }

    public function index(Request $request)
    {
        $this->authorizeOwner($request);

        $current = 'normal';
        $path = self::themeFile();

        if (is_file($path) && is_readable($path)) {
            $value = strtolower(trim((string) file_get_contents($path)));
            if (in_array($value, self::THEMES, true)) {
                $current = $value;
            }
        }

        $white = self::whiteAdmins();
        $names = [];

        try {
            $rows = \Pterodactyl\Models\User::whereIn('id', $white)->get();
            foreach ($rows as $row) {
                $names[(int) $row->id] = (string) $row->username;
            }
        } catch (\Throwable $e) {
            $names = [];
        }

        $whiteList = [];
        foreach ($white as $id) {
            $whiteList[] = [
                'id' => $id,
                'name' => isset($names[$id]) ? $names[$id] : '-',
            ];
        }

        return view('admin.rexzzy-theme', [
            'current' => $current,
            'whiteList' => $whiteList,
        ]);
    }

    public function update(Request $request): RedirectResponse
    {
        $this->authorizeOwner($request);

        $theme = strtolower((string) $request->input('theme', ''));

        if (!in_array($theme, self::THEMES, true)) {
            return redirect()->route('admin.theme')->with('rexzzy_error', 'Tema tidak valid.');
        }

        $written = @file_put_contents(self::themeFile(), $theme, LOCK_EX);

        if ($written === false) {
            return redirect()->route('admin.theme')
                ->with('rexzzy_error', 'Gagal menyimpan tema. Periksa izin folder storage/app.');
        }

        return redirect()->route('admin.theme')->with('rexzzy_status', $theme);
    }

    public function addWhiteAdmin(Request $request): RedirectResponse
    {
        $this->authorizeOwner($request);

        $raw = trim((string) $request->input('admin_ids', ''));
        $parts = preg_split('/[\s,;]+/', $raw, -1, PREG_SPLIT_NO_EMPTY);

        if (empty($parts)) {
            return redirect()->route('admin.theme')
                ->with('rexzzy_error', 'Masukkan ID admin, contoh: 1 atau 1,2,8');
        }

        $ids = [];
        foreach ($parts as $part) {
            if (!ctype_digit($part) || (int) $part < 1) {
                return redirect()->route('admin.theme')
                    ->with('rexzzy_error', 'Format salah: "' . e($part) . '". Gunakan angka dipisah koma, contoh: 1,2,8');
            }
            $ids[] = (int) $part;
        }
        $ids = array_values(array_unique($ids));

        $missing = [];
        try {
            $existing = \Pterodactyl\Models\User::whereIn('id', $ids)->pluck('id')->all();
            $existing = array_map('intval', $existing);
            $missing = array_values(array_diff($ids, $existing));
            $ids = array_values(array_intersect($ids, $existing));
        } catch (\Throwable $e) {
            $missing = [];
        }

        if (empty($ids)) {
            return redirect()->route('admin.theme')
                ->with('rexzzy_error', 'ID tidak ditemukan di panel: ' . implode(', ', $missing));
        }

        $current = self::whiteAdmins();
        $new = array_values(array_diff($ids, $current));

        if (empty($new)) {
            return redirect()->route('admin.theme')
                ->with('rexzzy_ok', 'ID tersebut sudah menjadi white admin.');
        }

        if (!self::saveWhiteAdmins(array_merge($current, $new))) {
            return redirect()->route('admin.theme')
                ->with('rexzzy_error', 'Gagal menyimpan white admin. Periksa izin folder storage/app.');
        }

        $redirect = redirect()->route('admin.theme')
            ->with('rexzzy_ok', 'White admin ditambahkan: ' . implode(', ', $new));

        if (!empty($missing)) {
            $redirect->with('rexzzy_error', 'ID tidak ditemukan di panel (dilewati): ' . implode(', ', $missing));
        }

        return $redirect;
    }

    public function removeWhiteAdmin(Request $request): RedirectResponse
    {
        $this->authorizeOwner($request);

        $id = (int) $request->input('admin_id', 0);

        if ($id === 1) {
            return redirect()->route('admin.theme')
                ->with('rexzzy_error', 'ID 1 (pemilik) tidak bisa dihapus dari white admin.');
        }

        $current = self::whiteAdmins();

        if (!in_array($id, $current, true)) {
            return redirect()->route('admin.theme')->with('rexzzy_error', 'ID tidak ada di daftar white admin.');
        }

        $left = array_values(array_diff($current, [$id]));

        if (!self::saveWhiteAdmins($left)) {
            return redirect()->route('admin.theme')
                ->with('rexzzy_error', 'Gagal menyimpan white admin. Periksa izin folder storage/app.');
        }

        return redirect()->route('admin.theme')->with('rexzzy_ok', 'White admin dihapus: ' . $id);
    }
}
RXCTRL

if ! php -l "$CONTROLLER" >/dev/null 2>&1; then
    echo "ERROR: Syntax controller tidak valid."
    exit 1
fi

# ---------- 1c. Halaman Theme (admin) ----------
cat > "$THEME_VIEW" <<'RXVIEW'
@extends('layouts.admin')

@section('title')
    Protect Setting
@endsection

@section('content-header')
    <h1>Protect Setting<small>Atur tema dan white admin panel.</small></h1>
    <ol class="breadcrumb">
        <li><a href="{{ route('admin.index') }}">Admin</a></li>
        <li class="active">Protect Setting</li>
    </ol>
@endsection

@section('content')
@php
    $rxThemes = [
        'khusus' => [
            'label' => 'KHUSUS', 'desc' => 'Gelap polos, latar titik-titik, tombol kuning kalem.',
            'head' => '#191d23', 'side' => '#191d23', 'bg' => '#14171c', 'box' => '#1d222a',
            'accent' => '#e9c25a',
        ],
        'dark' => [
            'label' => 'DARK', 'desc' => 'Gelap pekat dengan aksen biru-indigo, nyaman di mata.',
            'head' => 'linear-gradient(90deg,#0f131a,#161c26)', 'side' => '#0c1017', 'bg' => '#0f131a', 'box' => '#171d27',
            'accent' => 'linear-gradient(90deg,#4f8ff8,#2563eb)',
        ],
        'noobe' => [
            'label' => 'NOOBE', 'desc' => 'Dark glass ungu dengan efek blur, gaya Noobee.',
            'head' => 'linear-gradient(90deg,#120d20,#1c1433,#2a1b4d)', 'side' => '#140f22', 'bg' => '#0b0813', 'box' => '#1c162e',
            'accent' => 'linear-gradient(90deg,#a78bfa,#7c3aed)',
        ],
        'normal' => [
            'label' => 'NORMAL', 'desc' => 'Tampilan bawaan Pterodactyl.',
            'head' => '#0e4688', 'side' => '#222d32', 'bg' => '#ecf0f5', 'box' => '#ffffff', 'accent' => '#3c8dbc',
        ],
    ];
@endphp
<style>
    .rx-grid{display:flex;flex-wrap:wrap;gap:18px;}
    .rx-card{flex:1 1 200px;max-width:250px;padding:12px;border:2px solid var(--rx-border,#d2d6de);border-radius:6px;
        background:var(--rx-box,#ffffff);color:var(--rx-text,#333333);text-align:left;cursor:pointer;
        position:relative;transition:transform .15s ease,box-shadow .15s ease,border-color .15s ease;}
    .rx-card:hover{transform:translateY(-3px);box-shadow:0 8px 18px rgba(0,0,0,.18);}
    .rx-card.rx-active{border-color:#00a65a;box-shadow:0 0 0 3px rgba(0,166,90,.25);}
    .rx-preview{display:block;position:relative;height:120px;border-radius:4px;overflow:hidden;margin-bottom:12px;border:1px solid rgba(0,0,0,.12);}
    .rx-p-head{display:block;position:absolute;top:0;left:0;right:0;height:18px;}
    .rx-p-side{display:block;position:absolute;top:18px;left:0;bottom:0;width:34px;}
    .rx-p-box{display:block;position:absolute;top:30px;left:46px;right:12px;height:34px;border-radius:3px;}
    .rx-p-line{display:block;position:absolute;left:46px;right:42px;bottom:16px;height:8px;border-radius:3px;}
    .rx-title{display:block;font-size:15px;font-weight:700;letter-spacing:.5px;}
    .rx-desc{display:block;font-size:12px;opacity:.75;margin-top:2px;}
    .rx-badge{position:absolute;top:18px;right:18px;background:#00a65a;color:#ffffff;font-size:10px;font-weight:700;
        padding:3px 8px;border-radius:10px;letter-spacing:.5px;}
</style>

<div class="row">
    <div class="col-xs-12">
        @if(session('rexzzy_status'))
            <div class="alert alert-success">
                Tema <strong>{{ strtoupper(session('rexzzy_status')) }}</strong> berhasil diterapkan ke halaman login, panel pengguna, dan admin.
            </div>
        @endif
        @if(session('rexzzy_ok'))
            <div class="alert alert-success">{{ session('rexzzy_ok') }}</div>
        @endif
        @if(session('rexzzy_error'))
            <div class="alert alert-danger">{{ session('rexzzy_error') }}</div>
        @endif

        <div class="box box-primary">
            <div class="box-header with-border">
                <h3 class="box-title"><i class="fa fa-paint-brush"></i> Pilih Tema</h3>
            </div>
            <form method="POST" action="{{ route('admin.theme.update') }}">
                {{ csrf_field() }}
                <div class="box-body">
                    <div class="rx-grid">
                        @foreach($rxThemes as $rxKey => $rxT)
                            <button type="submit" name="theme" value="{{ $rxKey }}"
                                    class="rx-card {{ $current === $rxKey ? 'rx-active' : '' }}">
                                @if($current === $rxKey)
                                    <span class="rx-badge">AKTIF</span>
                                @endif
                                <span class="rx-preview" style="background:{{ $rxT['bg'] }};">
                                    <span class="rx-p-head" style="background:{{ $rxT['head'] }};"></span>
                                    <span class="rx-p-side" style="background:{{ $rxT['side'] }};"></span>
                                    <span class="rx-p-box" style="background:{{ $rxT['box'] }};box-shadow:0 1px 2px rgba(0,0,0,.2);"></span>
                                    <span class="rx-p-line" style="background:{{ $rxT['accent'] }};"></span>
                                </span>
                                <span class="rx-title">{{ $rxT['label'] }}</span>
                                <span class="rx-desc">{{ $rxT['desc'] }}</span>
                            </button>
                        @endforeach
                    </div>
                </div>
                <div class="box-footer">
                    <span class="text-muted">Klik salah satu tema untuk langsung menerapkannya ke semua pengguna (login, panel, dan admin).</span>
                </div>
            </form>
        </div>

        <div class="box box-primary">
            <div class="box-header with-border">
                <h3 class="box-title"><i class="fa fa-user-secret"></i> White Admin</h3>
            </div>
            <form method="POST" action="{{ route('admin.theme.white.add') }}">
                {{ csrf_field() }}
                <div class="box-body">
                    <p class="text-muted">
                        ID yang dimasukkan di sini tidak dipengaruhi protect: bisa melihat server, mengakses semua menu admin, dan lainnya.
                        Isi satu ID (contoh <code>1</code>) atau beberapa ID dipisah koma (contoh <code>1,2,8</code>).
                    </p>
                    <div class="input-group">
                        <input type="text" name="admin_ids" class="form-control" placeholder="Contoh: 1 atau 1,2,8" autocomplete="off">
                        <span class="input-group-btn">
                            <button type="submit" class="btn btn-primary"><i class="fa fa-plus"></i> Tambahkan</button>
                        </span>
                    </div>
                </div>
            </form>
            <div class="box-body table-responsive no-padding">
                <table class="table table-hover">
                    <thead>
                        <tr>
                            <th>ID</th>
                            <th>Username</th>
                            <th class="text-right">Aksi</th>
                        </tr>
                    </thead>
                    <tbody>
                        @foreach($whiteList as $rxW)
                            <tr>
                                <td><code>{{ $rxW['id'] }}</code></td>
                                <td>{{ $rxW['name'] }}</td>
                                <td class="text-right">
                                    @if($rxW['id'] === 1)
                                        <span class="label label-success">Pemilik</span>
                                    @else
                                        <form method="POST" action="{{ route('admin.theme.white.remove') }}" style="display:inline;">
                                            {{ csrf_field() }}
                                            <input type="hidden" name="admin_id" value="{{ $rxW['id'] }}">
                                            <button type="submit" class="btn btn-xs btn-danger"><i class="fa fa-trash"></i> Hapus</button>
                                        </form>
                                    @endif
                                </td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </div>
        </div>
    </div>
</div>
@endsection
RXVIEW

# ---------- 1c2. Tools (controller + halaman) ----------
TOOLS_OK=1
cat > "${TOOLS_CONTROLLER}.new" <<'RXTOOLS'
<?php

namespace Pterodactyl\Http\Controllers\Admin;

use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Route;
use Pterodactyl\Http\Controllers\Controller;

class RexzzyToolsController extends Controller
{
    private const CATALOG = [
        'top_ram' => ['title' => 'Top RAM', 'desc' => 'Server yang paling banyak memakai RAM saat ini.', 'icon' => 'fa-bar-chart', 'group' => 'Monitoring Resource', 'default' => true],
        'net_traffic' => ['title' => 'Top Traffic Jaringan', 'desc' => 'Server dengan trafik masuk/keluar terbesar sejak start.', 'icon' => 'fa-exchange', 'group' => 'Monitoring Resource', 'default' => false],
        'over_limit' => ['title' => 'RAM Hampir Penuh (90%+)', 'desc' => 'Server yang RAM-nya mendekati limit.', 'icon' => 'fa-exclamation-triangle', 'group' => 'Monitoring Resource', 'default' => true],
        'server_offline' => ['title' => 'Server Offline / Bermasalah', 'desc' => 'Server offline, suspended, gagal install, atau node mati.', 'icon' => 'fa-power-off', 'group' => 'Monitoring Resource', 'default' => true],
        'vps_health' => ['title' => 'Kesehatan VPS Panel', 'desc' => 'RAM, uptime, versi PHP, dan antrean job panel.', 'icon' => 'fa-heartbeat', 'group' => 'Monitoring Resource', 'default' => true],
        'ddos_monitor' => ['title' => 'Monitor IP & Serangan DDoS', 'desc' => 'IP dengan koneksi/SYN/UDP terbanyak, daftar IP terblokir, dan tombol blokir cepat.', 'icon' => 'fa-bolt', 'group' => 'Keamanan & Anti DDoS', 'default' => true],
        'ssh_sessions' => ['title' => 'Sesi SSH & Kill SSH', 'desc' => 'Sesi SSH aktif (bisa diputus paksa) dan IP dengan login SSH gagal.', 'icon' => 'fa-terminal', 'group' => 'Keamanan & Anti DDoS', 'default' => true],
        'failed_logins' => ['title' => 'Login Gagal 24 Jam', 'desc' => 'IP dengan percobaan login panel gagal terbanyak (deteksi brute force).', 'icon' => 'fa-user-secret', 'group' => 'Keamanan & Anti DDoS', 'default' => true],
        'recent_activity' => ['title' => 'Aktivitas Terbaru', 'desc' => '20 aktivitas terakhir di panel (login, server, dll).', 'icon' => 'fa-history', 'group' => 'Keamanan & Anti DDoS', 'default' => false],
        'admin_list' => ['title' => 'Daftar Admin', 'desc' => 'Semua admin panel, status 2FA, dan status white admin.', 'icon' => 'fa-id-badge', 'group' => 'Keamanan & Anti DDoS', 'default' => false],
        'top_users' => ['title' => 'User dengan Server Terbanyak', 'desc' => 'Peringkat user berdasarkan jumlah server.', 'icon' => 'fa-trophy', 'group' => 'Pengguna & Data', 'default' => false],
        'new_users' => ['title' => 'User Terbaru', 'desc' => '10 user yang paling baru mendaftar.', 'icon' => 'fa-user-plus', 'group' => 'Pengguna & Data', 'default' => false],
        'egg_stats' => ['title' => 'Statistik Egg', 'desc' => 'Jumlah server per Egg (jenis aplikasi/game).', 'icon' => 'fa-pie-chart', 'group' => 'Pengguna & Data', 'default' => false],
        'backup_usage' => ['title' => 'Pemakaian Backup', 'desc' => 'Server dengan total ukuran backup terbesar.', 'icon' => 'fa-archive', 'group' => 'Pengguna & Data', 'default' => false],
        'panel_log' => ['title' => 'Log Error Panel', 'desc' => '40 baris terakhir dari log Laravel panel.', 'icon' => 'fa-file-text-o', 'group' => 'Sistem', 'default' => false],
        'clear_offline' => ['title' => 'Clear Offline', 'desc' => 'Hapus server offline dan user tanpa server (khusus ID 1, dengan konfirmasi).', 'icon' => 'fa-eraser', 'group' => 'Sistem', 'default' => true],
        'maintenance' => ['title' => 'Pemeliharaan Panel', 'desc' => 'Bersihkan cache, restart queue, hapus failed jobs dan log (khusus ID 1).', 'icon' => 'fa-wrench', 'group' => 'Sistem', 'default' => true],
    ];

    private const ACTIONS = [
        'view_clear' => ['Bersihkan cache tampilan', 'Menjalankan view:clear. Aman dijalankan kapan saja.', false],
        'config_clear' => ['Bersihkan cache konfigurasi', 'Menjalankan config:clear.', false],
        'route_clear' => ['Bersihkan cache route', 'Menjalankan route:clear.', false],
        'queue_restart' => ['Restart queue worker', 'Worker memuat ulang kode setelah job yang berjalan selesai.', false],
        'queue_flush' => ['Hapus failed jobs', 'Menghapus semua job gagal. Tidak bisa dibatalkan.', true],
        'logs_clear' => ['Kosongkan log panel', 'Mengosongkan file laravel*.log. Tidak bisa dibatalkan.', true],
    ];

    private const CLEAR_MAX_SERVERS = 50;
    private const CLEAR_MAX_USERS = 100;

    private $rowsCache = null;

    // ------------------------------------------------------------------
    // Pengaturan aktif / nonaktif
    // ------------------------------------------------------------------

    private static function settingsFile(): string
    {
        return storage_path('app/rexzzy-tools.json');
    }

    public static function enabledMap(): array
    {
        $saved = [];

        try {
            $path = self::settingsFile();
            if (is_file($path) && is_readable($path)) {
                $data = json_decode((string) file_get_contents($path), true);
                if (is_array($data)) {
                    $saved = $data;
                }
            }
        } catch (\Throwable $e) {
            $saved = [];
        }

        $out = [];
        foreach (self::CATALOG as $key => $meta) {
            $out[$key] = array_key_exists($key, $saved) ? (bool) $saved[$key] : (bool) $meta['default'];
        }

        return $out;
    }

    private function authorizeWhite(Request $request): void
    {
        $user = $request->user();

        if (!$user || !RexzzyThemeController::isWhiteAdmin($user->id)) {
            abort(403);
        }
    }

    private function authorizeOwner(Request $request): void
    {
        $user = $request->user();

        if (!$user || (int) $user->id !== 1) {
            abort(403);
        }
    }

    // ------------------------------------------------------------------
    // Halaman utama
    // ------------------------------------------------------------------

    public function index(Request $request)
    {
        $this->authorizeWhite($request);

        if ($request->query('refresh')) {
            Cache::forget('rexzzy_tools_wings');
        }

        $enabled = self::enabledMap();
        $isOwner = (int) $request->user()->id === 1;

        $tools = [];
        foreach (self::CATALOG as $key => $meta) {
            if (empty($enabled[$key])) {
                continue;
            }

            $method = 'tool' . str_replace(' ', '', ucwords(str_replace('_', ' ', $key)));

            try {
                if (!method_exists($this, $method)) {
                    throw new \RuntimeException('Tool belum tersedia.');
                }
                $tools[$key] = $this->{$method}($isOwner);
            } catch (\Throwable $e) {
                $tools[$key] = ['type' => 'error', 'message' => substr($e->getMessage(), 0, 200)];
            }
        }

        $groups = [];
        foreach (self::CATALOG as $key => $meta) {
            $groups[$meta['group']][] = $key;
        }

        return view('admin.rexzzy-tools', [
            'tools' => $tools,
            'catalog' => self::CATALOG,
            'actions' => self::ACTIONS,
            'enabled' => $enabled,
            'groups' => $groups,
            'isOwner' => $isOwner,
            'summary' => $this->summary(),
            'generatedAt' => date('d M Y H:i:s'),
        ]);
    }

    private function summary(): array
    {
        $out = ['servers' => 0, 'users' => 0, 'bans' => null, 'guard' => false, 'mode' => '-'];

        try {
            $out['servers'] = (int) DB::table('servers')->count();
            $out['users'] = (int) DB::table('users')->count();
        } catch (\Throwable $e) {
            // abaikan
        }

        try {
            $st = RexzzyGuardController::state();
            if ($st !== null) {
                $mods = isset($st['modules']) && is_array($st['modules']) ? $st['modules'] : [];
                $on = [];
                foreach (['layer7' => 'L7', 'layer4' => 'L4', 'antiproxy' => 'Proxy', 'antikill' => 'SSH'] as $k => $name) {
                    if (!empty($mods[$k]['installed'])) {
                        $on[] = $name;
                    }
                }
                $out['guard'] = true;
                $out['bans'] = isset($st['bans']) && is_array($st['bans']) ? count($st['bans']) : 0;
                $out['mode'] = $on ? implode(' + ', $on) : 'OFF';
            }
        } catch (\Throwable $e) {
            // abaikan
        }

        return $out;
    }

    public function toggle(Request $request): RedirectResponse
    {
        $this->authorizeOwner($request);

        $picked = (array) $request->input('tools', []);
        $map = [];
        foreach (self::CATALOG as $key => $meta) {
            $map[$key] = in_array($key, $picked, true);
        }

        $written = @file_put_contents(self::settingsFile(), json_encode($map, JSON_PRETTY_PRINT), LOCK_EX);

        if ($written === false) {
            return redirect()->route('admin.tools')
                ->with('rexzzy_error', 'Gagal menyimpan pengaturan. Periksa izin folder storage/app.');
        }

        return redirect()->route('admin.tools')->with('rexzzy_ok', 'Pengaturan tools disimpan.');
    }

    public function action(Request $request): RedirectResponse
    {
        $this->authorizeOwner($request);

        $key = (string) $request->input('action', '');

        if (!isset(self::ACTIONS[$key])) {
            return redirect()->route('admin.tools')->with('rexzzy_error', 'Aksi tidak dikenal.');
        }

        try {
            switch ($key) {
                case 'view_clear':
                    Artisan::call('view:clear');
                    break;
                case 'config_clear':
                    Artisan::call('config:clear');
                    break;
                case 'route_clear':
                    Artisan::call('route:clear');
                    break;
                case 'queue_restart':
                    Artisan::call('queue:restart');
                    break;
                case 'queue_flush':
                    Artisan::call('queue:flush');
                    break;
                case 'logs_clear':
                    $files = glob(storage_path('logs/laravel*.log'));
                    if (is_array($files)) {
                        foreach ($files as $file) {
                            @file_put_contents($file, '');
                        }
                    }
                    break;
            }
        } catch (\Throwable $e) {
            return redirect()->route('admin.tools')
                ->with('rexzzy_error', 'Gagal: ' . substr($e->getMessage(), 0, 200));
        }

        return redirect()->route('admin.tools')->with('rexzzy_ok', 'Selesai: ' . self::ACTIONS[$key][0]);
    }

    // ------------------------------------------------------------------
    // Clear Offline (hapus server offline + user tanpa server)
    // ------------------------------------------------------------------

    private function offlineServers(): array
    {
        $out = [];

        foreach ($this->serverRows() as $r) {
            if ($r['known'] && $r['node_ok'] && !$r['suspended'] && $r['status'] === '' && $r['state'] === 'offline') {
                $out[] = $r;
            }
        }

        return $out;
    }

    private function idleUsers(): array
    {
        return DB::table('users')
            ->where('root_admin', 0)
            ->whereNotIn('id', RexzzyThemeController::whiteAdmins())
            ->whereNotExists(function ($q) {
                $q->select(DB::raw(1))->from('servers')->whereColumn('servers.owner_id', 'users.id');
            })
            ->whereNotExists(function ($q) {
                $q->select(DB::raw(1))->from('subusers')->whereColumn('subusers.user_id', 'users.id');
            })
            ->orderBy('id')
            ->get(['id', 'username', 'email'])
            ->all();
    }

    public function clearOffline(Request $request): RedirectResponse
    {
        $this->authorizeOwner($request);

        if (trim((string) $request->input('confirm', '')) !== 'HAPUS') {
            return redirect()->route('admin.tools')
                ->with('rexzzy_error', 'Konfirmasi salah. Ketik HAPUS (huruf besar) untuk melanjutkan.');
        }

        $doServers = (bool) $request->input('do_servers');
        $doUsers = (bool) $request->input('do_users');

        if (!$doServers && !$doUsers) {
            return redirect()->route('admin.tools')
                ->with('rexzzy_error', 'Pilih minimal satu: server offline atau user tanpa server.');
        }

        // data selalu diambil ulang dari Wings dan database, bukan dari form
        Cache::forget('rexzzy_tools_wings');
        $this->rowsCache = null;

        $delS = 0;
        $failS = 0;
        $delU = 0;
        $failU = 0;

        // user tanpa server dihitung SEBELUM server dihapus
        $users = $doUsers ? array_slice($this->idleUsers(), 0, self::CLEAR_MAX_USERS) : [];

        if ($doServers) {
            $list = array_slice($this->offlineServers(), 0, self::CLEAR_MAX_SERVERS);

            foreach ($list as $r) {
                try {
                    $server = \Pterodactyl\Models\Server::query()->find($r['id']);
                    if ($server) {
                        app(\Pterodactyl\Services\Servers\ServerDeletionService::class)->withForce(true)->handle($server);
                        $delS++;
                    }
                } catch (\Throwable $e) {
                    $failS++;
                }
            }
        }

        foreach ($users as $u) {
            try {
                $model = \Pterodactyl\Models\User::query()->find($u->id);
                if ($model) {
                    app(\Pterodactyl\Services\Users\UserDeletionService::class)->handle($model);
                    $delU++;
                }
            } catch (\Throwable $e) {
                $failU++;
            }
        }

        Cache::forget('rexzzy_tools_wings');

        $msg = 'Clear Offline selesai: ' . $delS . ' server dan ' . $delU . ' user dihapus';
        if ($failS + $failU > 0) {
            $msg .= ' (gagal: ' . $failS . ' server, ' . $failU . ' user)';
        }

        return redirect()->route('admin.tools')->with('rexzzy_ok', $msg . '.');
    }

    // ------------------------------------------------------------------
    // Helper format
    // ------------------------------------------------------------------

    private static function bytes($value): string
    {
        $b = (float) $value;
        $units = ['B', 'KB', 'MB', 'GB', 'TB'];
        $i = 0;

        while ($b >= 1024 && $i < 4) {
            $b /= 1024;
            $i++;
        }

        return number_format($b, $i === 0 ? 0 : 1) . ' ' . $units[$i];
    }

    private static function duration($seconds): string
    {
        $s = (int) $seconds;
        $d = intdiv($s, 86400);
        $h = intdiv($s % 86400, 3600);
        $m = intdiv($s % 3600, 60);

        return ($d ? $d . 'hr ' : '') . ($h ? $h . 'j ' : '') . $m . 'm';
    }

    private function cell($text, array $extra = []): array
    {
        return array_merge(['t' => (string) $text], $extra);
    }

    private function pctCell($pct, $text = null): array
    {
        if ($pct === null) {
            return $this->cell('-');
        }

        return $this->cell($text !== null ? $text : number_format($pct, 0) . '%', ['pct' => $pct]);
    }

    private function serverCell(array $r): array
    {
        $url = null;

        try {
            if (Route::has('admin.servers.view')) {
                $url = route('admin.servers.view', ['server' => $r['id']]);
            }
        } catch (\Throwable $e) {
            $url = null;
        }

        return $this->cell($r['name'], ['url' => $url]);
    }

    private function usageCell(float $used, float $limit, callable $fmt, float $max = 0.0): array
    {
        if ($limit > 0) {
            return $this->cell($fmt($used) . ' / ' . $fmt($limit), ['pct' => ($used / $limit) * 100]);
        }

        return $this->cell($fmt($used) . ' / ∞', ['pct' => $max > 0 ? ($used / $max) * 100 : 0]);
    }

    // ------------------------------------------------------------------
    // Data Wings + server
    // ------------------------------------------------------------------

    private function absorb(array &$result, $row): void
    {
        if (!is_array($row)) {
            return;
        }

        $uuid = isset($row['configuration']['uuid']) ? $row['configuration']['uuid'] : (isset($row['uuid']) ? $row['uuid'] : null);

        if (!$uuid) {
            return;
        }

        $u = (isset($row['utilization']) && is_array($row['utilization'])) ? $row['utilization'] : [];
        $net = (isset($u['network']) && is_array($u['network'])) ? $u['network'] : [];

        $result['servers'][$uuid] = [
            'state' => (string) (isset($row['state']) ? $row['state'] : (isset($u['state']) ? $u['state'] : 'unknown')),
            'cpu' => (float) (isset($u['cpu_absolute']) ? $u['cpu_absolute'] : 0),
            'mem' => (int) (isset($u['memory_bytes']) ? $u['memory_bytes'] : 0),
            'disk' => (int) (isset($u['disk_bytes']) ? $u['disk_bytes'] : 0),
            'rx' => (int) (isset($net['rx_bytes']) ? $net['rx_bytes'] : 0),
            'tx' => (int) (isset($net['tx_bytes']) ? $net['tx_bytes'] : 0),
        ];
    }

    private function wingsData(): array
    {
        return Cache::remember('rexzzy_tools_wings', 20, function () {
            $result = ['nodes' => [], 'servers' => []];
            $nodes = \Pterodactyl\Models\Node::query()->get();

            foreach ($nodes as $node) {
                $info = ['name' => (string) $node->name, 'ok' => false, 'error' => '', 'count' => 0];

                try {
                    $client = new \GuzzleHttp\Client([
                        'base_uri' => $node->getConnectionAddress(),
                        'timeout' => 6,
                        'connect_timeout' => 3,
                        'http_errors' => false,
                        'verify' => config('app.env') === 'production',
                        'headers' => [
                            'Authorization' => 'Bearer ' . $node->getDecryptedKey(),
                            'Accept' => 'application/json',
                        ],
                    ]);

                    $res = $client->get('/api/servers');
                    $code = $res->getStatusCode();

                    if ($code === 200) {
                        $list = json_decode((string) $res->getBody(), true);
                        if (is_array($list)) {
                            foreach ($list as $row) {
                                $this->absorb($result, $row);
                            }
                            $info['ok'] = true;
                        }
                    } elseif ($code === 401 || $code === 403) {
                        $info['error'] = 'token ditolak (' . $code . ')';
                    } else {
                        // fallback: ambil satu per satu
                        $uuids = DB::table('servers')->where('node_id', $node->id)->limit(40)->pluck('uuid')->all();
                        foreach ($uuids as $uuid) {
                            $one = $client->get('/api/servers/' . $uuid);
                            if ($one->getStatusCode() === 200) {
                                $row = json_decode((string) $one->getBody(), true);
                                $this->absorb($result, $row);
                                $info['ok'] = true;
                            }
                        }
                        if (!$info['ok']) {
                            $info['error'] = 'HTTP ' . $code;
                        }
                    }
                } catch (\Throwable $e) {
                    $info['error'] = substr(preg_replace('/\s+/', ' ', $e->getMessage()), 0, 80);
                }

                $result['nodes'][$node->id] = $info;
            }

            return $result;
        });
    }

    private function wingsNote(): string
    {
        $w = $this->wingsData();
        $bad = [];

        foreach ($w['nodes'] as $n) {
            if (empty($n['ok'])) {
                $bad[] = $n['name'] . ' (' . ($n['error'] !== '' ? $n['error'] : 'tidak ada data') . ')';
            }
        }

        return $bad ? 'Node tidak terjangkau: ' . implode(', ', $bad) : '';
    }

    private function serverRows(): array
    {
        if ($this->rowsCache !== null) {
            return $this->rowsCache;
        }

        $nodes = DB::table('nodes')->pluck('name', 'id')->all();
        $owners = DB::table('users')->pluck('username', 'id')->all();
        $wings = $this->wingsData();

        $rows = [];
        $servers = DB::table('servers')->select('id', 'uuid', 'name', 'node_id', 'owner_id', 'memory', 'disk', 'cpu', 'status')->get();

        foreach ($servers as $s) {
            $w = isset($wings['servers'][$s->uuid]) ? $wings['servers'][$s->uuid] : null;
            $nodeOk = !empty($wings['nodes'][$s->node_id]['ok']);
            $status = (string) (isset($s->status) ? $s->status : '');

            $rows[] = [
                'id' => (int) $s->id,
                'name' => (string) $s->name,
                'uuid' => (string) $s->uuid,
                'node' => isset($nodes[$s->node_id]) ? $nodes[$s->node_id] : ('#' . $s->node_id),
                'owner' => isset($owners[$s->owner_id]) ? $owners[$s->owner_id] : ('#' . $s->owner_id),
                'status' => $status,
                'suspended' => $status === 'suspended',
                'node_ok' => $nodeOk,
                'known' => $w !== null,
                'state' => $w !== null ? $w['state'] : 'unknown',
                'cpu' => $w !== null ? $w['cpu'] : 0.0,
                'mem' => $w !== null ? $w['mem'] : 0,
                'disk' => $w !== null ? $w['disk'] : 0,
                'rx' => $w !== null ? $w['rx'] : 0,
                'tx' => $w !== null ? $w['tx'] : 0,
                'cpu_limit' => (float) $s->cpu,
                'mem_limit' => (int) $s->memory * 1048576,
                'disk_limit' => (int) $s->disk * 1048576,
            ];
        }

        $this->rowsCache = $rows;

        return $rows;
    }

    // ------------------------------------------------------------------
    // Tools: Monitoring Resource
    // ------------------------------------------------------------------

    private function toolTopRam(): array
    {
        $rows = array_values(array_filter($this->serverRows(), function ($r) {
            return $r['known'];
        }));

        usort($rows, function ($a, $b) {
            return $b['mem'] <=> $a['mem'];
        });

        $rows = array_slice($rows, 0, 10);

        $max = 0.0;
        foreach ($rows as $r) {
            $max = max($max, (float) $r['mem']);
        }

        $out = [];
        foreach ($rows as $i => $r) {
            $out[] = [
                $this->cell($i + 1),
                $this->serverCell($r),
                $this->cell($r['node']),
                $this->usageCell((float) $r['mem'], (float) $r['mem_limit'], function ($v) {
                    return self::bytes($v);
                }, $max),
            ];
        }

        return [
            'type' => 'table',
            'columns' => ['#', 'Server', 'Node', 'RAM'],
            'rows' => $out,
            'empty' => 'Belum ada data dari Wings (node mati atau belum ada server).',
            'note' => $this->wingsNote(),
        ];
    }

    private function toolNetTraffic(): array
    {
        $rows = array_values(array_filter($this->serverRows(), function ($r) {
            return $r['known'];
        }));

        usort($rows, function ($a, $b) {
            return ($b['rx'] + $b['tx']) <=> ($a['rx'] + $a['tx']);
        });

        $out = [];
        foreach (array_slice($rows, 0, 10) as $i => $r) {
            $out[] = [
                $this->cell($i + 1),
                $this->serverCell($r),
                $this->cell($r['node']),
                $this->cell(self::bytes($r['rx'])),
                $this->cell(self::bytes($r['tx'])),
                $this->cell(self::bytes($r['rx'] + $r['tx'])),
            ];
        }

        return [
            'type' => 'table',
            'columns' => ['#', 'Server', 'Node', 'Masuk', 'Keluar', 'Total'],
            'rows' => $out,
            'empty' => 'Belum ada data dari Wings.',
            'note' => $this->wingsNote(),
        ];
    }

    private function toolOverLimit(): array
    {
        $hits = [];

        foreach ($this->serverRows() as $r) {
            if (!$r['known'] || $r['mem_limit'] <= 0) {
                continue;
            }

            $pct = ($r['mem'] / $r['mem_limit']) * 100;

            if ($pct >= 90) {
                $hits[] = ['r' => $r, 'pct' => $pct];
            }
        }

        usort($hits, function ($a, $b) {
            return $b['pct'] <=> $a['pct'];
        });

        $out = [];
        foreach (array_slice($hits, 0, 15) as $h) {
            $out[] = [
                $this->serverCell($h['r']),
                $this->cell($h['r']['node']),
                $this->pctCell($h['pct'], self::bytes($h['r']['mem']) . ' / ' . self::bytes($h['r']['mem_limit'])),
            ];
        }

        return [
            'type' => 'table',
            'columns' => ['Server', 'Node', 'RAM'],
            'rows' => $out,
            'empty' => 'Tidak ada server yang RAM-nya mendekati limit.',
            'note' => count($hits) > 15 ? 'Menampilkan 15 dari ' . count($hits) . ' server.' : '',
        ];
    }

    private function toolServerOffline(): array
    {
        $list = [];

        foreach ($this->serverRows() as $r) {
            if ($r['suspended']) {
                $label = 'suspended';
                $badge = 'danger';
            } elseif ($r['status'] !== '') {
                $label = $r['status'];
                $badge = 'warning';
            } elseif (!$r['node_ok']) {
                $label = 'node mati';
                $badge = 'danger';
            } elseif ($r['known'] && in_array($r['state'], ['running', 'starting'], true)) {
                continue;
            } else {
                $label = $r['known'] ? $r['state'] : 'tidak ditemukan di node';
                $badge = 'warning';
            }

            $list[] = [
                $this->serverCell($r),
                $this->cell($r['owner']),
                $this->cell($r['node']),
                $this->cell($label, ['badge' => $badge]),
            ];
        }

        $total = count($list);

        return [
            'type' => 'table',
            'columns' => ['Server', 'Pemilik', 'Node', 'Status'],
            'rows' => array_slice($list, 0, 25),
            'empty' => 'Semua server berjalan normal.',
            'note' => $total > 25 ? 'Menampilkan 25 dari ' . $total . ' server.' : ($total > 0 ? 'Total ' . $total . ' server.' : ''),
        ];
    }

    private function toolVpsHealth(): array
    {
        $items = [];

        $mi = @file_get_contents('/proc/meminfo');
        if ($mi && preg_match('/MemTotal:\s+(\d+)/', $mi, $a) && preg_match('/MemAvailable:\s+(\d+)/', $mi, $b)) {
            $total = (float) $a[1] * 1024;
            $used = $total - ((float) $b[1] * 1024);
            $items[] = ['RAM VPS', $this->cell(self::bytes($used) . ' / ' . self::bytes($total), ['pct' => $total > 0 ? ($used / $total) * 100 : 0])];
        }

        $up = @file_get_contents('/proc/uptime');
        if ($up) {
            $items[] = ['Uptime VPS', $this->cell(self::duration((float) explode(' ', $up)[0]))];
        }

        $items[] = ['PHP', $this->cell(PHP_VERSION . ' • memory_limit ' . ini_get('memory_limit'))];

        try {
            $items[] = ['Failed jobs', $this->cell((string) DB::table('failed_jobs')->count())];
        } catch (\Throwable $e) {
            $items[] = ['Failed jobs', $this->cell('-')];
        }

        try {
            $items[] = ['Job menunggu (tabel jobs)', $this->cell((string) DB::table('jobs')->count())];
        } catch (\Throwable $e) {
            // driver queue bukan database, lewati
        }

        return ['type' => 'kv', 'items' => $items];
    }

    // ------------------------------------------------------------------
    // Tools: Keamanan & Anti DDoS
    // ------------------------------------------------------------------

    private function toolDdosMonitor(bool $isOwner = false): array
    {
        return [
            'type' => 'ddos',
            'state' => RexzzyGuardController::state(),
            'owner' => $isOwner,
        ];
    }

    private function toolSshSessions(bool $isOwner = false): array
    {
        return [
            'type' => 'ssh',
            'state' => RexzzyGuardController::state(),
            'owner' => $isOwner,
        ];
    }

    private function toolFailedLogins(): array
    {
        $since = now()->subDay();

        $total = DB::table('activity_logs')->where('event', 'auth:fail')->where('timestamp', '>=', $since)->count();

        $rows = DB::table('activity_logs')
            ->where('event', 'auth:fail')
            ->where('timestamp', '>=', $since)
            ->select('ip', DB::raw('COUNT(*) as c'), DB::raw('MAX(timestamp) as last_at'))
            ->groupBy('ip')
            ->orderByDesc('c')
            ->limit(10)
            ->get();

        $out = [];
        foreach ($rows as $r) {
            $out[] = [
                $this->cell($r->ip),
                $this->cell($r->c, ['badge' => ((int) $r->c >= 10 ? 'danger' : 'warning')]),
                $this->cell(substr((string) $r->last_at, 0, 19)),
            ];
        }

        return [
            'type' => 'table',
            'columns' => ['IP', 'Gagal', 'Terakhir (UTC)'],
            'rows' => $out,
            'empty' => 'Tidak ada login gagal dalam 24 jam terakhir.',
            'note' => $total > 0 ? 'Total ' . $total . ' percobaan gagal dalam 24 jam.' : '',
        ];
    }

    private function toolRecentActivity(): array
    {
        $rows = DB::table('activity_logs as a')
            ->leftJoin('users as u', function ($j) {
                $j->on('u.id', '=', 'a.actor_id')->where('a.actor_type', '=', 'Pterodactyl\\Models\\User');
            })
            ->orderByDesc('a.timestamp')
            ->limit(20)
            ->get(['a.timestamp', 'a.event', 'a.ip', 'u.username']);

        $out = [];
        foreach ($rows as $r) {
            $out[] = [
                $this->cell(substr((string) $r->timestamp, 0, 19)),
                $this->cell($r->username ? $r->username : '-'),
                $this->cell($r->event),
                $this->cell($r->ip ? $r->ip : '-'),
            ];
        }

        return [
            'type' => 'table',
            'columns' => ['Waktu (UTC)', 'Aktor', 'Event', 'IP'],
            'rows' => $out,
            'empty' => 'Belum ada aktivitas.',
        ];
    }

    private function toolAdminList(): array
    {
        $rows = DB::table('users')->where('root_admin', 1)->orderBy('id')->get(['id', 'username', 'email', 'use_totp']);

        $out = [];
        foreach ($rows as $u) {
            $white = RexzzyThemeController::isWhiteAdmin($u->id);
            $out[] = [
                $this->cell($u->id),
                $this->cell($u->username),
                $this->cell($u->email),
                $this->cell($u->use_totp ? 'Aktif' : 'Belum', ['badge' => $u->use_totp ? 'success' : 'warning']),
                $this->cell($white ? 'Ya' : 'Tidak', ['badge' => $white ? 'success' : 'default']),
            ];
        }

        return [
            'type' => 'table',
            'columns' => ['ID', 'Username', 'Email', '2FA', 'White admin'],
            'rows' => $out,
            'empty' => 'Tidak ada admin.',
        ];
    }

    // ------------------------------------------------------------------
    // Tools: Pengguna & Data
    // ------------------------------------------------------------------

    private function toolTopUsers(): array
    {
        $rows = DB::table('users')
            ->leftJoin('servers', 'servers.owner_id', '=', 'users.id')
            ->groupBy('users.id', 'users.username')
            ->select('users.id', 'users.username', DB::raw('COUNT(servers.id) as c'))
            ->orderByDesc('c')
            ->limit(10)
            ->get();

        $max = 0;
        foreach ($rows as $r) {
            $max = max($max, (int) $r->c);
        }

        $out = [];
        foreach ($rows as $i => $r) {
            $out[] = [
                $this->cell($i + 1),
                $this->cell($r->username),
                $this->pctCell($max > 0 ? ((int) $r->c / $max) * 100 : 0, $r->c . ' server'),
            ];
        }

        $none = DB::table('users')->whereNotExists(function ($q) {
            $q->select(DB::raw(1))->from('servers')->whereColumn('servers.owner_id', 'users.id');
        })->count();

        return [
            'type' => 'table',
            'columns' => ['#', 'User', 'Jumlah server'],
            'rows' => $out,
            'empty' => 'Belum ada user.',
            'note' => $none . ' user belum punya server.',
        ];
    }

    private function toolNewUsers(): array
    {
        $rows = DB::table('users')->orderByDesc('id')->limit(10)->get(['id', 'username', 'email', 'created_at']);

        $out = [];
        foreach ($rows as $u) {
            $out[] = [
                $this->cell($u->id),
                $this->cell($u->username),
                $this->cell($u->email),
                $this->cell(substr((string) $u->created_at, 0, 10)),
            ];
        }

        return [
            'type' => 'table',
            'columns' => ['ID', 'Username', 'Email', 'Daftar'],
            'rows' => $out,
            'empty' => 'Belum ada user.',
        ];
    }

    private function toolEggStats(): array
    {
        $rows = DB::table('servers')
            ->join('eggs', 'eggs.id', '=', 'servers.egg_id')
            ->groupBy('eggs.id', 'eggs.name')
            ->select('eggs.name', DB::raw('COUNT(*) as c'))
            ->orderByDesc('c')
            ->limit(15)
            ->get();

        $total = 0;
        foreach ($rows as $r) {
            $total += (int) $r->c;
        }

        $out = [];
        foreach ($rows as $r) {
            $out[] = [
                $this->cell($r->name),
                $this->pctCell($total > 0 ? ((int) $r->c / $total) * 100 : 0, $r->c . ' server'),
            ];
        }

        return [
            'type' => 'table',
            'columns' => ['Egg', 'Jumlah'],
            'rows' => $out,
            'empty' => 'Belum ada server.',
        ];
    }

    private function toolBackupUsage(): array
    {
        $rows = DB::table('backups')
            ->join('servers', 'servers.id', '=', 'backups.server_id')
            ->whereNull('backups.deleted_at')
            ->where('backups.is_successful', 1)
            ->groupBy('servers.id', 'servers.name')
            ->select('servers.id', 'servers.name', DB::raw('COUNT(*) as c'), DB::raw('SUM(backups.bytes) as b'))
            ->orderByDesc('b')
            ->limit(10)
            ->get();

        $out = [];
        foreach ($rows as $r) {
            $out[] = [
                $this->serverCell(['id' => (int) $r->id, 'name' => (string) $r->name]),
                $this->cell($r->c),
                $this->cell(self::bytes($r->b)),
            ];
        }

        return [
            'type' => 'table',
            'columns' => ['Server', 'Jumlah backup', 'Total ukuran'],
            'rows' => $out,
            'empty' => 'Belum ada backup.',
        ];
    }

    // ------------------------------------------------------------------
    // Tools: Sistem
    // ------------------------------------------------------------------

    private function toolPanelLog(): array
    {
        $files = glob(storage_path('logs/laravel*.log'));

        if (!is_array($files) || count($files) === 0) {
            return ['type' => 'pre', 'text' => 'Tidak ada file log.', 'note' => ''];
        }

        usort($files, function ($a, $b) {
            return filemtime($b) <=> filemtime($a);
        });

        $file = $files[0];
        $size = (int) filesize($file);
        $text = '';
        $fh = @fopen($file, 'rb');

        if ($fh) {
            $read = min($size, 65536);
            if ($size > $read) {
                fseek($fh, -$read, SEEK_END);
            }
            if ($read > 0) {
                $text = (string) fread($fh, $read);
            }
            fclose($fh);
        }

        $lines = array_slice(explode("\n", $text), -40);
        $lines = array_map(function ($l) {
            return substr($l, 0, 400);
        }, $lines);

        $body = trim(implode("\n", $lines));

        return [
            'type' => 'pre',
            'text' => $body !== '' ? $body : 'Log kosong.',
            'note' => basename($file) . ' • ' . self::bytes($size),
        ];
    }

    private function toolClearOffline(bool $isOwner = false): array
    {
        $servers = $this->offlineServers();
        $users = $this->idleUsers();

        $sNames = [];
        foreach (array_slice($servers, 0, 15) as $r) {
            $sNames[] = $r['name'] . ' (' . $r['owner'] . ')';
        }

        $uNames = [];
        foreach (array_slice($users, 0, 15) as $u) {
            $uNames[] = $u->username . ' (#' . $u->id . ')';
        }

        return [
            'type' => 'clear',
            'owner' => $isOwner,
            'server_total' => count($servers),
            'servers' => $sNames,
            'user_total' => count($users),
            'users' => $uNames,
            'max_servers' => self::CLEAR_MAX_SERVERS,
            'max_users' => self::CLEAR_MAX_USERS,
            'note' => $this->wingsNote(),
        ];
    }

    private function toolMaintenance(bool $isOwner = false): array
    {
        return ['type' => 'actions', 'owner' => $isOwner];
    }
}
RXTOOLS

if php -l "${TOOLS_CONTROLLER}.new" >/dev/null 2>&1; then
    mv -f "${TOOLS_CONTROLLER}.new" "$TOOLS_CONTROLLER"
else
    php -l "${TOOLS_CONTROLLER}.new" || true
    rm -f "${TOOLS_CONTROLLER}.new"
    if [[ ! -f "$TOOLS_CONTROLLER" ]]; then
        TOOLS_OK=0
    fi
    echo "PERINGATAN: Syntax controller Tools tidak valid, Tools tidak diperbarui."
fi

if [[ "$TOOLS_OK" -eq 1 ]]; then
cat > "$TOOLS_VIEW" <<'RXTOOLSVIEW'
@extends('layouts.admin')

@section('title')
    Tools
@endsection

@section('content-header')
    <h1>Tools<small>Pantau, amankan, dan rawat panel dari satu tempat.</small></h1>
    <ol class="breadcrumb">
        <li><a href="{{ route('admin.index') }}">Admin</a></li>
        <li class="active">Tools</li>
    </ol>
@endsection

@section('content')
@php
    $rxCell = function ($c) {
        if (!is_array($c)) {
            return e((string) $c);
        }
        $text = e(isset($c['t']) ? $c['t'] : '');
        if (!empty($c['url'])) {
            $text = '<a href="' . e($c['url']) . '">' . $text . '</a>';
        }
        if (isset($c['badge'])) {
            $text = '<span class="label label-' . e($c['badge']) . '">' . e(isset($c['t']) ? $c['t'] : '') . '</span>';
        }
        if (isset($c['pct'])) {
            $p = max(0, min(100, (float) $c['pct']));
            $cls = $p >= 85 ? 'danger' : ($p >= 60 ? 'warning' : 'success');
            $text = '<div style="min-width:130px;">' . $text
                . '<div class="progress" style="margin:3px 0 0;height:5px;"><div class="progress-bar progress-bar-' . $cls . '" style="width:' . round($p, 1) . '%;"></div></div></div>';
        }
        return $text;
    };
    $rxUntil = function ($ts) {
        $ts = (int) $ts;
        return $ts > 0 ? date('d M H:i', $ts) : 'permanen';
    };
@endphp
<style>
    .rx-flex{display:flex;flex-wrap:wrap;}
    .rx-flex:before,.rx-flex:after{display:none;}
    .rx-flex>[class*="col-"]{display:flex;}
    .rx-flex>[class*="col-"]>.box{width:100%;}
    .rx-sw{display:block;padding:6px 0;margin:0;font-weight:400;cursor:pointer;}
    .rx-sw input{margin-right:6px;}
    .rx-pre{max-height:360px;overflow:auto;white-space:pre-wrap;word-break:break-all;font-size:12px;margin:0;}
    .rx-chips{padding:10px 15px 0;}
    .rx-chips .label{display:inline-block;margin:0 4px 6px 0;font-size:11px;padding:5px 8px;}
    .rx-stat{display:inline-block;margin:0 18px 8px 0;}
    .rx-stat b{font-size:18px;display:block;line-height:1.1;}
    .rx-stat span{font-size:11px;opacity:.7;text-transform:uppercase;letter-spacing:.06em;}
    .rx-list{margin:6px 0 0;padding-left:18px;font-size:12px;}
</style>

<div class="row">
    <div class="col-xs-12">
        @if(session('rexzzy_ok'))
            <div class="alert alert-success">{{ session('rexzzy_ok') }}</div>
        @endif
        @if(session('rexzzy_error'))
            <div class="alert alert-danger">{{ session('rexzzy_error') }}</div>
        @endif
    </div>
</div>

<div class="row">
    <div class="col-md-3 col-sm-6 col-xs-12">
        <div class="info-box">
            <span class="info-box-icon bg-aqua"><i class="fa fa-server"></i></span>
            <div class="info-box-content"><span class="info-box-text">Total Server</span><span class="info-box-number">{{ $summary['servers'] }}</span></div>
        </div>
    </div>
    <div class="col-md-3 col-sm-6 col-xs-12">
        <div class="info-box">
            <span class="info-box-icon bg-green"><i class="fa fa-users"></i></span>
            <div class="info-box-content"><span class="info-box-text">Total User</span><span class="info-box-number">{{ $summary['users'] }}</span></div>
        </div>
    </div>
    <div class="col-md-3 col-sm-6 col-xs-12">
        <div class="info-box">
            <span class="info-box-icon {{ $summary['guard'] ? 'bg-green' : 'bg-red' }}"><i class="fa fa-shield"></i></span>
            <div class="info-box-content">
                <span class="info-box-text">Guard / Anti DDoS</span>
                <span class="info-box-number">{{ $summary['guard'] ? 'Aktif • ' . $summary['mode'] : 'Tidak aktif' }}</span>
            </div>
        </div>
    </div>
    <div class="col-md-3 col-sm-6 col-xs-12">
        <div class="info-box">
            <span class="info-box-icon bg-yellow"><i class="fa fa-ban"></i></span>
            <div class="info-box-content"><span class="info-box-text">IP Terblokir</span><span class="info-box-number">{{ $summary['bans'] === null ? '-' : $summary['bans'] }}</span></div>
        </div>
    </div>
</div>

<div class="row">
    <div class="col-xs-12">
        <div style="margin-bottom:15px;">
            <a href="{{ route('admin.tools', ['refresh' => 1]) }}" class="btn btn-primary btn-sm"><i class="fa fa-refresh"></i> Refresh data</a>
            <span class="text-muted" style="margin-left:8px;">Diperbarui {{ $generatedAt }} • data Wings di-cache 20 detik</span>
        </div>

        @if($isOwner)
        <div class="box box-primary collapsed-box">
            <div class="box-header with-border">
                <h3 class="box-title"><i class="fa fa-sliders"></i> Aktifkan / Nonaktifkan Tools</h3>
                <div class="box-tools pull-right">
                    <button type="button" class="btn btn-box-tool" data-widget="collapse"><i class="fa fa-plus"></i></button>
                </div>
            </div>
            <form method="POST" action="{{ route('admin.tools.toggle') }}" id="rx-tools-form">
                {{ csrf_field() }}
                <div class="box-body">
                    @foreach($groups as $group => $keys)
                        <h4>{{ $group }}</h4>
                        <div class="row">
                            @foreach($keys as $key)
                                <div class="col-md-6">
                                    <label class="rx-sw">
                                        <input type="checkbox" name="tools[]" value="{{ $key }}" {{ !empty($enabled[$key]) ? 'checked' : '' }}>
                                        <strong>{{ $catalog[$key]['title'] }}</strong>
                                        <span class="text-muted"> - {{ $catalog[$key]['desc'] }}</span>
                                    </label>
                                </div>
                            @endforeach
                        </div>
                    @endforeach
                </div>
                <div class="box-footer">
                    <button type="submit" class="btn btn-primary"><i class="fa fa-save"></i> Simpan</button>
                    <button type="button" class="btn btn-default" onclick="document.querySelectorAll('#rx-tools-form input[type=checkbox]').forEach(function(c){c.checked=true;});">Aktifkan semua</button>
                    <button type="button" class="btn btn-default" onclick="document.querySelectorAll('#rx-tools-form input[type=checkbox]').forEach(function(c){c.checked=false;});">Nonaktifkan semua</button>
                </div>
            </form>
        </div>
        @endif

        @if(count($tools) === 0)
            <div class="alert alert-info">Belum ada tool yang aktif.@if($isOwner) Buka panel "Aktifkan / Nonaktifkan Tools" di atas untuk mengaktifkannya.@endif</div>
        @endif
    </div>
</div>

<div class="row rx-flex">
    @foreach($tools as $key => $tool)
        @php
            $meta = $catalog[$key];
            $wide = in_array($tool['type'], ['pre', 'actions', 'clear', 'ddos', 'ssh'], true);
        @endphp
        <div class="{{ $wide ? 'col-xs-12' : 'col-md-6' }}">
            <div class="box box-primary">
                <div class="box-header with-border">
                    <h3 class="box-title"><i class="fa {{ $meta['icon'] }}"></i> {{ $meta['title'] }}</h3>
                </div>

                @if($tool['type'] === 'error')
                    <div class="box-body">
                        <div class="alert alert-danger" style="margin:0;">Gagal memuat tool ini: {{ $tool['message'] }}</div>
                    </div>

                @elseif($tool['type'] === 'table')
                    <div class="box-body table-responsive no-padding">
                        @if(count($tool['rows']) === 0)
                            <p class="text-muted" style="padding:12px 15px;margin:0;">{{ $tool['empty'] }}</p>
                        @else
                            <table class="table table-hover">
                                <thead>
                                    <tr>
                                        @foreach($tool['columns'] as $col)
                                            <th>{{ $col }}</th>
                                        @endforeach
                                    </tr>
                                </thead>
                                <tbody>
                                    @foreach($tool['rows'] as $row)
                                        <tr>
                                            @foreach($row as $cell)
                                                <td>{!! $rxCell($cell) !!}</td>
                                            @endforeach
                                        </tr>
                                    @endforeach
                                </tbody>
                            </table>
                        @endif
                    </div>
                    @if(!empty($tool['note']))
                        <div class="box-footer"><span class="text-muted small">{{ $tool['note'] }}</span></div>
                    @endif

                @elseif($tool['type'] === 'kv')
                    <div class="box-body table-responsive no-padding">
                        <table class="table table-hover">
                            <tbody>
                                @foreach($tool['items'] as $item)
                                    <tr>
                                        <td style="width:40%;"><strong>{{ $item[0] }}</strong></td>
                                        <td>{!! $rxCell($item[1]) !!}</td>
                                    </tr>
                                @endforeach
                            </tbody>
                        </table>
                    </div>

                @elseif($tool['type'] === 'pre')
                    <div class="box-body">
                        <pre class="rx-pre">{{ $tool['text'] }}</pre>
                    </div>
                    @if(!empty($tool['note']))
                        <div class="box-footer"><span class="text-muted small">{{ $tool['note'] }}</span></div>
                    @endif

                @elseif($tool['type'] === 'ddos')
                    @php $st = $tool['state']; @endphp
                    @if($st === null)
                        <div class="box-body">
                            <div class="alert alert-warning" style="margin:0;">
                                Layanan Guard belum berjalan, jadi data koneksi belum tersedia.
                                Cek di VPS: <code>systemctl status rexzzy-guard</code> atau jalankan ulang script install.
                            </div>
                        </div>
                    @else
                        @php
                            $mods = isset($st['modules']) && is_array($st['modules']) ? $st['modules'] : [];
                            $on = [];
                            foreach (['layer7' => 'L7', 'layer4' => 'L4'] as $mk => $mn) {
                                if (!empty($mods[$mk]['installed'])) { $on[] = $mn; }
                            }
                            $tot = isset($st['total']) && is_array($st['total']) ? $st['total'] : [];
                            $topList = isset($st['top']) && is_array($st['top']) ? $st['top'] : [];
                            $banList = isset($st['bans']) && is_array($st['bans']) ? $st['bans'] : [];
                        @endphp
                        <div class="box-body" style="padding-bottom:0;">
                            <div class="rx-stat"><b>{{ $on ? implode(' + ', $on) : 'OFF' }}</b><span>Anti DDoS</span></div>
                            <div class="rx-stat"><b>{{ isset($tot['tcp']) ? $tot['tcp'] : 0 }}</b><span>Koneksi TCP</span></div>
                            <div class="rx-stat"><b>{{ isset($tot['syn']) ? $tot['syn'] : 0 }}</b><span>Half-open (SYN)</span></div>
                            <div class="rx-stat"><b>{{ isset($tot['udp']) ? $tot['udp'] : 0 }}</b><span>Flow UDP</span></div>
                            <div class="rx-stat"><b>{{ isset($tot['ips']) ? $tot['ips'] : 0 }}</b><span>IP unik</span></div>
                            <div class="rx-stat"><b>{{ count($banList) }}</b><span>IP terblokir</span></div>
                        </div>
                        <div class="box-body table-responsive no-padding">
                            <h4 style="margin:6px 15px;">IP dengan koneksi terbanyak</h4>
                            @if(count($topList) === 0)
                                <p class="text-muted" style="padding:6px 15px 12px;margin:0;">Belum ada koneksi dari IP publik.</p>
                            @else
                                <table class="table table-hover">
                                    <thead>
                                        <tr><th>IP</th><th>TCP</th><th>SYN</th><th>UDP</th><th>Status</th><th class="text-right">Aksi</th></tr>
                                    </thead>
                                    <tbody>
                                        @foreach($topList as $ip)
                                            <tr>
                                                <td><code>{{ $ip['ip'] }}</code></td>
                                                <td>{{ $ip['conns'] }}</td>
                                                <td>{{ $ip['syn'] }}</td>
                                                <td>{{ $ip['udp'] }}</td>
                                                <td>
                                                    @if(!empty($ip['wl']))
                                                        <span class="label label-default">whitelist</span>
                                                    @elseif(!empty($ip['sus']))
                                                        <span class="label label-danger">mencurigakan</span>
                                                    @else
                                                        <span class="label label-success">normal</span>
                                                    @endif
                                                </td>
                                                <td class="text-right">
                                                    @if($tool['owner'] && empty($ip['wl']))
                                                        <form method="POST" action="{{ route('admin.guard.block') }}" style="display:inline;" onsubmit="return confirm('Blokir IP {{ $ip['ip'] }}?');">
                                                            {{ csrf_field() }}
                                                            <input type="hidden" name="ip" value="{{ $ip['ip'] }}">
                                                            <button type="submit" class="btn btn-xs btn-danger"><i class="fa fa-ban"></i> Blokir</button>
                                                        </form>
                                                    @endif
                                                </td>
                                            </tr>
                                        @endforeach
                                    </tbody>
                                </table>
                            @endif
                        </div>
                        <div class="box-body table-responsive no-padding">
                            <h4 style="margin:6px 15px;">IP terblokir</h4>
                            @if(count($banList) === 0)
                                <p class="text-muted" style="padding:6px 15px 12px;margin:0;">Tidak ada IP yang sedang diblokir.</p>
                            @else
                                <table class="table table-hover">
                                    <thead>
                                        <tr><th>IP</th><th>Alasan</th><th>Sampai</th><th class="text-right">Aksi</th></tr>
                                    </thead>
                                    <tbody>
                                        @foreach($banList as $b)
                                            <tr>
                                                <td><code>{{ $b['ip'] }}</code></td>
                                                <td>{{ $b['reason'] }}</td>
                                                <td>{{ $rxUntil($b['until']) }}</td>
                                                <td class="text-right">
                                                    @if($tool['owner'])
                                                        <form method="POST" action="{{ route('admin.guard.unblock') }}" style="display:inline;">
                                                            {{ csrf_field() }}
                                                            <input type="hidden" name="ip" value="{{ $b['ip'] }}">
                                                            <button type="submit" class="btn btn-xs btn-default"><i class="fa fa-unlock"></i> Buka blokir</button>
                                                        </form>
                                                    @endif
                                                </td>
                                            </tr>
                                        @endforeach
                                    </tbody>
                                </table>
                            @endif
                        </div>
                        <div class="box-footer">
                            <span class="text-muted small">Data dari layanan Guard (diperbarui tiap ±2 detik). Atur proteksi di menu Anti DDoS.</span>
                        </div>
                    @endif

                @elseif($tool['type'] === 'ssh')
                    @php $st = $tool['state']; @endphp
                    @if($st === null)
                        <div class="box-body">
                            <div class="alert alert-warning" style="margin:0;">
                                Layanan Guard belum berjalan, jadi data SSH belum tersedia.
                                Cek di VPS: <code>systemctl status rexzzy-guard</code>.
                            </div>
                        </div>
                    @else
                        @php
                            $sess = isset($st['ssh']) && is_array($st['ssh']) ? $st['ssh'] : [];
                            $fails = isset($st['ssh_fail']) && is_array($st['ssh_fail']) ? $st['ssh_fail'] : [];
                        @endphp
                        <div class="box-body table-responsive no-padding">
                            <h4 style="margin:6px 15px;">Sesi SSH aktif</h4>
                            @if(count($sess) === 0)
                                <p class="text-muted" style="padding:6px 15px 12px;margin:0;">Tidak ada sesi SSH aktif.</p>
                            @else
                                <table class="table table-hover">
                                    <thead>
                                        <tr><th>PID</th><th>User</th><th>IP</th><th>TTY</th><th>Login</th><th class="text-right">Aksi</th></tr>
                                    </thead>
                                    <tbody>
                                        @foreach($sess as $s)
                                            <tr>
                                                <td><code>{{ $s['pid'] }}</code></td>
                                                <td>{{ $s['user'] }}</td>
                                                <td>{{ $s['ip'] }}</td>
                                                <td>{{ $s['tty'] }}</td>
                                                <td>{{ $s['since'] }}</td>
                                                <td class="text-right">
                                                    @if($tool['owner'])
                                                        <form method="POST" action="{{ route('admin.guard.kill') }}" style="display:inline;" onsubmit="return confirm('Putuskan sesi SSH {{ $s['user'] }} dari {{ $s['ip'] }}?');">
                                                            {{ csrf_field() }}
                                                            <input type="hidden" name="pid" value="{{ $s['pid'] }}">
                                                            <button type="submit" class="btn btn-xs btn-danger"><i class="fa fa-times-circle"></i> Kill SSH</button>
                                                        </form>
                                                    @endif
                                                </td>
                                            </tr>
                                        @endforeach
                                    </tbody>
                                </table>
                            @endif
                        </div>
                        <div class="box-body table-responsive no-padding">
                            <h4 style="margin:6px 15px;">Login SSH gagal (10 menit terakhir)</h4>
                            @if(count($fails) === 0)
                                <p class="text-muted" style="padding:6px 15px 12px;margin:0;">Tidak ada percobaan login SSH gagal.</p>
                            @else
                                <table class="table table-hover">
                                    <thead>
                                        <tr><th>IP</th><th>Gagal</th><th class="text-right">Aksi</th></tr>
                                    </thead>
                                    <tbody>
                                        @foreach($fails as $f)
                                            <tr>
                                                <td><code>{{ $f['ip'] }}</code></td>
                                                <td><span class="label label-{{ (int) $f['count'] >= 10 ? 'danger' : 'warning' }}">{{ $f['count'] }}</span></td>
                                                <td class="text-right">
                                                    @if($tool['owner'])
                                                        <form method="POST" action="{{ route('admin.guard.block') }}" style="display:inline;" onsubmit="return confirm('Blokir IP {{ $f['ip'] }}?');">
                                                            {{ csrf_field() }}
                                                            <input type="hidden" name="ip" value="{{ $f['ip'] }}">
                                                            <button type="submit" class="btn btn-xs btn-danger"><i class="fa fa-ban"></i> Blokir</button>
                                                        </form>
                                                    @endif
                                                </td>
                                            </tr>
                                        @endforeach
                                    </tbody>
                                </table>
                            @endif
                        </div>
                        <div class="box-footer">
                            <span class="text-muted small">Kill SSH hanya memutus sesi login SSH (proses sshd), bukan layanan sshd-nya. Data login gagal dihitung sejak Guard aktif, dari /var/log/auth.log.</span>
                        </div>
                    @endif

                @elseif($tool['type'] === 'clear')
                    <div class="box-body">
                        <div class="row">
                            <div class="col-md-6">
                                <h4>Server offline <span class="label label-warning">{{ $tool['server_total'] }}</span></h4>
                                @if($tool['server_total'] === 0)
                                    <p class="text-muted">Tidak ada server offline.</p>
                                @else
                                    <ul class="rx-list">
                                        @foreach($tool['servers'] as $n)
                                            <li>{{ $n }}</li>
                                        @endforeach
                                        @if($tool['server_total'] > count($tool['servers']))
                                            <li class="text-muted">dan {{ $tool['server_total'] - count($tool['servers']) }} lainnya…</li>
                                        @endif
                                    </ul>
                                @endif
                            </div>
                            <div class="col-md-6">
                                <h4>User tanpa server <span class="label label-warning">{{ $tool['user_total'] }}</span></h4>
                                @if($tool['user_total'] === 0)
                                    <p class="text-muted">Tidak ada user tanpa server.</p>
                                @else
                                    <ul class="rx-list">
                                        @foreach($tool['users'] as $n)
                                            <li>{{ $n }}</li>
                                        @endforeach
                                        @if($tool['user_total'] > count($tool['users']))
                                            <li class="text-muted">dan {{ $tool['user_total'] - count($tool['users']) }} lainnya…</li>
                                        @endif
                                    </ul>
                                @endif
                            </div>
                        </div>
                        <p class="text-muted small" style="margin-top:12px;">
                            Server dihitung "offline" hanya jika Wings melaporkan status offline dan node terhubung. Server suspended, sedang install, atau di node yang mati tidak ikut.
                            Admin, white admin, dan user yang menjadi subuser tidak ikut dihapus. Maksimal {{ $tool['max_servers'] }} server dan {{ $tool['max_users'] }} user per eksekusi.
                            @if(!empty($tool['note'])) <br>{{ $tool['note'] }} @endif
                        </p>
                        @if($tool['owner'])
                            <form method="POST" action="{{ route('admin.tools.clear') }}" onsubmit="return confirm('Yakin menghapus data di atas? Tidak bisa dibatalkan.');">
                                {{ csrf_field() }}
                                <label class="rx-sw"><input type="checkbox" name="do_servers" value="1" checked> Hapus server offline</label>
                                <label class="rx-sw"><input type="checkbox" name="do_users" value="1" checked> Hapus user tanpa server</label>
                                <div class="input-group" style="max-width:420px;margin-top:8px;">
                                    <input type="text" name="confirm" class="form-control" placeholder="Ketik HAPUS untuk konfirmasi" autocomplete="off">
                                    <span class="input-group-btn">
                                        <button type="submit" class="btn btn-danger"><i class="fa fa-eraser"></i> Clear Offline</button>
                                    </span>
                                </div>
                            </form>
                        @else
                            <p class="text-muted" style="margin:0;">Clear Offline hanya bisa dijalankan oleh admin ID 1.</p>
                        @endif
                    </div>

                @elseif($tool['type'] === 'actions')
                    <div class="box-body">
                        @if($tool['owner'])
                            <div class="row">
                                @foreach($actions as $akey => $a)
                                    <div class="col-md-4" style="margin-bottom:12px;">
                                        <form method="POST" action="{{ route('admin.tools.action') }}" @if($a[2]) onsubmit="return confirm('Yakin? Aksi ini tidak bisa dibatalkan.');" @endif>
                                            {{ csrf_field() }}
                                            <input type="hidden" name="action" value="{{ $akey }}">
                                            <button type="submit" class="btn btn-block {{ $a[2] ? 'btn-danger' : 'btn-default' }}">{{ $a[0] }}</button>
                                            <p class="text-muted small" style="margin:4px 0 0;">{{ $a[1] }}</p>
                                        </form>
                                    </div>
                                @endforeach
                            </div>
                        @else
                            <p class="text-muted" style="margin:0;">Aksi pemeliharaan hanya bisa dijalankan oleh admin ID 1.</p>
                        @endif
                    </div>
                @endif
            </div>
        </div>
    @endforeach
</div>
@endsection
RXTOOLSVIEW

    if [[ ! -f "$TOOLS_FILE" ]]; then
        printf '{}' > "$TOOLS_FILE"
    fi

    chown "$OWNER" "$TOOLS_CONTROLLER" "$TOOLS_VIEW" "$TOOLS_FILE"
    chmod 644 "$TOOLS_CONTROLLER" "$TOOLS_VIEW"
    chmod 664 "$TOOLS_FILE"
fi

# ---------- 1c3. Anti DDoS / Guard (controller + halaman) ----------
cat > "${GUARD_CONTROLLER}.new" <<'RXGUARDCTRL'
<?php

namespace Pterodactyl\Http\Controllers\Admin;

use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Pterodactyl\Http\Controllers\Controller;

class RexzzyGuardController extends Controller
{
    public const DIR = '/var/lib/rexzzy-guard';

    private const FLAGS = ['proxy', 'captcha', 'layer7', 'layer4', 'antiproxy', 'antikill'];

    // ------------------------------------------------------------------
    // Helper statis 
    // ------------------------------------------------------------------

    public static function validIp($ip): bool
    {
        return filter_var($ip, FILTER_VALIDATE_IP, FILTER_FLAG_IPV4) !== false;
    }

    public static function validPublicIp($ip): bool
    {
        return filter_var($ip, FILTER_VALIDATE_IP, FILTER_FLAG_IPV4 | FILTER_FLAG_NO_PRIV_RANGE | FILTER_FLAG_NO_RES_RANGE) !== false;
    }

    public static function config(): array
    {
        $cfg = ['proxy' => false, 'captcha' => false, 'layer7' => false, 'layer4' => false, 'antiproxy' => false, 'antikill' => false, 'whitelist' => [], 'node_ips' => []];

        try {
            $path = self::DIR . '/config.json';
            if (is_file($path) && is_readable($path)) {
                $raw = json_decode((string) file_get_contents($path), true);
                if (is_array($raw)) {
                    foreach (self::FLAGS as $k) {
                        $cfg[$k] = !empty($raw[$k]);
                    }
                    foreach (['whitelist', 'node_ips'] as $k) {
                        if (isset($raw[$k]) && is_array($raw[$k])) {
                            $list = [];
                            foreach ($raw[$k] as $ip) {
                                if (is_string($ip) && self::validIp($ip)) {
                                    $list[] = $ip;
                                }
                            }
                            $cfg[$k] = array_values(array_unique($list));
                        }
                    }
                }
            }
        } catch (\Throwable $e) {
            // pakai default
        }

        return $cfg;
    }

    /**
     * Status terbaru dari daemon Guard. null jika daemon mati / data basi (>30 detik).
     */
    public static function state(): ?array
    {
        try {
            $path = self::DIR . '/state.json';
            if (!is_file($path) || !is_readable($path)) {
                return null;
            }
            $data = json_decode((string) file_get_contents($path), true);
            if (!is_array($data) || !isset($data['ts'])) {
                return null;
            }
            if (time() - (int) $data['ts'] > 30) {
                return null;
            }

            return $data;
        } catch (\Throwable $e) {
            return null;
        }
    }

    private static function nodeIps(): array
    {
        $ips = [];

        try {
            foreach (\Pterodactyl\Models\Node::query()->pluck('fqdn')->all() as $host) {
                $host = (string) $host;
                if (self::validIp($host)) {
                    $ips[] = $host;
                    continue;
                }
                $ip = @gethostbyname($host);
                if ($ip !== $host && self::validIp($ip)) {
                    $ips[] = $ip;
                }
            }
        } catch (\Throwable $e) {
            // abaikan
        }

        return array_values(array_unique($ips));
    }

    private static function save(array $cfg): bool
    {
        $flags = [];
        foreach (self::FLAGS as $k) {
            $flags[$k] = !empty($cfg[$k]);
        }

        $out = $flags + [
            'whitelist' => array_values($cfg['whitelist']),
            'node_ips' => self::nodeIps(),
        ];

        $path = self::DIR . '/config.json';

        if (!is_file($path) || !is_writable($path)) {
            return false;
        }

        return @file_put_contents($path, json_encode($out, JSON_PRETTY_PRINT), LOCK_EX) !== false;
    }

    private static function queue(string $line): bool
    {
        $path = self::DIR . '/queue.txt';

        if (!is_file($path) || !is_writable($path)) {
            return false;
        }

        return @file_put_contents($path, $line . "\n", FILE_APPEND | LOCK_EX) !== false;
    }

    private function authorizeOwner(Request $request): void
    {
        $user = $request->user();

        if (!$user || (int) $user->id !== 1) {
            abort(403);
        }
    }

    // ------------------------------------------------------------------
    // Halaman Anti DDoS
    // ------------------------------------------------------------------

    public function index(Request $request)
    {
        $this->authorizeOwner($request);

        return view('admin.rexzzy-guard', [
            'cfg' => self::config(),
            'state' => self::state(),
            'myIp' => (string) $request->ip(),
        ]);
    }

    public function live(Request $request)
    {
        $this->authorizeOwner($request);
        $state = self::state();

        return response()->json(['active' => $state !== null, 'state' => $state])->header('Cache-Control', 'no-store');
    }

    public function toggle(Request $request): RedirectResponse
    {
        $this->authorizeOwner($request);

        $key = (string) $request->input('key', '');
        $on = (string) $request->input('value', '') === 'on';

        if (!in_array($key, self::FLAGS, true)) {
            return redirect()->route('admin.guard')->with('rexzzy_error', 'Pengaturan tidak dikenal.');
        }

        $cfg = self::config();
        $cfg[$key] = $on;

        // Anti-terkunci: IP admin yang sedang membuka panel otomatis di-whitelist
        $extra = '';
        if ($on && $key !== 'proxy') {
            $mine = (string) $request->ip();
            if (self::validPublicIp($mine) && !in_array($mine, $cfg['whitelist'], true)) {
                $cfg['whitelist'][] = $mine;
                $extra = ' IP kamu (' . $mine . ') otomatis masuk whitelist.';
            }
        }

        if (!self::save($cfg)) {
            return redirect()->route('admin.guard')
                ->with('rexzzy_error', 'Gagal menyimpan. Pastikan script install sudah dijalankan penuh (folder ' . self::DIR . ' dan config.json harus ada).');
        }

        $names = ['proxy' => 'Mode proxy/Cloudflare', 'captcha' => 'CAPTCHA', 'layer7' => 'Layer 7', 'layer4' => 'Layer 4', 'antiproxy' => 'Anti Proxy', 'antikill' => 'Anti Kill SSH'];

        return redirect()->route('admin.guard')
            ->with('rexzzy_ok', $names[$key] . ($on ? ' diaktifkan' : ' dinonaktifkan') . '. Diproses di latar belakang, lihat status di halaman ini.' . $extra);
    }

    public function addWhitelist(Request $request): RedirectResponse
    {
        $this->authorizeOwner($request);

        $raw = trim((string) $request->input('ips', ''));
        $parts = preg_split('/[\s,;]+/', $raw, -1, PREG_SPLIT_NO_EMPTY);

        if (empty($parts)) {
            return redirect()->route('admin.guard')->with('rexzzy_error', 'Masukkan IP, contoh: 1.2.3.4 atau 1.2.3.4,5.6.7.8');
        }

        $cfg = self::config();

        foreach ($parts as $part) {
            if (!self::validIp($part)) {
                return redirect()->route('admin.guard')->with('rexzzy_error', 'IP tidak valid (hanya IPv4): ' . e($part));
            }
            if (!in_array($part, $cfg['whitelist'], true)) {
                $cfg['whitelist'][] = $part;
            }
        }

        if (count($cfg['whitelist']) > 200) {
            return redirect()->route('admin.guard')->with('rexzzy_error', 'Whitelist maksimal 200 IP.');
        }

        if (!self::save($cfg)) {
            return redirect()->route('admin.guard')->with('rexzzy_error', 'Gagal menyimpan whitelist. Periksa izin ' . self::DIR);
        }

        return redirect()->route('admin.guard')->with('rexzzy_ok', 'Whitelist diperbarui.');
    }

    public function removeWhitelist(Request $request): RedirectResponse
    {
        $this->authorizeOwner($request);

        $ip = (string) $request->input('ip', '');
        $cfg = self::config();

        if (!in_array($ip, $cfg['whitelist'], true)) {
            return redirect()->route('admin.guard')->with('rexzzy_error', 'IP tidak ada di whitelist.');
        }

        $cfg['whitelist'] = array_values(array_diff($cfg['whitelist'], [$ip]));

        if (!self::save($cfg)) {
            return redirect()->route('admin.guard')->with('rexzzy_error', 'Gagal menyimpan whitelist. Periksa izin ' . self::DIR);
        }

        return redirect()->route('admin.guard')->with('rexzzy_ok', 'IP dihapus dari whitelist: ' . e($ip));
    }

    // ------------------------------------------------------------------
    // Aksi cepat (dari halaman Anti DDoS)
    // ------------------------------------------------------------------

    public function block(Request $request): RedirectResponse
    {
        $this->authorizeOwner($request);

        $ip = trim((string) $request->input('ip', ''));

        if (!self::validPublicIp($ip)) {
            return redirect()->back()->with('rexzzy_error', 'IP tidak valid atau bukan IP publik IPv4 (IP privat/loopback tidak bisa diblokir).');
        }

        if ($ip === (string) $request->ip()) {
            return redirect()->back()->with('rexzzy_error', 'Tidak bisa memblokir IP kamu sendiri.');
        }

        $cfg = self::config();
        if (in_array($ip, $cfg['whitelist'], true) || in_array($ip, self::nodeIps(), true)) {
            return redirect()->back()->with('rexzzy_error', 'IP ada di whitelist / merupakan IP node, tidak diblokir.');
        }

        if (self::state() === null) {
            return redirect()->back()->with('rexzzy_error', 'Layanan Guard tidak aktif (systemctl status rexzzy-guard).');
        }

        if (!self::queue('block ' . $ip)) {
            return redirect()->back()->with('rexzzy_error', 'Gagal mengirim perintah ke Guard. Periksa izin ' . self::DIR . '/queue.txt');
        }

        return redirect()->back()->with('rexzzy_ok', 'Perintah blokir ' . $ip . ' dikirim. Diterapkan dalam ±5 detik.');
    }

    public function unblock(Request $request): RedirectResponse
    {
        $this->authorizeOwner($request);

        $ip = trim((string) $request->input('ip', ''));

        if ($ip === 'all') {
            $line = 'unblockall';
        } elseif (self::validIp($ip)) {
            $line = 'unblock ' . $ip;
        } else {
            return redirect()->back()->with('rexzzy_error', 'IP tidak valid.');
        }

        if (!self::queue($line)) {
            return redirect()->back()->with('rexzzy_error', 'Gagal mengirim perintah ke Guard. Periksa izin ' . self::DIR . '/queue.txt');
        }

        return redirect()->back()->with('rexzzy_ok', $ip === 'all' ? 'Semua blokir dibuka. Diterapkan dalam ±5 detik.' : 'Blokir ' . $ip . ' dibuka. Diterapkan dalam ±5 detik.');
    }

    public function killSsh(Request $request): RedirectResponse
    {
        $this->authorizeOwner($request);

        $pid = (string) $request->input('pid', '');

        if (!ctype_digit($pid) || (int) $pid < 2) {
            return redirect()->back()->with('rexzzy_error', 'PID tidak valid.');
        }

        $state = self::state();
        if ($state === null) {
            return redirect()->back()->with('rexzzy_error', 'Layanan Guard tidak aktif (systemctl status rexzzy-guard).');
        }

        $found = false;
        if (isset($state['ssh']) && is_array($state['ssh'])) {
            foreach ($state['ssh'] as $s) {
                if (isset($s['pid']) && (string) $s['pid'] === $pid) {
                    $found = true;
                    break;
                }
            }
        }

        if (!$found) {
            return redirect()->back()->with('rexzzy_error', 'Sesi SSH dengan PID itu tidak ditemukan (mungkin sudah putus).');
        }

        if (!self::queue('killssh ' . $pid)) {
            return redirect()->back()->with('rexzzy_error', 'Gagal mengirim perintah ke Guard. Periksa izin ' . self::DIR . '/queue.txt');
        }

        return redirect()->back()->with('rexzzy_ok', 'Perintah Kill SSH untuk PID ' . $pid . ' dikirim.');
    }

    public function mapData(Request $request)
    {
        $this->authorizeOwner($request);
        $state = self::state();

        if ($state === null) {
            return response()->json(['active' => false]);
        }

        $list = [];
        foreach (array_slice($state['bans'] ?? [], 0, 60) as $b) {
            $list[$b['ip']] = ['kind' => 'ban', 'detail' => (string) $b['reason']];
        }
        foreach ($state['top'] ?? [] as $t) {
            if (!isset($list[$t['ip']])) {
                $list[$t['ip']] = [
                    'kind' => (!empty($t['sus']) && empty($t['wl'])) ? 'sus' : 'ok',
                    'detail' => $t['conns'] . ' TCP, ' . $t['syn'] . ' SYN, ' . $t['udp'] . ' UDP',
                ];
            }
        }

        $host = (string) parse_url((string) config('app.url'), PHP_URL_HOST);
        $serverIp = $host !== '' ? gethostbyname($host) : '';
        $geo = $this->locate(array_merge(array_keys($list), [$serverIp]));

        $points = [];
        $attackers = 0;
        foreach ($list as $ip => $row) {
            if ($row['kind'] !== 'ok') {
                $attackers++;
            }
            if (isset($geo[$ip])) {
                $points[] = array_merge(['ip' => $ip], $row, $geo[$ip]);
            }
        }

        return response()->json([
            'active' => true,
            'points' => $points,
            'attackers' => $attackers,
            'server' => $geo[$serverIp] ?? null,
        ]);
    }

    private function locate(array $ips): array
    {
        $out = [];
        $need = [];

        foreach (array_unique($ips) as $ip) {
            if (!self::validPublicIp($ip)) {
                continue;
            }
            $hit = Cache::get('rx_geo_' . $ip);
            if (is_array($hit)) {
                if ($hit) {
                    $out[$ip] = $hit;
                }
            } else {
                $need[] = $ip;
            }
        }

        if (!$need) {
            return $out;
        }

        try {
            $json = Http::timeout(6)->get('https://get.geojs.io/v1/ip/geo.json', ['ip' => implode(',', $need)])->json();
            $rows = isset($json['ip']) ? [$json] : (array) $json;

            foreach ($rows as $r) {
                if (!isset($r['ip'])) {
                    continue;
                }
                $geo = [];
                if (isset($r['latitude'], $r['longitude']) && is_numeric($r['latitude']) && is_numeric($r['longitude'])) {
                    $geo = ['lat' => (float) $r['latitude'], 'lon' => (float) $r['longitude'], 'country' => (string) ($r['country'] ?? '?')];
                    $out[$r['ip']] = $geo;
                }
                Cache::put('rx_geo_' . $r['ip'], $geo, 86400);
            }
        } catch (\Throwable $e) {
            // layanan lokasi tidak terjangkau: coba lagi di refresh berikutnya
        }

        return $out;
    }
}
RXGUARDCTRL

if php -l "${GUARD_CONTROLLER}.new" >/dev/null 2>&1; then
    mv -f "${GUARD_CONTROLLER}.new" "$GUARD_CONTROLLER"
else
    php -l "${GUARD_CONTROLLER}.new" || true
    rm -f "${GUARD_CONTROLLER}.new"
    echo "ERROR: Syntax controller Anti DDoS tidak valid."
    exit 1
fi

cat > "$GUARD_VIEW" <<'RXGUARDVIEW'
@extends('layouts.admin')

@section('title')
    Anti DDoS
@endsection

@section('content-header')
    <h1>Anti DDoS<small>CAPTCHA, proteksi berlapis, dan monitor serangan live.</small></h1>
    <ol class="breadcrumb">
        <li><a href="{{ route('admin.index') }}">Admin</a></li>
        <li class="active">Anti DDoS</li>
    </ol>
@endsection

@section('content')
<style>
    .rg-grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:10px;margin-bottom:16px;}
    .rg-tile{background:var(--rx-box,#161b26);color:var(--rx-text,#e5e7eb);border:1px solid var(--rx-border,#2a3242);border-radius:10px;padding:10px 12px;min-width:0;}
    .rg-tile span{display:block;font-size:11px;opacity:.7;}
    .rg-tile b{display:block;font-size:20px;line-height:1.35;overflow-wrap:anywhere;}
    .rg-h{margin:4px 0 8px;font-weight:700;font-size:15px;}
    .rg-banner{padding:14px 16px;border-radius:10px;margin-bottom:16px;color:#fff;font-weight:700;background:#6b7280;}
    .rg-banner.l0{background:#00875a;}.rg-banner.l1{background:#b45309;}.rg-banner.l2{background:#c81e3a;}
    .rg-banner small{display:block;color:#fff;font-weight:400;margin-top:2px;}
    .rg-charts{display:grid;grid-template-columns:repeat(auto-fit,minmax(280px,1fr));gap:10px;margin-bottom:16px;}
    .rg-charts canvas{display:block;width:100%;height:110px;}
    .rg-two{display:grid;grid-template-columns:repeat(auto-fit,minmax(320px,1fr));gap:0 16px;}
    .rg-two>.box{min-width:0;}
    .rg-scroll{max-height:340px;overflow:auto;}
    .rg-scroll td{overflow-wrap:anywhere;}
    .rg-switch{position:relative;width:64px;height:34px;padding:0;border:0;border-radius:34px;background:#9a9a9a;cursor:pointer;flex-shrink:0;}
    .rg-switch:before{content:"";position:absolute;top:3px;left:3px;width:28px;height:28px;border-radius:50%;background:#fff;transition:transform .25s;}
    .rg-switch.on{background:#4cd964;}.rg-switch.on:before{transform:translateX(30px);}
    .rg-flex{display:flex;justify-content:space-between;align-items:center;gap:16px;}
    /* tema dark: hanya berlaku di halaman Anti DDoS */
    html body .content-wrapper,html body .right-side{background:#0b0f17!important;color:#e5e7eb!important;}
    html body .content-header>h1,html body .content-header>h1>small,html body .rg-h,html body .rg-h small{color:#e5e7eb!important;}
    html body .content-header>.breadcrumb>li>a,html body .content-header>.breadcrumb>.active{color:#94a3b8!important;}
    html body .content-wrapper .content .box{background:#161b26!important;color:#e5e7eb!important;border-color:#2a3242!important;box-shadow:none!important;}
    html body .content-wrapper .content .box.box-primary{border-top-color:#3b82f6!important;}
    html body .content-wrapper .content .box-header,html body .content-wrapper .content .box-body,html body .content-wrapper .content .box-footer{background:#161b26!important;color:#e5e7eb!important;border-color:#2a3242!important;}
    html body .content-wrapper .content .box-header .box-title{color:#f3f4f6!important;}
    html body .content-wrapper .content hr{border-color:#2a3242!important;}
    html body .content-wrapper .content .text-muted{color:#94a3b8!important;}
    html body .content-wrapper .content .table,html body .content-wrapper .content .table>tbody>tr>td,html body .content-wrapper .content .table>tbody>tr>th{color:#e5e7eb!important;border-color:#2a3242!important;background:transparent!important;}
    html body .content-wrapper .content .table-hover>tbody>tr:hover{background:#1f2737!important;}
    html body .content-wrapper .content .form-control{background:#0f141e!important;color:#e5e7eb!important;border-color:#2a3242!important;}
    html body .content-wrapper .content .btn-default{background:#222a3a!important;color:#e5e7eb!important;border-color:#374151!important;}
    html body .content-wrapper .content .rg-switch{background:#4b5563!important;}html body .content-wrapper .content .rg-switch.on{background:#22c55e!important;}
    html body .content-wrapper .content .alert-success{background:#064e3b!important;border-color:#065f46!important;color:#d1fae5!important;}
    html body .content-wrapper .content .alert-danger{background:#7f1d1d!important;border-color:#991b1b!important;color:#fee2e2!important;}
    html body .content-wrapper .content .alert-warning{background:#78350f!important;border-color:#92400e!important;color:#fef3c7!important;}
</style>

@if(session('rexzzy_ok'))
    <div class="alert alert-success">{{ session('rexzzy_ok') }}</div>
@endif
@if(session('rexzzy_error'))
    <div class="alert alert-danger">{{ session('rexzzy_error') }}</div>
@endif

<div class="box box-primary">
    <div class="box-header with-border"><h3 class="box-title"><i class="fa fa-check-square-o"></i> CAPTCHA</h3></div>
    <div class="box-body">
        <form method="POST" action="{{ route('admin.guard.toggle') }}" class="rg-flex">
            {{ csrf_field() }}
            <input type="hidden" name="key" value="captcha">
            <input type="hidden" name="value" value="{{ !empty($cfg['captcha']) ? 'off' : 'on' }}">
            <div>
                <strong>{{ !empty($cfg['captcha']) ? 'AKTIF' : 'NONAKTIF' }}</strong>
                <div class="text-muted">Pengunjung wajib lolos verifikasi sebelum membuka panel, plus rate limit. White IP tetap diverifikasi tetapi tidak kena 429. API dan Wings tidak terpengaruh.</div>
            </div>
            <button type="submit" class="rg-switch {{ !empty($cfg['captcha']) ? 'on' : '' }}" aria-label="CAPTCHA"></button>
        </form>
        <hr>
        <form method="POST" action="{{ route('admin.guard.toggle') }}" class="rg-flex">
            {{ csrf_field() }}
            <input type="hidden" name="key" value="proxy">
            <input type="hidden" name="value" value="{{ !empty($cfg['proxy']) ? 'off' : 'on' }}">
            <div>
                <strong>Panel di belakang Cloudflare / proxy: {{ !empty($cfg['proxy']) ? 'YA' : 'TIDAK' }}</strong>
                <div class="text-muted">Pengaturan pendukung untuk CAPTCHA, bukan proteksi tambahan.</div>
            </div>
            <button type="submit" class="rg-switch {{ !empty($cfg['proxy']) ? 'on' : '' }}" aria-label="Mode proxy"></button>
        </form>
    </div>
</div>

<div class="box box-primary">
    <div class="box-header with-border"><h3 class="box-title"><i class="fa fa-shield"></i> Proteksi Server</h3></div>
    <div class="box-body">
        @foreach([
            'layer7' => ['Anti DDoS Layer 7', 'Rate limit HTTP/HTTPS di nginx + fail2ban.'],
            'layer4' => ['Anti DDoS Layer 4', 'Firewall TCP/UDP/ICMP + anti botnet.'],
            'antiproxy' => ['Anti Proxy', 'Blokir IP proxy/Tor yang terdaftar.'],
            'antikill' => ['Anti Kill SSH', 'Watchdog sshd + anti brute force.'],
        ] as $key => $info)
            <form method="POST" action="{{ route('admin.guard.toggle') }}" class="rg-flex">
                {{ csrf_field() }}
                <input type="hidden" name="key" value="{{ $key }}">
                <input type="hidden" name="value" value="{{ !empty($cfg[$key]) ? 'off' : 'on' }}">
                <div>
                    <strong>{{ $info[0] }}</strong> <span class="label label-default" id="mod-{{ $key }}">memuat</span>
                    <div class="text-muted">{{ $info[1] }}</div>
                </div>
                <button type="submit" class="rg-switch {{ !empty($cfg[$key]) ? 'on' : '' }}" aria-label="{{ $info[0] }}"></button>
            </form>
            @if(!$loop->last)<hr>@endif
        @endforeach
    </div>
</div>

<div class="rg-banner" id="rg-banner">Memuat data live...<small></small></div>
<div id="rg-warn"></div>

<h4 class="rg-h">Live sekarang</h4>
<div class="rg-grid" id="g-live"></div>
<div class="rg-charts" id="rg-charts"></div>
<h4 class="rg-h">Total diterima hari ini</h4>
<div class="rg-grid" id="g-today"></div>
<h4 class="rg-h">Total sejak monitor dipasang <small id="rg-since"></small></h4>
<div class="rg-grid" id="g-all"></div>
<h4 class="rg-h">HTTP (60 detik terakhir)</h4>
<div class="rg-grid" id="g-http"></div>
<h4 class="rg-h">Jaringan dan koneksi</h4>
<div class="rg-grid" id="g-net"></div>
<h4 class="rg-h">Kondisi VPS</h4>
<div class="rg-grid" id="g-sys"></div>

<link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.css">
<script src="https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.js"></script>
<style>
    #rx-map{height:360px;background:#0b1020;z-index:1;}
    #rx-map .leaflet-tile{filter:invert(1) hue-rotate(180deg) brightness(.9) contrast(.9);}
    .rx-line{stroke-dasharray:8 10;animation:rxdash 1s linear infinite;}
    @keyframes rxdash{to{stroke-dashoffset:-18;}}
</style>
<div class="box box-primary">
    <div class="box-header with-border">
        <h3 class="box-title"><i class="fa fa-globe"></i> Peta Serangan Live</h3>
    </div>
    <div class="box-body no-padding"><div id="rx-map"></div></div>
    <div class="box-footer">
        <span id="rx-map-info">Memuat data...</span><br>
        <span class="text-muted small">Merah: diblokir. Oranye: mencurigakan. Hijau: koneksi biasa. Lokasi IP bersifat perkiraan (layanan geojs.io).</span>
    </div>
</div>
<script>
document.addEventListener('DOMContentLoaded', function () {
    var info = document.getElementById('rx-map-info');
    if (!window.L) { info.textContent = 'Library peta gagal dimuat.'; return; }
    var map = L.map('rx-map', {worldCopyJump: true, scrollWheelZoom: false}).setView([5, 110], 2);
    L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', {maxZoom: 8, attribution: '&copy; OpenStreetMap'}).addTo(map);
    var layer = L.layerGroup().addTo(map);
    var colors = {ban: '#ff3b5c', sus: '#ffa726', ok: '#2ee6a6'};
    function tip(p) {
        var d = document.createElement('div');
        d.textContent = p.ip + ' | ' + p.country + ' | ' + p.detail;
        return d;
    }
    function load() {
        fetch('{{ route('admin.guard.map') }}', {credentials: 'same-origin', headers: {'Accept': 'application/json'}})
            .then(function (r) { if (!r.ok) throw new Error(r.status); return r.json(); })
            .then(function (d) {
                layer.clearLayers();
                if (!d.active) { info.textContent = 'Layanan Guard tidak aktif.'; return; }
                d.points.forEach(function (p) {
                    var c = colors[p.kind];
                    L.circleMarker([p.lat, p.lon], {radius: p.kind === 'ok' ? 4 : 7, color: c, fillOpacity: .8}).bindPopup(tip(p)).addTo(layer);
                    if (d.server && p.kind !== 'ok') {
                        L.polyline([[p.lat, p.lon], [d.server.lat, d.server.lon]], {color: c, weight: 2, className: 'rx-line'}).addTo(layer);
                    }
                });
                if (d.server) L.circleMarker([d.server.lat, d.server.lon], {radius: 9, color: '#38bdf8', fillOpacity: 1}).bindPopup('Server panel').addTo(layer);
                info.textContent = d.attackers + ' IP penyerang/mencurigakan, ' + d.points.length + ' titik terpetakan.';
            })
            .catch(function () { info.textContent = 'Gagal mengambil data peta.'; });
    }
    load();
    setInterval(function () { if (!document.hidden) load(); }, 10000);
});
</script>

<div id="rg-tables" class="rg-two"></div>

<div class="box box-primary">
    <div class="box-header with-border"><h3 class="box-title"><i class="fa fa-check-circle"></i> Whitelist IP</h3></div>
    <div class="box-body">
        <form method="POST" action="{{ route('admin.guard.whitelist.add') }}">
            {{ csrf_field() }}
            <div class="input-group">
                <input type="text" name="ips" class="form-control" placeholder="1.2.3.4 atau 1.2.3.4,5.6.7.8" autocomplete="off">
                <span class="input-group-btn"><button type="submit" class="btn btn-primary">Tambahkan</button></span>
            </div>
        </form>
        <p class="text-muted" style="margin-top:8px;">IP kamu: {{ $myIp }}</p>
        @foreach($cfg['whitelist'] as $wip)
            <form method="POST" action="{{ route('admin.guard.whitelist.remove') }}" style="display:inline-block;margin:0 6px 6px 0;">
                {{ csrf_field() }}
                <input type="hidden" name="ip" value="{{ $wip }}">
                <button type="submit" class="btn btn-xs btn-default" title="Hapus dari whitelist">{{ $wip }} <i class="fa fa-times"></i></button>
            </form>
        @endforeach
    </div>
</div>

<form method="POST" id="rg-act" style="display:none;">
    {{ csrf_field() }}
    <input type="hidden" name="ip"><input type="hidden" name="pid">
</form>

<script>
(function () {
    var URLS = {
        live: "{{ route('admin.guard.live') }}",
        block: "{{ route('admin.guard.block') }}",
        unblock: "{{ route('admin.guard.unblock') }}",
        kill: "{{ route('admin.guard.kill') }}"
    };
    var $id = function (i) { return document.getElementById(i); };
    // Semua data dari log ditulis lewat textContent (aman dari XSS)
    function el(tag, cls, text) {
        var n = document.createElement(tag);
        if (cls) n.className = cls;
        if (text !== undefined) n.textContent = text;
        return n;
    }
    function num(v) { return Number(v || 0).toLocaleString('id-ID'); }
    function size(v) {
        var u = ['B', 'KB', 'MB', 'GB', 'TB'], i = 0; v = Number(v || 0);
        while (v >= 1024 && i < 4) { v /= 1024; i++; }
        return v.toFixed(i ? 1 : 0) + ' ' + u[i];
    }
    function when(t) { return new Date(t * 1000).toLocaleString('id-ID', {day: '2-digit', month: 'short', hour: '2-digit', minute: '2-digit', second: '2-digit'}); }
    function tiles(id, rows) {
        var box = $id(id); box.textContent = '';
        rows.forEach(function (r) {
            var t = el('div', 'rg-tile'); t.appendChild(el('span', '', r[0])); t.appendChild(el('b', '', r[1])); box.appendChild(t);
        });
    }

    var CHARTS = [['rps', 'Request HTTP / detik', '#3b82f6'], ['pps', 'Paket masuk / detik', '#8b5cf6'],
                  ['mbps', 'Bandwidth masuk (Mbit/s)', '#10b981'], ['tx_mbps', 'Bandwidth keluar (Mbit/s)', '#14b8a6'],
                  ['udp', 'Datagram UDP / detik', '#f59e0b'], ['syn', 'Half-open (SYN)', '#ef4444']];
    CHARTS.forEach(function (c) {
        var t = el('div', 'rg-tile'); t.appendChild(el('span', '', c[1]));
        var cv = el('canvas'); cv.id = 'c-' + c[0]; t.appendChild(cv); $id('rg-charts').appendChild(t);
    });
    function draw(key, color, hist) {
        var cv = $id('c-' + key), dpr = window.devicePixelRatio || 1, w = cv.clientWidth, h = cv.clientHeight;
        cv.width = w * dpr; cv.height = h * dpr;
        var g = cv.getContext('2d'); g.scale(dpr, dpr);
        var vals = hist.map(function (p) { return p[key] || 0; }), max = Math.max.apply(null, vals.concat([1]));
        var x = function (i) { return w - (vals.length - 1 - i) * (w / 149); };
        var y = function (v) { return h - 2 - (v / max) * (h - 18); };
        g.strokeStyle = color; g.lineWidth = 2; g.beginPath();
        vals.forEach(function (v, i) { if (i) g.lineTo(x(i), y(v)); else g.moveTo(x(i), y(v)); });
        g.stroke();
        g.fillStyle = getComputedStyle(cv).color; g.font = '11px sans-serif';
        g.fillText('maks ' + num(max) + '  |  kini ' + num(vals[vals.length - 1]), 0, 11);
    }

    var boxes = {};
    function table(id, title, heads, rows) {
        if (!boxes[id]) {
            var b = el('div', 'box box-primary'), hd = el('div', 'box-header with-border');
            hd.appendChild(el('h3', 'box-title', title)); b.appendChild(hd);
            var body = el('div', 'box-body no-padding table-responsive rg-scroll'); b.appendChild(body);
            $id('rg-tables').appendChild(b); boxes[id] = body;
        }
        var wrap = boxes[id], top = wrap.scrollTop;
        wrap.textContent = '';
        if (!rows.length) { var p = el('p', 'text-muted', 'Belum ada data.'); p.style.padding = '10px 15px'; wrap.appendChild(p); return; }
        var t = el('table', 'table table-hover'), tr = el('tr');
        heads.forEach(function (h) { tr.appendChild(el('th', '', h)); }); t.appendChild(tr);
        rows.forEach(function (r) {
            var line = el('tr');
            r.forEach(function (c) {
                var td = el('td');
                if (c instanceof Node) td.appendChild(c); else td.textContent = c;
                line.appendChild(td);
            });
            t.appendChild(line);
        });
        wrap.appendChild(t); wrap.scrollTop = top;
    }
    function button(text, cls, url, field, value, ask) {
        var b = el('button', 'btn btn-xs ' + cls, text); b.type = 'button';
        b.onclick = function () {
            if (ask && !window.confirm(ask)) return;
            var f = $id('rg-act'); f.action = url; f.elements.ip.value = ''; f.elements.pid.value = ''; f.elements[field].value = value; f.submit();
        };
        return b;
    }
    function label(text, kind) { return el('span', 'label label-' + kind, text); }

    function banner(level, title, sub) {
        var b = $id('rg-banner'); b.className = 'rg-banner ' + (level === null ? '' : 'l' + level);
        b.textContent = title; b.appendChild(el('small', '', sub));
    }
    function warn(list) {
        var w = $id('rg-warn'); w.textContent = '';
        list.forEach(function (m) { w.appendChild(el('div', 'alert alert-warning', m)); });
    }

    function modules(list) {
        ['layer7', 'layer4', 'antiproxy', 'antikill'].forEach(function (k) {
            var n = $id('mod-' + k), m = (list || {})[k];
            if (!n) return;
            var v = !m ? ['tidak diketahui', 'default'] : m.busy ? ['memproses...', 'warning']
                : m.error ? ['gagal', 'danger'] : m.installed ? ['aktif', 'success'] : ['nonaktif', 'default'];
            n.textContent = v[0]; n.className = 'label label-' + v[1];
            n.title = (m && m.error) || '';
        });
    }

    function render(s) {
        modules(s.modules);
        var r = s.rates, h = s.http, m = h.minute, day = s.totals.today, all = s.totals.all, n = s.net, sys = s.system, st = s.states;
        var lv = s.attack.level;
        var ly = (s.attack.layers || []).join(' + ');
        banner(lv, ['NORMAL', 'WASPADA: trafik tinggi' + (ly ? ' di ' + ly : ''), 'SEDANG DISERANG MENGGUNAKAN: ' + ly][lv],
            (s.attack.reasons.join(' • ') || 'Tidak ada ambang serangan yang terlewati.') + ' (update ' + when(s.ts) + ')');
        var notes = (s.errors || []).slice();
        if (!h.log) notes.push('Log akses nginx belum ditemukan, jadi angka HTTP masih nol. Jalankan ulang pr17.sh atau cek konfigurasi nginx.');
        warn(notes);

        tiles('g-live', [['Request/detik', num(r.rps)], ['Puncak request/detik (5 mnt)', num(s.peak.rps)], ['Paket masuk/detik', num(r.pps)],
            ['Puncak paket/detik', num(s.peak.pps)], ['Masuk (Mbit/s)', num(r.mbps)], ['Puncak masuk (Mbit/s)', num(s.peak.mbps)],
            ['Keluar (Mbit/s)', num(r.tx_mbps)], ['Paket keluar/detik', num(r.tx_pps)], ['Segmen TCP/detik', num(r.tcp_ps)],
            ['Koneksi TCP baru/detik', num(r.tcp_new_ps)], ['UDP diterima/detik', num(r.udp_ps)], ['ICMP/detik', num(r.icmp_ps)],
            ['Paket dibuang kartu jaringan/detik', num(r.drop_ps)], ['IP unik terhubung', num(s.total.ips)]]);
        CHARTS.forEach(function (c) { draw(c[0], c[2], s.history); });

        function totals(id, t) {
            tiles(id, [['Total request diterima', num(t.req)], ['HTTP diterima', num(t.http)], ['HTTPS diterima', num(t.https)],
                ['Data HTTP terkirim', size(t.bytes)], ['Halaman captcha diakses', num(t.challenge)], ['Kena rate limit (429)', num(t.s429)],
                ['Ditolak (403)', num(t.s403)], ['Error server (5xx)', num(t.s5xx)], ['Data masuk', size(t.rx_bytes)],
                ['Paket diterima', num(t.rx_pkts)], ['Koneksi TCP diterima', num(t.tcp_new)], ['UDP diterima', num(t.udp_in)],
                ['ICMP diterima', num(t.icmp_in)], ['Kejadian serangan', num(t.attacks)]]);
        }
        totals('g-today', day); totals('g-all', all);
        $id('rg-since').textContent = '(' + when(s.totals.since) + ')';

        tiles('g-http', [['Request', num(m.req)], ['HTTP', num(m.http)], ['HTTPS', num(m.https)], ['Sukses 2xx', num(m.s2xx)],
            ['Redirect 3xx', num(m.s3xx)], ['Error klien 4xx', num(m.s4xx)], ['Error server 5xx', num(m.s5xx)],
            ['429', num(m.s429)], ['403', num(m.s403)], ['Captcha', num(m.challenge)], ['Data terkirim', size(m.bytes)]]);
        tiles('g-net', [['Established', num(st.established)], ['SYN_RECV', num(st.syn_recv)], ['SYN_SENT', num(st.syn_sent)],
            ['TIME_WAIT', num(st.time_wait)], ['CLOSE_WAIT', num(st.close_wait)], ['Port listen', num(st.listen)],
            ['Flow UDP', num(s.total.udp)], ['Conntrack', num(sys.ct) + ' / ' + num(sys.ct_max)], ['SYN cookies (sejak boot)', num(n.syncookies)],
            ['Listen drop (sejak boot)', num(n.listen_drop)], ['Error TCP', num(n.tcp_err)], ['Error UDP', num(n.udp_err)],
            ['UDP ke port tertutup', num(n.udp_noport)], ['IP terblokir', num(s.bans.length)],
            ['Paket diblokir', num(s.dropped.pkts)], ['Data diblokir', size(s.dropped.bytes)]]);
        var up = sys.uptime;
        tiles('g-sys', [['CPU', sys.cpu + '%'], ['RAM', sys.ram + '%'], ['Disk', sys.disk + '%'], ['Load 1/5/15', sys.load.join(' / ')],
            ['Uptime', Math.floor(up / 86400) + 'h ' + Math.floor(up % 86400 / 3600) + 'j ' + Math.floor(up % 3600 / 60) + 'm'],
            ['CAPTCHA terpasang', s.captcha.installed ? 'Ya' : 'Tidak']]);

        table('top', 'IP teraktif', ['IP', 'Req/mnt', 'TCP', 'SYN', 'UDP', 'Status', ''], s.top.map(function (p) {
            return [p.ip, num(p.rpm), p.conns, p.syn, p.udp,
                p.wl ? label('whitelist', 'default') : p.sus ? label('mencurigakan', 'danger') : label('normal', 'success'),
                (p.public && !p.wl && p.ip.indexOf(':') < 0) ? button('Blokir', 'btn-danger', URLS.block, 'ip', p.ip, 'Blokir IP ' + p.ip + '?') : ''];
        }));
        table('recent', 'Request live terbaru', ['Waktu', 'IP', 'Metode', 'URL', 'Kode'], h.recent.map(function (q) {
            return [new Date(q.t * 1000).toLocaleTimeString('id-ID'), q.ip, q.sc.toUpperCase() + ' ' + q.m, q.p, q.s];
        }));
        table('events', 'Riwayat serangan', ['Mulai', 'Selesai', 'Layer', 'Puncak', 'IP teratas', 'Pemicu'], s.events.map(function (e) {
            var layers = [];
            if (/request HTTP/.test(e.reason)) layers.push('LAYER 7');
            if (/paket|SYN|UDP|Mbit/.test(e.reason)) layers.push('LAYER 4');
            return [when(e.start), e.end ? when(e.end) : label('berlangsung', 'danger'), layers.join(' + '),
                num(e.peak_rps) + ' req/s, ' + num(e.peak_pps) + ' pps, ' + num(e.peak_mbps) + ' Mbit/s', e.top_ip, e.reason];
        }));
        var bans = s.bans.map(function (b) { return [b.ip, b.reason, button('Buka', 'btn-default', URLS.unblock, 'ip', b.ip)]; });
        if (bans.length) bans.push(['', '', button('Buka semua', 'btn-default', URLS.unblock, 'ip', 'all', 'Buka semua blokir?')]);
        table('bans', 'IP terblokir', ['IP', 'Alasan', ''], bans);
        table('path', 'URL paling sering (60 dtk)', ['URL', 'Hit'], h.path);
        table('ua', 'User agent teratas (60 dtk)', ['User agent', 'Hit'], h.ua);
        table('status', 'Kode status (60 dtk)', ['Kode', 'Hit'], h.status);
        table('method', 'Metode HTTP (60 dtk)', ['Metode', 'Hit'], h.method);
        table('ssh', 'Sesi SSH aktif', ['User', 'IP', 'Sejak', ''], s.ssh.map(function (x) {
            return [x.user, x.ip, x.since, button('Putus', 'btn-danger', URLS.kill, 'pid', x.pid, 'Putus sesi SSH ' + x.user + '?')];
        }));
        table('fail', 'Login SSH gagal (10 mnt)', ['IP', 'Jumlah'], s.ssh_fail.map(function (x) { return [x.ip, x.count]; }));
        table('svc', 'Status layanan (hanya pantau)', ['Layanan', 'Status'], s.services.map(function (x) {
            return [x.name, x.active ? label('berjalan', 'success') : label('mati', 'danger')];
        }));
    }

    function load() {
        if (document.hidden) { setTimeout(load, 2000); return; }
        fetch(URLS.live, {credentials: 'same-origin', cache: 'no-store', headers: {'Accept': 'application/json'}})
            .then(function (r) { if (!r.ok) throw new Error('HTTP ' + r.status); return r.json(); })
            .then(function (d) {
                if (!d.active) { modules(null); banner(null, 'Layanan Guard tidak aktif', 'Cek di VPS: systemctl status rexzzy-guard'); return; }
                render(d.state);
            })
            .catch(function (e) { banner(null, 'Gagal mengambil data live', e.message); })
            .then(function () { setTimeout(load, 2000); });
    }
    document.addEventListener('DOMContentLoaded', load);
})();
</script>
@endsection
RXGUARDVIEW

# ---------- 1c4. Daemon Guard (root): CAPTCHA, Layer 7, Layer 4, Anti Proxy, Anti Kill SSH, monitor ----------
echo "🛡️ Memasang layanan Guard (CAPTCHA + monitor)..."

# bersihkan sisa Anti Kill versi lama
if compgen -G "/etc/systemd/system/*.service.d/rexzzy-antikill.conf" >/dev/null; then
    rm -f /etc/systemd/system/*.service.d/rexzzy-antikill.conf
    systemctl daemon-reload || true
fi

GUARD_OK=1

if ! command -v systemctl >/dev/null 2>&1; then
    echo "PERINGATAN: systemd tidak ditemukan, layanan Guard tidak dipasang."
    GUARD_OK=0
fi

if [[ "$GUARD_OK" -eq 1 ]] && ! command -v iptables >/dev/null 2>&1; then
    echo "iptables belum ada, mencoba memasang..."
    apt-get install -y iptables >/dev/null 2>&1 || echo "PERINGATAN: gagal memasang iptables, fitur firewall Anti DDoS tidak akan jalan."
fi

mkdir -p "$GUARD_DIR"
chown root:root "$GUARD_DIR"
chmod 755 "$GUARD_DIR"

if [[ ! -f "$GUARD_DIR/config.json" ]]; then
    printf '{"proxy":false,"captcha":false,"whitelist":[],"node_ips":[]}' > "$GUARD_DIR/config.json"
fi
if [[ ! -f "$GUARD_DIR/queue.txt" ]]; then
    : > "$GUARD_DIR/queue.txt"
fi
chown "$OWNER" "$GUARD_DIR/config.json" "$GUARD_DIR/queue.txt"
chmod 664 "$GUARD_DIR/config.json" "$GUARD_DIR/queue.txt"

# captcha.sh dipasang/dilepas oleh Guard (root) saat tombol CAPTCHA diaktifkan / dinonaktifkan
SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || true)"
mkdir -p "$CAPTCHA_DIR"
chown root:root "$CAPTCHA_DIR"
chmod 755 "$CAPTCHA_DIR"
if [[ -n "$SELF_DIR" && -f "$SELF_DIR/captcha.sh" ]]; then
    install -m 755 -o root -g root "$SELF_DIR/captcha.sh" "$CAPTCHA_DIR/captcha.sh"
    echo "✅ captcha.sh dipasang ke $CAPTCHA_DIR/captcha.sh"
elif [[ -f "$CAPTCHA_DIR/captcha.sh" ]]; then
    echo "ℹ️ captcha.sh tidak ada di folder script, memakai salinan lama di $CAPTCHA_DIR"
else
    echo "PERINGATAN: captcha.sh tidak ditemukan di folder pr17.sh. Tombol CAPTCHA belum bisa dipakai."
    echo "            Taruh captcha.sh satu folder dengan pr17.sh lalu jalankan ulang pr17.sh."
fi
# ---------- modul proteksi (isi script asli, dipasang/dilepas lewat tombol di panel) ----------

# ===== Layer 7.sh =====
cat > "$CAPTCHA_DIR/layer7.sh" <<'RXMOD_LAYER7'
#!/usr/bin/env bash
# LAYER 7 ANTI DDoS (HTTP/HTTPS) v2 - nginx + fail2ban untuk panel Pterodactyl
# Pakai: bash "Layer 7.sh" [install|uninstall|status]
# Perubahan nginx diuji dengan nginx -t dan dikembalikan otomatis jika gagal.
set -Eeuo pipefail

# ---------- pengaturan ----------
WHITELIST="${WHITELIST:-114.10.134.224 68.183.228.145 168.144.129.131}"  # IP Wings/admin: tidak dibatasi & tidak di-ban
BEHIND_CLOUDFLARE="${BEHIND_CLOUDFLARE:-0}"   # 1 = panel di belakang Cloudflare (ambil IP asli dari CF-Connecting-IP)
CF_ORIGIN_LOCK="${CF_ORIGIN_LOCK:-0}"         # 1 = (butuh BEHIND_CLOUDFLARE=1) tolak akses langsung ke IP server selain Cloudflare/whitelist
RATE_GENERAL="${RATE_GENERAL:-20}"            # request/detik per IP (semua URL)
BURST_GENERAL="${BURST_GENERAL:-100}"
RATE_LOGIN="${RATE_LOGIN:-30}"                # request/menit per IP ke /auth/
RATE_API="${RATE_API:-20}"                    # request/detik per IP ke /api/ (selain /api/remote)
RATE_REMOTE="${RATE_REMOTE:-100}"             # request/detik per IP ke /api/remote (Wings)
CONN_PER_IP="${CONN_PER_IP:-50}"              # koneksi/stream bersamaan per IP
HARDEN_SYSCTL="${HARDEN_SYSCTL:-1}"           # 1 = aktifkan SYN cookies dkk (anti SYN flood)

[[ "$EUID" -eq 0 ]] || { echo "Jalankan sebagai root."; exit 1; }
command -v nginx >/dev/null || { echo "ERROR: nginx belum terpasang."; exit 1; }
command -v python3 >/dev/null || { echo "ERROR: python3 belum terpasang."; exit 1; }

for v in RATE_GENERAL BURST_GENERAL RATE_LOGIN RATE_API RATE_REMOTE CONN_PER_IP; do
    [[ "${!v}" =~ ^[1-9][0-9]*$ ]] || { echo "ERROR: $v harus berupa angka > 0 (nilai: ${!v})."; exit 2; }
done

ACTION="${1:-install}"
case "$ACTION" in
    status)
        echo "== Limit nginx terakhir =="
        grep -hE "limiting (requests|connections)" /var/log/nginx/*error.log 2>/dev/null | tail -n 20 || true
        for j in layer7-limit layer7-bad recidive; do
            echo "== fail2ban: $j =="; fail2ban-client status "$j" 2>/dev/null || echo "(tidak aktif)"
        done
        exit 0 ;;
    install|uninstall) ;;
    *) echo "Pakai: $0 [install|uninstall|status]"; exit 2 ;;
esac

export ACTION WHITELIST BEHIND_CLOUDFLARE CF_ORIGIN_LOCK RATE_GENERAL BURST_GENERAL RATE_LOGIN RATE_API RATE_REMOTE CONN_PER_IP
export NGINX_DIR="${NGINX_DIR:-/etc/nginx}" SITE_MATCH="${SITE_MATCH:-pterodactyl/public}"

python3 - <<'PY'
import glob, ipaddress, os, re, subprocess, sys, time, urllib.request

E = os.environ
root = E["NGINX_DIR"]
conf = root + "/conf.d/layer7-guard.conf"
snippet = root + "/layer7-guard.snippet"
include = "include %s;" % snippet
old_conf = root + "/conf.d/http2-rapid-reset.conf"

# peringatan versi nginx (HTTP/2 Rapid Reset diperbaiki di 1.25.3, CONTINUATION flood di 1.25.5)
try:
    ver = subprocess.run(["nginx", "-v"], capture_output=True, text=True).stderr
    m = re.search(r"nginx/(\d+)\.(\d+)\.(\d+)", ver)
    if m and tuple(int(x) for x in m.groups()) < (1, 25, 5):
        print("PERINGATAN: nginx %s.%s.%s rentan celah HTTP/2 (Rapid Reset/CONTINUATION). Update ke >= 1.25.5." % m.groups())
except Exception:
    pass

sites = set()
for p in glob.glob(root + "/sites-enabled/*") + glob.glob(root + "/conf.d/*.conf"):
    r = os.path.realpath(p)
    if r in (conf, old_conf) or not os.path.isfile(r):
        continue
    t = open(r, errors="ignore").read()
    if E["SITE_MATCH"] in t or include in t:
        sites.add(r)
if not sites:
    sys.exit("ERROR: konfigurasi nginx panel tidak ditemukan (atur SITE_MATCH).")

# semua file yang akan disentuh dicadangkan dulu
everything = set(sites)
for p in glob.glob(root + "/**/*.conf", recursive=True) + glob.glob(root + "/sites-available/*"):
    if os.path.isfile(p):
        everything.add(os.path.realpath(p))
everything.update([conf, snippet, old_conf])
before = {p: (open(p, errors="surrogateescape").read() if os.path.isfile(p) else None) for p in everything}

def write(p, t):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w", errors="surrogateescape") as f:
        f.write(t)

def restore():
    for p, t in before.items():
        if t is None:
            if os.path.exists(p):
                os.remove(p)
        else:
            write(p, t)

backup = "/root/layer7-backup-%d" % time.time() if root == "/etc/nginx" else root + "/.backup"
os.makedirs(backup, mode=0o700, exist_ok=True)
os.chmod(backup, 0o700)
for p, t in before.items():
    if t is not None:
        with open(os.path.join(backup, p.strip("/").replace("/", "_")), "w", errors="surrogateescape") as f:
            f.write(t)

def cf_networks():
    nets = []
    for v in ("v4", "v6"):
        req = urllib.request.Request("https://www.cloudflare.com/ips-" + v, headers={"User-Agent": "layer7"})
        for net in urllib.request.urlopen(req, timeout=15).read().decode().split():
            nets.append(str(ipaddress.ip_network(net)))
    if len(nets) < 10:
        raise RuntimeError("daftar IP Cloudflare tidak lengkap")
    return nets

def build():
    # 1. batalkan sisipan sed dari script lama (membatasi upload panel jadi 1 MB)
    OLD = ["http2_max_concurrent_streams 32;", "limit_req zone=http2_limit burst=40 nodelay;", "limit_conn http2_conn 20;",
           "keepalive_timeout 15s;", "client_header_timeout 10s;", "client_body_timeout 10s;", "send_timeout 10s;",
           "client_max_body_size 1M;", "large_client_header_buffers 4 8k;"]
    if os.path.exists(old_conf):
        for p, t in before.items():
            if t is None or p == old_conf or "limit_req zone=http2_limit" not in t:
                continue
            lines = [l for l in t.split("\n") if l.strip() not in OLD]
            new = "\n".join(lines)
            if p in sites and "client_max_body_size" not in new:
                new = re.sub(r"(?m)^([ \t]*root[ \t][^\n]*pterodactyl/public;)", r"\1\n    client_max_body_size 100m;", new)
            write(p, new)
        os.remove(old_conf)
        print("Pengaturan nginx dari script lama dibersihkan.")

    # 2. lepas pemasangan sebelumnya (agar aman dijalankan berulang)
    for p in sites:
        t = open(p, errors="surrogateescape").read()
        write(p, re.sub(r"(?m)^[ \t]*%s[ \t]*\n" % re.escape(include), "", t))
    for p in (conf, snippet):
        if os.path.exists(p):
            os.remove(p)

    if E["ACTION"] != "install":
        return

    # whitelist: normalisasi + buang duplikat (duplikat membuat geo{} error)
    white = []
    for ip in E["WHITELIST"].split():
        n = str(ipaddress.ip_network(ip, strict=False))
        if n not in white and n not in ("127.0.0.1/32", "::1/128"):
            white.append(n)

    cf = E["BEHIND_CLOUDFLARE"] == "1"
    lock = cf and E["CF_ORIGIN_LOCK"] == "1"
    nets = cf_networks() if cf else []
    out = ["# dibuat oleh Layer 7.sh"]

    if cf:
        others = "".join(open(p, errors="ignore").read() for p in everything if os.path.isfile(p))
        if "real_ip_header" in others:
            print("real_ip sudah diatur di nginx, tidak ditambahkan lagi.")
        else:
            out += ["set_real_ip_from %s;" % n for n in nets]
            out.append("real_ip_header CF-Connecting-IP;")

    out.append("geo $l7_white {\n    default 0;\n    127.0.0.1/32 1;\n    ::1/128 1;\n%s}" % "".join("    %s 1;\n" % i for i in white))
    if lock:
        # hanya Cloudflare + whitelist yang boleh menyentuh origin (cegah bypass langsung ke IP server)
        out.append("geo $realip_remote_addr $l7_origin_ok {\n    default 0;\n    127.0.0.1/32 1;\n    ::1/128 1;\n%s}"
                   % "".join("    %s 1;\n" % i for i in white + nets))

    out.append("""# IPv6: kelompokkan per /64 supaya penyerang tidak bisa berganti alamat untuk lolos dari limit
map $remote_addr $l7_ip {
    default $remote_addr;
    "~^(?<l7_p1>[0-9a-f]{1,4}:[0-9a-f]{1,4}:[0-9a-f]{1,4}:[0-9a-f]{1,4}):" $l7_p1;
    "~^(?<l7_p2>[0-9a-f]{1,4}(:[0-9a-f]{1,4}){0,2})::" "${l7_p2}::";
}
map $l7_white $l7_key { 0 $l7_ip; 1 ""; }
# /api/remote dipakai Wings: zona sendiri dengan batas longgar (bukan bebas total)
map $uri $l7_general { default $l7_key; "~^/api/remote(/|$)" ""; }
map $uri $l7_remote { default ""; "~^/api/remote(/|$)" $l7_key; }
map $uri $l7_login { default ""; "~^/auth(/|$)" $l7_key; }
map $uri $l7_api { default ""; "~^/api/remote(/|$)" ""; "~^/api(/|$)" $l7_key; }
map $request_method $l7_bad_method { default 1; ~^(GET|HEAD|POST|PUT|PATCH|DELETE|OPTIONS)$ 0; }
map $http_user_agent $l7_bad_ua {
    default 0;
    ~*(sqlmap|nikto|nmap|masscan|zgrab|nuclei|dirbuster|gobuster|ffuf|wpscan|acunetix|nessus|openvas|slowhttptest|slowloris|goldeneye|mhddos|hulk|apachebench|siege|bombardier|httperf|torshammer|pyloris|wrk/) 1;
}
# $uri = path saja (tanpa query), jadi nama file di File Manager panel tidak ikut terkena
map $uri $l7_bad_path {
    default 0;
    ~*/\\.(env|git|svn|hg|aws|ssh|ds_store)(/|$) 1;
    ~*/(wp-login\\.php|wp-admin|wp-content|wp-includes|xmlrpc\\.php|phpmyadmin|phpunit|eval-stdin\\.php|cgi-bin|boaform|HNAP1|actuator)(/|$) 1;
}
map "$l7_bad_method$l7_bad_ua$l7_bad_path" $l7_bad_flag { "000" 0; default 1; }
# permintaan scanner/bot: dibatasi sangat ketat, kelebihannya tercatat di error.log -> fail2ban ban 24 jam
map $l7_bad_flag $l7_bad_key { 0 ""; default $l7_key; }""")

    out.append("limit_req_zone $l7_general zone=l7_general:32m rate=%dr/s;" % int(E["RATE_GENERAL"]))
    out.append("limit_req_zone $l7_login zone=l7_login:10m rate=%dr/m;" % int(E["RATE_LOGIN"]))
    out.append("limit_req_zone $l7_api zone=l7_api:16m rate=%dr/s;" % int(E["RATE_API"]))
    out.append("limit_req_zone $l7_remote zone=l7_remote:10m rate=%dr/s;" % int(E["RATE_REMOTE"]))
    out.append("limit_req_zone $l7_bad_key zone=l7_bad:10m rate=1r/m;")
    out.append("limit_conn_zone $l7_general zone=l7_conn:16m;")
    write(conf, "\n".join(out) + "\n")

    snip = []
    if lock:
        snip.append("if ($l7_origin_ok = 0) { return 444; }")
    snip += [
        "limit_req zone=l7_general burst=%d nodelay;" % int(E["BURST_GENERAL"]),
        "limit_req zone=l7_login burst=20 nodelay;",
        "limit_req zone=l7_api burst=60 nodelay;",
        "limit_req zone=l7_remote burst=200 nodelay;",
        "limit_conn l7_conn %d;" % int(E["CONN_PER_IP"]),
        "limit_req_status 429;",
        "limit_conn_status 429;",
        "client_header_timeout 10s;",      # slowloris (header)
        "client_body_timeout 20s;",        # slow POST (body)
        "send_timeout 30s;",               # slow read
        "keepalive_timeout 20s;",
        "keepalive_requests 500;",         # batasi penyalahgunaan HTTP/2 (rapid reset)
        "http2_max_concurrent_streams 64;",
        "reset_timedout_connection on;",
        "server_tokens off;",
        "if ($l7_bad_flag) { return 418; }",
        "error_page 418 = @l7_bad;",
        "location @l7_bad { root /var/empty; limit_req zone=l7_bad burst=4 nodelay; }",
    ]
    # buang directive yang sudah ada di file panel agar tidak "duplicate"
    used = "".join(open(p, errors="ignore").read() for p in sites)
    keep = ("limit_req zone", "limit_conn l7", "if ", "error_page", "location ")
    snip = [l for l in snip if l.startswith(keep)
            or not re.search(r"(?m)^[ \t]*%s[ \t]" % re.escape(l.split()[0]), used)]
    write(snippet, "\n".join(snip) + "\n")

    for p in sites:
        t = open(p, errors="surrogateescape").read()
        t, n = re.subn(r"(?m)^([ \t]*server[ \t]*\{)[ \t]*(#[^\n]*)?$", lambda m: m.group(1) + "\n    " + include, t)
        if not n:
            raise RuntimeError("blok server tidak ditemukan di " + p)
        write(p, t)

try:
    build()
    test = subprocess.run(["nginx", "-t"], capture_output=True, text=True)
    if test.returncode != 0:
        raise RuntimeError("nginx -t gagal:\n" + test.stderr)
    rl = subprocess.run(["systemctl", "reload", "nginx"], capture_output=True, text=True)
    if rl.returncode != 0:
        raise RuntimeError("reload nginx gagal:\n" + rl.stderr)
except BaseException as e:
    restore()
    subprocess.run(["nginx", "-t"], capture_output=True)
    sys.exit("ERROR: %s\nSemua file nginx dikembalikan ke kondisi semula. Backup: %s" % (e, backup))
print("nginx OK. Backup: " + backup)
PY

# ---------- fail2ban ----------
F2B_ROOT="${F2B_DIR:-/etc/fail2ban}"
JAIL="$F2B_ROOT/jail.d/layer7.conf"
FILTER="$F2B_ROOT/filter.d/layer7-limit.conf"

if [[ "$ACTION" == uninstall || "$BEHIND_CLOUDFLARE" == 1 ]]; then
    # di belakang Cloudflare, ban lewat iptables tidak berpengaruh (koneksi datang dari IP Cloudflare)
    rm -f "$JAIL" "$FILTER"
    command -v fail2ban-client >/dev/null && systemctl restart fail2ban 2>/dev/null || true
else
    command -v fail2ban-client >/dev/null || apt-get install -y fail2ban || true
    if command -v fail2ban-client >/dev/null; then
        mkdir -p "$(dirname "$JAIL")" "$(dirname "$FILTER")"
        # filter sendiri: menangkap limit_req DAN limit_conn untuk zona l7_*
        cat > "$FILTER" <<'F2BF'
[Definition]
failregex = ^\s*\[[a-z]+\] \d+#\d+: \*\d+ limiting (?:requests|connections)(?:, excess: [\d.]+)? by zone "(?:%(zones)s)", client: <HOST>,
ignoreregex =
zones = l7_[a-z]+
F2BF
        cat > "$JAIL" <<F2B
[layer7-limit]
enabled = true
filter = layer7-limit[zones="l7_general|l7_login|l7_api|l7_remote|l7_conn"]
backend = auto
port = http,https
logpath = /var/log/nginx/*error.log
maxretry = 100
findtime = 60
bantime = 3600
ignoreip = 127.0.0.1/8 ::1 $WHITELIST

[layer7-bad]
enabled = true
filter = layer7-limit[zones="l7_bad"]
backend = auto
port = http,https
logpath = /var/log/nginx/*error.log
maxretry = 3
findtime = 600
bantime = 86400
ignoreip = 127.0.0.1/8 ::1 $WHITELIST
F2B
        if [[ -f /var/log/fail2ban.log ]]; then
            # pelanggar berulang diban 1 minggu di semua port
            cat >> "$JAIL" <<F2B

[recidive]
enabled = true
backend = auto
logpath = /var/log/fail2ban.log
banaction = %(banaction_allports)s
maxretry = 3
findtime = 1d
bantime = 1w
ignoreip = 127.0.0.1/8 ::1 $WHITELIST
F2B
        fi
        if fail2ban-client -t >/dev/null 2>&1; then
            systemctl enable fail2ban >/dev/null 2>&1 || true
            systemctl restart fail2ban || echo "PERINGATAN: fail2ban gagal start (cek: journalctl -u fail2ban)."
        else
            rm -f "$JAIL" "$FILTER"
            echo "PERINGATAN: konfigurasi fail2ban tidak valid, jail Layer 7 dibatalkan (rate limit nginx tetap aktif)."
        fi
    else
        echo "PERINGATAN: fail2ban tidak terpasang, IP tidak di-ban otomatis (rate limit tetap aktif)."
    fi
fi

# ---------- kernel: anti SYN flood ----------
SYSCTL_FILE="${SYSCTL_DIR:-/etc/sysctl.d}/99-layer7.conf"
if [[ "$ACTION" == install && "$HARDEN_SYSCTL" == 1 ]]; then
    mkdir -p "$(dirname "$SYSCTL_FILE")"
    cat > "$SYSCTL_FILE" <<'SYS'
net.ipv4.tcp_syncookies = 1
net.ipv4.tcp_max_syn_backlog = 4096
net.ipv4.tcp_synack_retries = 3
SYS
    sysctl -p "$SYSCTL_FILE" >/dev/null 2>&1 || echo "PERINGATAN: sysctl tidak bisa diterapkan (mungkin container/VPS terbatas), dilewati."
else
    rm -f "$SYSCTL_FILE"
fi
echo "Selesai: Layer 7 $ACTION."
RXMOD_LAYER7
chown root:root "$CAPTCHA_DIR/layer7.sh"
chmod 755 "$CAPTCHA_DIR/layer7.sh"

# ===== Layer 4.sh =====
cat > "$CAPTCHA_DIR/layer4.sh" <<'RXMOD_LAYER4'
#!/usr/bin/env bash
# LAYER 3/4 ANTI DDoS + ANTI BOTNET (TCP, UDP, ICMP) - VPS Pterodactyl panel / Wings
# Pakai: bash "Layer 4.sh" [install|apply|stop|status|update|banned|unban IP]
# Tidak mengubah policy INPUT, tidak menutup port, tidak membatasi bandwidth, tidak me-restart Docker.
# Auto-ban hanya memblok koneksi BARU dari IP pelanggar selama BAN_TIME detik. Sesi yang sudah
# berjalan (ESTABLISHED), IP whitelist, dan IP Cloudflare (80/443) tidak pernah kena ban.
set -Eeuo pipefail

CONF=/etc/layer4.conf
SELF=/usr/local/sbin/layer4-guard
UNIT=/etc/systemd/system/layer4-guard.service
UPD_UNIT=/etc/systemd/system/layer4-update.service
UPD_TIMER=/etc/systemd/system/layer4-update.timer
SYSCTL=/etc/sysctl.d/99-layer4.conf
BLCACHE=/etc/layer4-blocklist.txt
CHAIN=L4_GUARD
ALL_CHAINS="L4_GUARD L4_BAN L4_V_SYN L4_V_UDP L4_V_FLG L4_OUT L4_SPOOF L4_OUTH"
SETS_OK=0

# ---------- pengaturan (bisa diubah di /etc/layer4.conf) ----------
WHITELIST="114.10.134.224 68.183.228.145 168.144.129.131"   # IPv4/CIDR, pisah spasi
WHITELIST6=""
BEHIND_CLOUDFLARE=0     # 1 = IP Cloudflare tidak dibatasi di port 80/443
SSH_PORTS=""            # kosong = deteksi otomatis
SYN_RATE=100            # SYN baru per detik per IP
SYN_BURST=200
CONN_LIMIT=200          # koneksi TCP bersamaan per IP
UDP_PPS=3000            # paket UDP per detik per IP (game server butuh tinggi)
UDP_NEW=100             # flow UDP baru per detik per IP
ICMP_RATE=10            # ping per detik per IP
SSH_NEW_PER_MIN=10      # koneksi SSH baru per menit per IP
RST_RATE=200            # paket RST per detik per IP
MIN_MSS=256             # SYN dengan MSS lebih kecil dianggap palsu
BRUTE_PORTS="2022"      # port login lain yang dijaga dari brute force (SFTP Wings)
BRUTE_NEW_PER_MIN=30    # koneksi baru per menit per IP untuk BRUTE_PORTS
HONEYPOT_PORTS=""       # contoh "23 2323": IP yang menyentuh port ini langsung di-ban (isi hanya port yang TIDAK dipakai)
AUTO_BAN=1              # 1 = ban sementara IP yang flood terus-menerus
BAN_TIME=600            # lama ban (detik)
BAN_UDP=1               # 1 = flood UDP ikut memicu ban
FLAG_BAN_RATE=30        # paket flag TCP aneh per detik sebelum di-ban
BLOCKLIST=1             # 1 = blok IP botnet C2 / netblock jahat (Spamhaus DROP, Feodo Tracker)
BLOCKLIST_URLS="https://www.spamhaus.org/drop/drop.txt https://feodotracker.abuse.ch/downloads/ipblocklist_recommended.txt"
OUT_GUARD=1             # 1 = cegah kontainer/server dipakai menyerang keluar (botnet keluar)
CONTAINER_IFACES=""     # kosong = deteksi otomatis (docker0, pterodactyl0, br-*)
OUT_WHITELIST=""        # IP kontainer yang bebas batas keluar (mis. proxy/scraper)
BLOCK_SMTP_OUT=1        # 1 = blok kontainer kirim email langsung via port 25 (spam bot)
OUT_SYN_RATE=300        # SYN keluar per detik per kontainer
OUT_SYN_BURST=600
OUT_CONN_LIMIT=3000     # koneksi TCP keluar bersamaan per kontainer
OUT_UDP_PPS=30000       # paket UDP keluar per detik per kontainer
OUT_UDP_NEW=1000        # paket UDP keluar tanpa balasan per detik per kontainer
OUT_ICMP_RATE=20        # ping keluar per detik per kontainer
HL_MAX=100000           # jumlah IP maksimum yang dilacak tiap aturan rate-limit
AMP_PORTS_A="7,13,17,19,37,53,69,111,123,137,138,161,389,520,1900"
AMP_PORTS_B="3283,3702,5353,5683,10001,11211,27960"
CONF_KEYS="WHITELIST WHITELIST6 BEHIND_CLOUDFLARE SSH_PORTS SYN_RATE SYN_BURST CONN_LIMIT UDP_PPS UDP_NEW ICMP_RATE SSH_NEW_PER_MIN RST_RATE MIN_MSS BRUTE_PORTS BRUTE_NEW_PER_MIN HONEYPOT_PORTS AUTO_BAN BAN_TIME BAN_UDP FLAG_BAN_RATE BLOCKLIST BLOCKLIST_URLS OUT_GUARD CONTAINER_IFACES OUT_WHITELIST BLOCK_SMTP_OUT OUT_SYN_RATE OUT_SYN_BURST OUT_CONN_LIMIT OUT_UDP_PPS OUT_UDP_NEW OUT_ICMP_RATE HL_MAX"
if [[ -f "$CONF" ]]; then . "$CONF"; fi
HL="--hashlimit-mode srcip --hashlimit-htable-max $HL_MAX"

[[ "$EUID" -eq 0 ]] || { echo "Jalankan sebagai root."; exit 1; }

interfaces() { { ip -4 route show default; ip -6 route show default; } 2>/dev/null | grep -oP ' dev \K\S+' | sort -u; }

# jembatan Docker/Pterodactyl tempat kontainer berada
bridges() {
    if [[ -n "$CONTAINER_IFACES" ]]; then echo "$CONTAINER_IFACES"; return 0; fi
    ip -o link show 2>/dev/null | awk -F': ' '{print $2}' | sed 's/@.*//' | grep -E '^(docker0|pterodactyl0|br-[0-9a-f]+)$' | sort -u || true
    return 0
}

# subnet global pada sebuah jembatan: subnets <4|6> <bridge>
subnets() {
    local f=-4
    if [[ "$1" == 6 ]]; then f=-6; fi
    ip -o "$f" addr show dev "$2" scope global 2>/dev/null | awk '{print $4}' || true
    return 0
}

# pick <4|6> item... : cetak item yang sesuai keluarga IP
pick() {
    local v="$1" x; shift
    for x in "$@"; do
        if [[ "$x" == *:* ]]; then
            if [[ "$v" == 6 ]]; then echo "$x"; fi
        else
            if [[ "$v" == 4 ]]; then echo "$x"; fi
        fi
    done
    return 0
}

ssh_ports() {
    if [[ -n "$SSH_PORTS" ]]; then echo "$SSH_PORTS"; return; fi
    local p
    p="$( (sshd -T 2>/dev/null || true) | awk '$1=="port"{print $2}' | sort -u | tr '\n' ' ')"
    echo "${p:-22}"
}

# viol <v> <NAMA> <laju> <burst> <ban 0|1> : chain pelanggar. Hanya yang melanggar jauh di atas
# batas (terus-menerus) yang di-ban; pelanggaran biasa hanya di-drop paketnya.
viol() {
    local v="$1" n="$2" r="$3" b="$4" ban="$5"
    if [[ "$ban" == 1 && "$AUTO_BAN" == 1 && "$SETS_OK" == 1 ]]; then
        echo "-A L4_V_$n -m hashlimit --hashlimit-name l4_v${n,,}$v $HL --hashlimit-above ${r}/second --hashlimit-burst $b -j L4_BAN"
    fi
    echo "-A L4_V_$n -j DROP"
}

# outrules <4|6> : anti botnet keluar (kontainer/host dipakai menyerang atau menghubungi C2)
outrules() {
    local v="$1" ip b s found omask=32 list="$WHITELIST"
    if [[ "$v" == 6 ]]; then omask=128; list="$WHITELIST6"; fi
    for ip in $list; do
        echo "-A L4_OUT -d $ip -j RETURN"
        echo "-A L4_OUTH -d $ip -j RETURN"
    done
    for ip in $(pick "$v" $OUT_WHITELIST); do echo "-A L4_OUT -s $ip -j RETURN"; done

    # anti spoof: kontainer hanya boleh mengirim dengan IP miliknya (blok serangan reflection/amplification)
    echo "-A L4_OUT -j L4_SPOOF"
    for b in $(bridges); do
        found=0
        for s in $(subnets "$v" "$b"); do
            echo "-A L4_SPOOF -i $b -s $s -j RETURN"
            found=1
        done
        if [[ $found == 1 ]]; then echo "-A L4_SPOOF -i $b -j DROP"; fi
    done

    # jangan hubungi server C2 botnet yang sudah diketahui
    if [[ "$v" == 4 && "$SETS_OK" == 1 && "$BLOCKLIST" == 1 ]]; then
        echo "-A L4_OUT -m set --match-set l4_bl dst -j DROP"
        echo "-A L4_OUTH -m set --match-set l4_bl dst -j DROP"
    fi
    if [[ "$BLOCK_SMTP_OUT" == 1 ]]; then echo "-A L4_OUT -p tcp --dport 25 -j DROP"; fi

    # batas flood keluar per kontainer (hanya paket berlebih yang di-drop, tidak ada ban)
    if [[ "$v" == 4 ]]; then
        echo "-A L4_OUT -p icmp --icmp-type echo-request -m hashlimit --hashlimit-name l4_oping4 $HL --hashlimit-above ${OUT_ICMP_RATE}/second --hashlimit-burst $((OUT_ICMP_RATE * 2)) -j DROP"
    else
        echo "-A L4_OUT -p ipv6-icmp --icmpv6-type echo-request -m hashlimit --hashlimit-name l4_oping6 $HL --hashlimit-above ${OUT_ICMP_RATE}/second --hashlimit-burst $((OUT_ICMP_RATE * 2)) -j DROP"
    fi
    echo "-A L4_OUT -p udp -m hashlimit --hashlimit-name l4_oudp$v $HL --hashlimit-above ${OUT_UDP_PPS}/second --hashlimit-burst $((OUT_UDP_PPS * 2)) -j DROP"
    echo "-A L4_OUT -p udp -m conntrack --ctstate NEW -m hashlimit --hashlimit-name l4_oudpn$v $HL --hashlimit-above ${OUT_UDP_NEW}/second --hashlimit-burst $((OUT_UDP_NEW * 2)) -j DROP"
    echo "-A L4_OUT -p tcp --syn -m hashlimit --hashlimit-name l4_osyn$v $HL --hashlimit-above ${OUT_SYN_RATE}/second --hashlimit-burst ${OUT_SYN_BURST} -j DROP"
    echo "-A L4_OUT -p tcp --syn -m connlimit --connlimit-above ${OUT_CONN_LIMIT} --connlimit-mask $omask --connlimit-saddr -j DROP"
    return 0
}

# rules <4|6> : cetak aturan untuk iptables-restore
rules() {
    local v="$1" C="$CHAIN" ip p t mask=32 list="$WHITELIST" sfx="" ban=0
    if [[ "$v" == 6 ]]; then mask=64; list="$WHITELIST6"; sfx=6; fi
    if [[ "$AUTO_BAN" == 1 && "$SETS_OK" == 1 ]]; then ban=1; fi
    echo "*mangle"
    for p in $ALL_CHAINS; do echo ":$p - [0:0]"; done

    # --- chain ban + chain pelanggar ---
    if [[ $ban == 1 ]]; then
        echo "-A L4_BAN -j SET --add-set l4_ban$sfx src --exist --timeout $BAN_TIME"
    fi
    echo "-A L4_BAN -j DROP"
    viol "$v" SYN "$SYN_RATE" "$SYN_BURST" 1
    viol "$v" UDP "$UDP_PPS" "$((UDP_PPS * 2))" "$BAN_UDP"
    viol "$v" FLG "$FLAG_BAN_RATE" "$((FLAG_BAN_RATE * 2))" 1

    # --- whitelist: tidak pernah disentuh ---
    for ip in $list; do echo "-A $C -s $ip -j RETURN"; done

    # --- IPv6: neighbor discovery wajib lewat ---
    if [[ "$v" == 6 ]]; then
        for t in 133 134 135 136 137; do
            echo "-A $C -p ipv6-icmp --icmpv6-type $t -m hl --hl-eq 255 -j RETURN"
        done
    fi

    # --- Cloudflare: banyak pengunjung berbagi sedikit IP, tidak boleh dibatasi/di-ban ---
    if [[ "$BEHIND_CLOUDFLARE" == 1 && -s "/etc/layer4-cf$v.txt" ]]; then
        while read -r ip; do
            if [[ "$ip" =~ ^[0-9a-fA-F:.]+/[0-9]+$ ]]; then
                echo "-A $C -s $ip -p tcp -m multiport --dports 80,443 -j RETURN"
            fi
        done < "/etc/layer4-cf$v.txt"
    fi

    # --- anti botnet masuk: daftar C2/netblock jahat dan IP yang sedang di-ban (hanya flow baru) ---
    if [[ "$SETS_OK" == 1 ]]; then
        if [[ "$v" == 4 && "$BLOCKLIST" == 1 ]]; then
            echo "-A $C -m set --match-set l4_bl src -j DROP"
        fi
        if [[ $ban == 1 ]]; then
            echo "-A $C -m set --match-set l4_ban$sfx src -m conntrack --ctstate NEW -j DROP"
        fi
    fi

    # --- sumber palsu (bogon) ---
    if [[ "$v" == 4 ]]; then
        for ip in 0.0.0.0/8 127.0.0.0/8 224.0.0.0/4 240.0.0.0/4; do
            for p in tcp udp icmp; do
                echo "-A $C -s $ip -p $p -j DROP"
            done
        done
    fi

    # --- paket rusak / scan flag aneh (tidak pernah dikirim klien normal) ---
    for p in "ALL NONE" "ALL ALL" "ALL FIN,PSH,URG" "ALL SYN,RST,ACK,FIN,URG" "SYN,FIN SYN,FIN" \
             "SYN,RST SYN,RST" "FIN,RST FIN,RST" "FIN,ACK FIN" "ACK,URG URG" "ACK,PSH PSH"; do
        echo "-A $C -p tcp --tcp-flags $p -j L4_V_FLG"
    done
    echo "-A $C -m conntrack --ctstate INVALID -j DROP"
    echo "-A $C -p tcp --sport 0 -j DROP"
    echo "-A $C -p tcp --dport 0 -j DROP"
    echo "-A $C -p udp --dport 0 -j DROP"
    echo "-A $C -p tcp ! --syn -m conntrack --ctstate NEW -j DROP"
    echo "-A $C -p tcp --syn -m conntrack --ctstate NEW -m tcpmss ! --mss ${MIN_MSS}:65535 -j DROP"

    # --- ICMP flood (limit per IP, bukan global, supaya PMTUD sah tidak ikut terblok) ---
    if [[ "$v" == 4 ]]; then
        echo "-A $C -p icmp --icmp-type echo-request -m hashlimit --hashlimit-name l4_ping4 $HL --hashlimit-upto ${ICMP_RATE}/second --hashlimit-burst $((ICMP_RATE * 2)) -j RETURN"
        for t in 0 3 11 12; do
            echo "-A $C -p icmp --icmp-type $t -m hashlimit --hashlimit-name l4_ic${t}_4 $HL --hashlimit-upto 100/second --hashlimit-burst 200 -j RETURN"
        done
        echo "-A $C -p icmp -j DROP"
    else
        echo "-A $C -p ipv6-icmp --icmpv6-type echo-request -m hashlimit --hashlimit-name l4_ping6 $HL --hashlimit-above ${ICMP_RATE}/second --hashlimit-burst $((ICMP_RATE * 2)) -j DROP"
        echo "-A $C -p ipv6-icmp -m hashlimit --hashlimit-name l4_ic6 $HL --hashlimit-above 200/second --hashlimit-burst 400 -j DROP"
    fi

    # --- UDP amplification/reflection: balasan yang tidak pernah diminta ---
    for p in "$AMP_PORTS_A" "$AMP_PORTS_B"; do
        echo "-A $C -p udp -m conntrack --ctstate NEW -m multiport --sports $p -j DROP"
    done
    # --- UDP flood ---
    echo "-A $C -p udp -m hashlimit --hashlimit-name l4_udp$v $HL --hashlimit-above ${UDP_PPS}/second --hashlimit-burst $((UDP_PPS * 2)) -j L4_V_UDP"
    echo "-A $C -p udp -m conntrack --ctstate NEW -m hashlimit --hashlimit-name l4_udpn$v $HL --hashlimit-above ${UDP_NEW}/second --hashlimit-burst $((UDP_NEW * 2)) -j L4_V_UDP"

    # --- RST flood, lalu lepaskan koneksi yang sudah berjalan ---
    echo "-A $C -p tcp --tcp-flags RST RST -m hashlimit --hashlimit-name l4_rst$v $HL --hashlimit-above ${RST_RATE}/second --hashlimit-burst $((RST_RATE * 2)) -j DROP"
    echo "-A $C -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN"

    # --- honeypot: scanner botnet yang menyentuh port yang tidak dipakai ---
    if [[ $ban == 1 ]]; then
        for p in $HONEYPOT_PORTS; do
            echo "-A $C -p tcp --dport $p --syn -m conntrack --ctstate NEW -j L4_BAN"
        done
    fi

    # --- brute force login ---
    for p in $(ssh_ports); do
        echo "-A $C -p tcp --dport $p --syn -m hashlimit --hashlimit-name l4_ssh$v$p $HL --hashlimit-above ${SSH_NEW_PER_MIN}/minute --hashlimit-burst ${SSH_NEW_PER_MIN} --hashlimit-htable-expire 120000 -j DROP"
    done
    for p in $BRUTE_PORTS; do
        echo "-A $C -p tcp --dport $p --syn -m hashlimit --hashlimit-name l4_b${v}_$p $HL --hashlimit-above ${BRUTE_NEW_PER_MIN}/minute --hashlimit-burst ${BRUTE_NEW_PER_MIN} --hashlimit-htable-expire 120000 -j DROP"
    done
    # --- SYN flood, connection flood ---
    echo "-A $C -p tcp --syn -m hashlimit --hashlimit-name l4_syn$v $HL --hashlimit-above ${SYN_RATE}/second --hashlimit-burst ${SYN_BURST} -j L4_V_SYN"
    echo "-A $C -p tcp --syn -m connlimit --connlimit-above ${CONN_LIMIT} --connlimit-mask $mask --connlimit-saddr -j DROP"

    # --- anti botnet keluar ---
    if [[ "$OUT_GUARD" == 1 ]]; then outrules "$v"; fi
    echo "COMMIT"
}

ipt_for() { if [[ "$1" == 6 ]]; then echo ip6tables; else echo iptables; fi; }

load_rules() { rules "$1" | "$2-restore" -w --noflush; }

# set ipset: ban sementara + daftar blokir botnet
ensure_sets() {
    command -v ipset >/dev/null 2>&1 || return 1
    ipset create -exist l4_ban hash:ip family inet timeout 600 maxelem 262144 2>/dev/null || return 1
    ipset create -exist l4_ban6 hash:ip family inet6 timeout 600 maxelem 262144 2>/dev/null || true
    ipset create -exist l4_bl hash:net family inet maxelem 262144 2>/dev/null || return 1
    return 0
}

load_blocklist() {
    [[ -s "$BLCACHE" ]] || return 0
    ipset create -exist l4_bl_new hash:net family inet maxelem 262144 2>/dev/null || return 0
    ipset flush l4_bl_new
    if sed 's/^/add l4_bl_new /' "$BLCACHE" | ipset -exist restore 2>/dev/null; then
        ipset swap l4_bl_new l4_bl
    else
        echo "PERINGATAN: gagal memuat daftar blokir botnet."
    fi
    ipset destroy l4_bl_new 2>/dev/null || true
    return 0
}

update_blocklist() {
    [[ "$BLOCKLIST" == 1 ]] || return 0
    if ! command -v ipset >/dev/null 2>&1 || ! command -v curl >/dev/null 2>&1; then
        echo "PERINGATAN: ipset/curl belum terpasang, daftar blokir botnet dilewati."
        return 0
    fi
    local tmp f url
    tmp="$(mktemp)"
    for url in $BLOCKLIST_URLS; do
        f="$(mktemp)"
        if curl -fsSL --max-time 30 "$url" -o "$f"; then
            # hanya IPv4/CIDR valid, buang IP privat dan prefix terlalu besar
            awk '
            {
                if (match($0, /^[ \t]*[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+(\/[0-9]+)?/)) {
                    s = substr($0, RSTART, RLENGTH); gsub(/[ \t]/, "", s)
                    split(s, a, "/"); split(a[1], o, ".")
                    ok = 1
                    for (i = 1; i <= 4; i++) if (o[i] + 0 > 255) ok = 0
                    if (a[2] != "" && (a[2] + 0 > 32 || a[2] + 0 < 8)) ok = 0
                    if (o[1] + 0 == 0 || o[1] + 0 == 10 || o[1] + 0 == 127 || o[1] + 0 >= 224) ok = 0
                    if (o[1] + 0 == 172 && o[2] + 0 >= 16 && o[2] + 0 <= 31) ok = 0
                    if (o[1] + 0 == 192 && o[2] + 0 == 168) ok = 0
                    if (o[1] + 0 == 169 && o[2] + 0 == 254) ok = 0
                    if (ok) print s
                }
            }' "$f" >> "$tmp"
        else
            echo "PERINGATAN: gagal mengunduh $url"
        fi
        rm -f "$f"
    done
    sort -u "$tmp" -o "$tmp"
    if [[ "$(wc -l < "$tmp")" -ge 5 ]]; then
        install -m 600 "$tmp" "$BLCACHE"
        if ensure_sets; then load_blocklist; fi
        echo "Daftar blokir botnet dimuat: $(wc -l < "$BLCACHE") entri."
    else
        echo "PERINGATAN: daftar blokir kosong/gagal diunduh, memakai cache lama (jika ada)."
    fi
    rm -f "$tmp"
    return 0
}

fetch_cf() {
    [[ "$BEHIND_CLOUDFLARE" == 1 ]] || return 0
    local v
    for v in 4 6; do
        if curl -fsS --max-time 15 "https://www.cloudflare.com/ips-v$v" -o "/etc/layer4-cf$v.tmp" && [[ -s "/etc/layer4-cf$v.tmp" ]]; then
            { cat "/etc/layer4-cf$v.tmp"; echo; } > "/etc/layer4-cf$v.txt"
        else
            echo "PERINGATAN: gagal mengambil IP Cloudflare v$v."
        fi
        rm -f "/etc/layer4-cf$v.tmp"
    done
    return 0
}

# lepas semua hook ke chain kita (berdasarkan isi iptables, bukan tebakan interface)
unhook() {
    local t="$1" pair hook ch r
    local -a a
    for pair in PREROUTING:L4_GUARD FORWARD:L4_OUT OUTPUT:L4_OUTH; do
        hook="${pair%%:*}"; ch="${pair##*:}"
        while read -r r; do
            [[ -n "$r" ]] || continue
            read -ra a <<<"${r#-A }"
            "$t" -w -t mangle -D "${a[@]}" 2>/dev/null || true
        done < <({ "$t" -w -t mangle -S "$hook" 2>/dev/null | grep -- "-j $ch\$"; } || true)
    done
    return 0
}

hook() {
    local t="$1" v="$2" dev b
    for dev in $(interfaces); do
        "$t" -w -t mangle -I PREROUTING 1 -i "$dev" -j "$CHAIN"
        if [[ "$OUT_GUARD" == 1 ]]; then
            for b in $(bridges); do
                "$t" -w -t mangle -I FORWARD 1 -i "$b" -o "$dev" -j L4_OUT
            done
        fi
    done
    if [[ "$OUT_GUARD" == 1 && "$v" == 4 && "$SETS_OK" == 1 && "$BLOCKLIST" == 1 ]]; then
        "$t" -w -t mangle -I OUTPUT 1 -j L4_OUTH
    fi
    return 0
}

apply() {
    local v t ok
    [[ -n "$(interfaces)" ]] || { echo "ERROR: interface internet tidak ditemukan."; exit 1; }
    if [[ -f "$SYSCTL" ]]; then sysctl -e -p "$SYSCTL" >/dev/null 2>&1 || true; fi
    SETS_OK=0
    if ensure_sets; then
        SETS_OK=1
        load_blocklist
    else
        echo "PERINGATAN: ipset tidak tersedia, auto-ban dan daftar blokir botnet nonaktif."
    fi
    for v in 4 6; do
        t="$(ipt_for $v)"
        command -v "$t" >/dev/null 2>&1 || continue
        ok=0
        load_rules "$v" "$t" && ok=1
        if [[ $ok == 0 && $SETS_OK == 1 ]]; then
            echo "PERINGATAN: kernel menolak aturan ipset, mencoba tanpa auto-ban/daftar blokir."
            SETS_OK=0
            load_rules "$v" "$t" && ok=1
        fi
        if [[ $ok == 0 ]]; then
            echo "PERINGATAN: aturan IPv$v gagal diterapkan."
            if [[ $v == 4 ]]; then exit 1; fi
            continue
        fi
        unhook "$t"
        hook "$t" "$v"
        echo "IPv$v aktif pada: $(interfaces | tr '\n' ' ')"
    done
}

stop() {
    local v t ch s
    for v in 4 6; do
        t="$(ipt_for $v)"
        command -v "$t" >/dev/null 2>&1 || continue
        unhook "$t"
        for ch in $ALL_CHAINS; do "$t" -w -t mangle -F "$ch" 2>/dev/null || true; done
        for ch in $ALL_CHAINS; do "$t" -w -t mangle -X "$ch" 2>/dev/null || true; done
    done
    if command -v ipset >/dev/null 2>&1; then
        for s in l4_ban l4_ban6 l4_bl l4_bl_new; do ipset destroy "$s" 2>/dev/null || true; done
    fi
    echo "Proteksi Layer 4 dilepas."
}

update_all() {
    fetch_cf
    update_blocklist
    if iptables -w -t mangle -nL "$CHAIN" >/dev/null 2>&1; then apply; fi
    return 0
}

show_status() {
    iptables -w -t mangle -L "$CHAIN" -v -n
    echo; echo "=== Anti botnet keluar (kontainer) ==="
    iptables -w -t mangle -L L4_OUT -v -n 2>/dev/null || echo "(nonaktif)"
    echo; echo "=== ipset ==="
    if command -v ipset >/dev/null 2>&1; then
        local s
        for s in l4_ban l4_ban6 l4_bl; do ipset list -t "$s" 2>/dev/null | grep -E '^(Name|Number of entries)' || true; done
    fi
    return 0
}

show_banned() {
    local s
    for s in l4_ban l4_ban6; do
        ipset list "$s" 2>/dev/null | sed -n '/^Members:/,$p' || true
    done
    return 0
}

unban() {
    local ip="${1:-}" s=l4_ban
    [[ -n "$ip" ]] || { echo "Pakai: $0 unban IP"; exit 2; }
    if [[ "$ip" == *:* ]]; then s=l4_ban6; fi
    if ipset del "$s" "$ip" 2>/dev/null; then echo "IP $ip dibuka dari ban."; else echo "IP $ip tidak ada di daftar ban."; fi
}

# Bersihkan firewall lama yang memblokir semua koneksi web dan membatasi bandwidth
cleanup_old() {
    if iptables -S INPUT 2>/dev/null | grep -q "OBLITERATE_BLOCK"; then
        echo "Firewall lama terdeteksi, membersihkan..."
        iptables-save > "/root/iptables-sebelum-layer4-$(date +%s).rules"
        iptables -P INPUT ACCEPT
        iptables -F INPUT
        iptables -t mangle -F PREROUTING
        iptables -D FORWARD -p tcp --tcp-flags SYN,ACK SYN,ACK -m tcpmss --mss 1:500 -j DROP 2>/dev/null || true
        iptables -D FORWARD -p tcp --tcp-flags SYN,ACK SYN,ACK -m tcpmss --mss 9000:65535 -j DROP 2>/dev/null || true
        command -v netfilter-persistent >/dev/null 2>&1 && netfilter-persistent save >/dev/null 2>&1 || true
        command -v fail2ban-client >/dev/null 2>&1 && systemctl restart fail2ban 2>/dev/null || true
    fi
    local dev
    for dev in $(interfaces); do
        if tc class show dev "$dev" 2>/dev/null | grep -q "class htb 1:30 .*rate 10Mbit"; then
            tc qdisc del dev "$dev" root 2>/dev/null || true
            echo "Batas bandwidth lama pada $dev dilepas."
        fi
    done
    if [[ -f /etc/sysctl.d/99-hardening.conf ]]; then
        mv /etc/sysctl.d/99-hardening.conf "/root/99-hardening.conf.bak"
    fi
    if [[ -f /etc/fail2ban/jail.local ]] && grep -q "nginx-http2-reset" /etc/fail2ban/jail.local; then
        mv /etc/fail2ban/jail.local /root/jail.local.lama.bak
        echo "jail.local lama dipindahkan ke /root/jail.local.lama.bak"
    fi
    return 0
}

install_all() {
    command -v iptables >/dev/null 2>&1 || apt-get install -y iptables
    command -v ipset >/dev/null 2>&1 || apt-get install -y ipset || echo "PERINGATAN: ipset tidak terpasang (auto-ban & daftar blokir botnet nonaktif)."
    command -v curl >/dev/null 2>&1 || apt-get install -y curl || echo "PERINGATAN: curl tidak terpasang."
    command -v fail2ban-client >/dev/null 2>&1 || apt-get install -y fail2ban || echo "PERINGATAN: fail2ban tidak terpasang."
    cleanup_old

    # IP admin yang sedang login SSH otomatis di-whitelist
    local me="${SSH_CONNECTION:-}"; me="${me%% *}"
    if [[ "$me" =~ ^[0-9.]+$ && " $WHITELIST " != *" $me "* ]]; then WHITELIST="$WHITELIST $me"; echo "IP kamu ($me) masuk whitelist."; fi

    # simpan pengaturan; pengaturan baru ditambahkan ke file lama tanpa menimpa nilai yang sudah ada
    local k
    if [[ ! -f "$CONF" ]]; then echo "# Pengaturan Layer 4 (setelah diubah: systemctl restart layer4-guard)" > "$CONF"; fi
    chmod 600 "$CONF"
    for k in $CONF_KEYS; do
        grep -q "^$k=" "$CONF" || printf '%s="%s"\n' "$k" "${!k}" >> "$CONF"
    done
    fetch_cf

    local mem ct
    mem=$(awk '/MemTotal/{print int($2/1048576)+1}' /proc/meminfo)
    ct=$((mem * 131072)); ((ct > 2097152)) && ct=2097152
    modprobe nf_conntrack 2>/dev/null || true
    cat > "$SYSCTL" <<SYS
net.ipv4.tcp_syncookies=1
net.ipv4.tcp_synack_retries=2
net.ipv4.tcp_max_syn_backlog=65536
net.core.somaxconn=65535
net.core.netdev_max_backlog=65535
net.ipv4.tcp_fin_timeout=15
net.ipv4.tcp_rfc1337=1
net.ipv4.tcp_max_tw_buckets=200000
net.netfilter.nf_conntrack_max=$ct
net.netfilter.nf_conntrack_tcp_loose=0
net.netfilter.nf_conntrack_tcp_timeout_syn_sent=60
net.netfilter.nf_conntrack_tcp_timeout_syn_recv=30
net.netfilter.nf_conntrack_tcp_timeout_established=43200
net.netfilter.nf_conntrack_tcp_timeout_time_wait=60
net.netfilter.nf_conntrack_tcp_timeout_fin_wait=60
net.netfilter.nf_conntrack_icmp_timeout=10
net.netfilter.nf_conntrack_icmpv6_timeout=10
net.ipv4.conf.all.rp_filter=2
net.ipv4.conf.default.rp_filter=2
net.ipv4.conf.all.accept_redirects=0
net.ipv4.conf.default.accept_redirects=0
net.ipv4.conf.all.secure_redirects=0
net.ipv4.conf.all.send_redirects=0
net.ipv4.conf.default.send_redirects=0
net.ipv4.conf.all.accept_source_route=0
net.ipv4.conf.default.accept_source_route=0
net.ipv6.conf.all.accept_redirects=0
net.ipv6.conf.default.accept_redirects=0
net.ipv6.conf.all.accept_source_route=0
net.ipv4.icmp_echo_ignore_broadcasts=1
net.ipv4.icmp_ignore_bogus_error_responses=1
net.ipv4.ipfrag_high_thresh=8388608
net.ipv4.ipfrag_time=15
SYS

    if command -v fail2ban-client >/dev/null 2>&1; then
        mkdir -p /etc/fail2ban/jail.d
        cat > /etc/fail2ban/jail.d/layer4.conf <<F2B
[sshd]
enabled = true
backend = systemd
port = $(ssh_ports | xargs | tr ' ' ',')
maxretry = 8
findtime = 600
bantime = 3600
ignoreip = 127.0.0.1/8 ::1 $WHITELIST $WHITELIST6
F2B
        systemctl enable fail2ban >/dev/null 2>&1 || true
        systemctl restart fail2ban || echo "PERINGATAN: fail2ban gagal start (cek: journalctl -u fail2ban)."
    fi

    [[ "$(readlink -f "$0")" == "$SELF" ]] || install -m 700 "$0" "$SELF"
    cat > "$UNIT" <<U
[Unit]
Description=Layer 4 Anti DDoS + Anti Botnet
After=network-online.target docker.service
Wants=network-online.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=$SELF apply
ExecReload=$SELF apply
ExecStop=$SELF stop

[Install]
WantedBy=multi-user.target
U
    cat > "$UPD_UNIT" <<U
[Unit]
Description=Layer 4 - update daftar blokir botnet dan IP Cloudflare
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=$SELF update
U
    cat > "$UPD_TIMER" <<U
[Unit]
Description=Update harian Layer 4

[Timer]
OnCalendar=*-*-* 04:30:00
RandomizedDelaySec=30min
Persistent=true

[Install]
WantedBy=timers.target
U
    update_blocklist
    apply
    systemctl daemon-reload
    systemctl enable layer4-guard >/dev/null 2>&1
    systemctl restart layer4-guard
    systemctl enable --now layer4-update.timer >/dev/null 2>&1 || true
    echo "Selesai. Pengaturan: $CONF (setelah diubah: systemctl restart layer4-guard)"
    echo "Perintah: layer4-guard status | banned | unban IP | update"
    echo "PENTING: buka sesi SSH baru untuk memastikan masih bisa login."
}

case "${1:-install}" in
    install) install_all ;;
    apply) apply ;;
    stop) stop ;;
    update) update_all ;;
    status) show_status ;;
    banned) show_banned ;;
    unban) unban "${2:-}" ;;
    *) echo "Pakai: $0 [install|apply|stop|status|update|banned|unban IP]"; exit 2 ;;
esac
RXMOD_LAYER4
chown root:root "$CAPTCHA_DIR/layer4.sh"
chmod 755 "$CAPTCHA_DIR/layer4.sh"

# ===== antiproxy.sh =====
cat > "$CAPTCHA_DIR/antiproxy.sh" <<'RXMOD_ANTIPROXY'
#!/usr/bin/env bash
# ANTIPROXY - menahan serangan HTTP yang datang dari banyak proxy/IP (nginx).
# Pakai: bash antiproxy.sh [install|update|attack-on|attack-off|status|uninstall]
#   install    : blokir proxy/Tor yang terdaftar, daftar diperbarui tiap 6 jam
#   attack-on  : saat diserang: verifikasi JavaScript + limit GLOBAL login dan API
#   attack-off : kembali normal
set -Eeuo pipefail

[[ "$EUID" -eq 0 ]] || { echo "Jalankan sebagai root."; exit 1; }
command -v nginx >/dev/null || { echo "ERROR: nginx belum terpasang."; exit 1; }
command -v python3 >/dev/null || { echo "ERROR: python3 belum terpasang."; exit 1; }

ACTION="${1:-install}"
case "$ACTION" in install|update|attack-on|attack-off|status|uninstall) ;;
    *) echo "Pakai: $0 [install|update|attack-on|attack-off|status|uninstall]"; exit 2 ;;
esac

SELF="${SELF:-/usr/local/sbin/antiproxy}"
UNITDIR="${UNITDIR:-/etc/systemd/system}"
export ACTION NGINX_DIR="${NGINX_DIR:-/etc/nginx}" DATA="${DATA:-/etc/antiproxy}" SITE_MATCH="${SITE_MATCH:-pterodactyl/public}"

python3 - <<'PY'
import glob, ipaddress, json, os, re, secrets, subprocess, sys, urllib.request

E = os.environ
root, data, action = E["NGINX_DIR"], E["DATA"], E["ACTION"]
conf = root + "/conf.d/antiproxy.conf"
snippet = root + "/antiproxy.snippet"
include = "include %s;" % snippet
cfg_file = data + "/config.json"
list_file = data + "/proxies.txt"
os.makedirs(data, exist_ok=True)

cfg = {
    "whitelist": ["114.10.134.224", "68.183.228.145", "168.144.129.131"],
    "block_list": True,          # false = daftar proxy tidak dipakai
    "auth_global_rps": 10,       # mode serangan: total semua IP ke /auth/
    "api_global_rps": 100,       # mode serangan: total semua IP ke /api/ (selain Wings)
    "urls": [
        "https://check.torproject.org/torbulkexitlist",
        "https://raw.githubusercontent.com/firehol/blocklist-ipsets/master/tor_exits.ipset",
        "https://raw.githubusercontent.com/firehol/blocklist-ipsets/master/sslproxies_30d.ipset",
        "https://raw.githubusercontent.com/firehol/blocklist-ipsets/master/socks_proxy_30d.ipset",
    ],
    "attack": False,
    "token": "",
}
if os.path.exists(cfg_file):
    cfg.update(json.load(open(cfg_file)))

def read(p):
    return open(p, errors="surrogateescape").read() if os.path.isfile(p) else None

def write(p, t):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w", errors="surrogateescape") as f:
        f.write(t)

def entries():
    return [l for l in (read(list_file) or "").split("\n") if l]

if action == "status":
    print("Mode serangan :", "AKTIF" if cfg["attack"] else "mati")
    print("Daftar proxy  :", len(entries()), "entri", "" if cfg["block_list"] else "(tidak dipakai)")
    print("Terpasang     :", os.path.exists(conf))
    sys.exit(0)

if action in ("update", "attack-on", "attack-off") and not os.path.exists(conf):
    sys.exit("ERROR: belum terpasang, jalankan: bash antiproxy.sh install")

def fetch_lists():
    found = set()
    for url in cfg["urls"]:
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "antiproxy"})
            body = urllib.request.urlopen(req, timeout=30).read(8 << 20).decode("utf-8", "ignore")
        except Exception as e:
            print("PERINGATAN: gagal mengambil %s (%s)" % (url, e))
            continue
        for line in body.splitlines():
            try:
                net = ipaddress.ip_network(line.strip(), strict=False)
            except ValueError:
                continue
            # tolak alamat privat dan blok yang terlalu lebar
            if net.is_global and net.prefixlen >= (16 if net.version == 4 else 48):
                found.add(str(net))
    if len(found) > 300000:
        print("PERINGATAN: daftar terlalu besar, daftar lama dipertahankan.")
    elif found:
        write(list_file, "\n".join(sorted(found)) + "\n")
    else:
        print("PERINGATAN: tidak ada data baru, daftar lama dipertahankan.")

if action in ("install", "update"):
    fetch_lists()
if action == "attack-on":
    cfg["attack"], cfg["token"] = True, secrets.token_hex(16)
if action == "attack-off":
    cfg["attack"] = False

sites = set()
for p in glob.glob(root + "/sites-enabled/*") + glob.glob(root + "/conf.d/*.conf"):
    r = os.path.realpath(p)
    if r != conf and os.path.isfile(r):
        t = read(r)
        if E["SITE_MATCH"] in t or include in t:
            sites.add(r)
if not sites:
    sys.exit("ERROR: konfigurasi nginx panel tidak ditemukan (atur SITE_MATCH).")

before = {p: read(p) for p in list(sites) + [conf, snippet]}

def restore():
    for p, t in before.items():
        if t is None:
            if os.path.exists(p):
                os.remove(p)
        else:
            write(p, t)

for p in sites:
    write(p, re.sub(r"(?m)^[ \t]*%s[ \t]*\n" % re.escape(include), "", before[p]))
for p in (conf, snippet):
    if os.path.exists(p):
        os.remove(p)

if action != "uninstall":
    white = ["127.0.0.1"] + [str(ipaddress.ip_network(i, strict=False)) for i in cfg["whitelist"]]
    block = entries() if cfg["block_list"] else []
    out = ["# dibuat oleh antiproxy.sh",
           "geo $ap_white {\n    default 0;\n%s}" % "".join("    %s 1;\n" % i for i in sorted(set(white))),
           "geo $ap_proxy {\n    default 0;\n%s}" % "".join("    %s 1;\n" % i for i in block),
           'map "$ap_white$ap_proxy" $ap_deny { default 0; "01" 1; }']
    snip = ["if ($ap_deny) { return 403; }"]
    if cfg["attack"]:
        token = cfg["token"]
        assert re.fullmatch(r"[0-9a-f]{32}", token)
        out += [
            'map "$ap_white:$cookie_rx_ap:$request_uri" $ap_challenge {\n'
            "    default 1;\n"
            "    ~^1: 0;\n"
            "    ~^0:%s: 0;\n" % token +
            "    # API, Wings, dan sertifikat SSL tidak diberi verifikasi\n"
            "    ~^0:[^:]*:/(api/|\\.well-known/) 0;\n}",
            'map "$ap_white:$request_uri" $ap_auth_key { default ""; ~^0:/auth/ all; }',
            'map "$ap_white:$request_uri" $ap_api_key { default ""; ~^0:/api/remote ""; ~^0:/api/ all; }',
            "limit_req_zone $ap_auth_key zone=ap_auth:1m rate=%dr/s;" % int(cfg["auth_global_rps"]),
            "limit_req_zone $ap_api_key zone=ap_api:1m rate=%dr/s;" % int(cfg["api_global_rps"]),
        ]
        page = ('<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width">'
                '<title>Verifikasi</title><p id="m">Memeriksa browser kamu...</p>'
                '<noscript>Aktifkan JavaScript untuk melanjutkan.</noscript><script>'
                'setTimeout(function(){document.cookie="rx_ap=%s; path=/; max-age=3600; SameSite=Lax";'
                'if(document.cookie.indexOf("rx_ap=%s")>-1){location.reload()}'
                'else{document.getElementById("m").textContent="Aktifkan cookie untuk melanjutkan."}},1500)'
                '</script>') % (token, token)
        snip += [
            "error_page 418 = @antiproxy_check;",
            "if ($ap_challenge) { return 418; }",
            "location @antiproxy_check {",
            "    default_type text/html;",
            '    add_header Cache-Control "no-store" always;',
            "    return 503 '%s';" % page,
            "}",
            "limit_req zone=ap_auth burst=30 nodelay;",
            "limit_req zone=ap_api burst=200 nodelay;",
        ]
        used = "".join(read(p) for p in sites)
        if "limit_req_log_level" not in used:
            # penolakan limit global tidak boleh membuat user biasa di-ban fail2ban
            snip.append("limit_req_log_level notice;")
    write(conf, "\n".join(out) + "\n")
    write(snippet, "\n".join(snip) + "\n")
    for p in sites:
        t, n = re.subn(r"(?m)^([ \t]*server[ \t]*\{[ \t]*)$", lambda m: m.group(1) + "\n    " + include, read(p))
        if not n:
            restore()
            sys.exit("ERROR: blok server tidak ditemukan di " + p)
        write(p, t)

test = subprocess.run(["nginx", "-t"], capture_output=True, text=True)
if test.returncode != 0:
    restore()
    sys.exit("ERROR: nginx -t gagal, file dikembalikan.\n" + test.stderr)
subprocess.run(["systemctl", "reload", "nginx"], check=True)
write(cfg_file, json.dumps(cfg, indent=2))
os.chmod(cfg_file, 0o600)
print("OK: %s | mode serangan %s | %d entri proxy" % (action, "AKTIF" if cfg["attack"] else "mati", len(entries()) if cfg["block_list"] else 0))
PY

if [[ "$ACTION" == install ]]; then
    [[ "$(readlink -f "$0")" == "$SELF" ]] || install -m 700 "$0" "$SELF"
    printf '[Unit]\nDescription=Perbarui daftar antiproxy\nAfter=network-online.target\n\n[Service]\nType=oneshot\nExecStart=%s update\n' "$SELF" > "$UNITDIR/antiproxy.service"
    printf '[Unit]\nDescription=Jadwal antiproxy\n\n[Timer]\nOnBootSec=10min\nOnUnitActiveSec=6h\n\n[Install]\nWantedBy=timers.target\n' > "$UNITDIR/antiproxy.timer"
    systemctl daemon-reload
    systemctl enable --now antiproxy.timer >/dev/null 2>&1 || echo "PERINGATAN: jadwal pembaruan gagal diaktifkan."
elif [[ "$ACTION" == uninstall ]]; then
    systemctl disable --now antiproxy.timer >/dev/null 2>&1 || true
    rm -f "$UNITDIR/antiproxy.service" "$UNITDIR/antiproxy.timer" "$SELF"
    systemctl daemon-reload
fi
RXMOD_ANTIPROXY
chown root:root "$CAPTCHA_DIR/antiproxy.sh"
chmod 755 "$CAPTCHA_DIR/antiproxy.sh"

# ===== antikillssh.sh =====
cat > "$CAPTCHA_DIR/antikill.sh" <<'RXMOD_ANTIKILL'
#!/usr/bin/env bash
# SSH GUARD - Anti Kill SSH + Anti Brute Force / Password Acak (1 file, mandiri)
#
# Pakai:
#   bash ssh-guard.sh install            pasang semua proteksi
#   bash ssh-guard.sh uninstall          lepas semua proteksi
#   bash ssh-guard.sh status             lihat kondisi
#   bash ssh-guard.sh whitelist <IP>     tambah IP tepercaya (tidak dibatasi/di-ban)
#   bash ssh-guard.sh unban <IP>         buka ban IP
#   bash ssh-guard.sh pause | resume     jeda watchdog (saat maintenance sshd)
#
# Lapisan proteksi:
#   1. Firewall (iptables/ip6tables): batasi koneksi baru & koneksi bersamaan per IP
#      -> flood ditolak di kernel, sshd tidak ikut terbebani.
#   2. sshd: MaxStartups/PerSource*, MaxAuthTries, LoginGraceTime (batasi login belum
#      terautentikasi), opsional matikan password login / batasi user.
#   3. fail2ban (mode aggressive): ban IP yang gagal login atau coba user acak,
#      ban makin lama untuk pelanggar berulang + jail recidive.
#   4. Anti Kill: systemd Restart=always, OOMScoreAdjust, watchdog timer 30 detik,
#      pulihkan konfigurasi sshd terakhir yang valid jika sshd mati karena config rusak.
#
# Variabel (opsional, contoh: PASSWORD_AUTH=off bash ssh-guard.sh install):
#   WHITELIST      IP/CIDR tepercaya dipisah spasi (IP sesi SSH kamu otomatis ditambahkan)
#   RATE_NEW       koneksi baru per IP per menit ke port SSH      (default 12)
#   BURST_NEW      lonjakan yang diizinkan                         (default 20)
#   MAX_CONN       koneksi SSH bersamaan per IP                    (default 10)
#   MAX_RETRY      gagal login sebelum di-ban                      (default 3)
#   FINDTIME       jendela hitung gagal login, detik               (default 600)
#   BANTIME        lama ban pertama, detik                         (default 3600)
#   PASSWORD_AUTH  keep (default) | off = hanya SSH key (hanya jika key sudah ada)
#   ALLOW_USERS    daftar user yang boleh login SSH (kosong = tidak dibatasi)
#   WATCHDOG       1 (default) = aktifkan Anti Kill
set -Eeuo pipefail

WHITELIST="${WHITELIST:-114.10.134.224 68.183.228.145 168.144.129.131}"
RATE_NEW="${RATE_NEW:-12}"
BURST_NEW="${BURST_NEW:-20}"
MAX_CONN="${MAX_CONN:-10}"
MAX_RETRY="${MAX_RETRY:-3}"
FINDTIME="${FINDTIME:-600}"
BANTIME="${BANTIME:-3600}"
PASSWORD_AUTH="${PASSWORD_AUTH:-keep}"
ALLOW_USERS="${ALLOW_USERS:-}"
WATCHDOG="${WATCHDOG:-1}"

CONF_DIR="${CONF_DIR:-/etc/ssh-guard}"
SSHD_DIR="${SSHD_DIR:-/etc/ssh}"
F2B_DIR="${F2B_DIR:-/etc/fail2ban}"
SYSD_DIR="${SYSD_DIR:-/etc/systemd/system}"
SBIN="${SBIN:-/usr/local/sbin}"
TS="$(date +%Y%m%d_%H%M%S)"

SSHD_DROPIN="$SSHD_DIR/sshd_config.d/00-ssh-guard.conf"
INCLUDE_MARK="# ssh-guard include"
JAIL="$F2B_DIR/jail.d/ssh-guard.conf"
SELF="$SBIN/ssh-guard"

msg()  { echo "$*"; }
warn() { echo "PERINGATAN: $*" >&2; }
die()  { echo -e "ERROR: $*" >&2; exit 1; }

[[ "$EUID" -eq 0 ]] || die "Jalankan sebagai root."
ACTION="${1:-install}"

# ---------- validasi input ----------
for v in RATE_NEW BURST_NEW MAX_CONN MAX_RETRY FINDTIME BANTIME; do
    [[ "${!v}" =~ ^[1-9][0-9]*$ ]] || die "$v harus berupa angka > 0 (nilai: ${!v})."
done
[[ "$PASSWORD_AUTH" == keep || "$PASSWORD_AUTH" == off ]] || die "PASSWORD_AUTH harus keep atau off."
[[ -z "$ALLOW_USERS" || "$ALLOW_USERS" =~ ^[A-Za-z0-9._@\ -]+$ ]] || die "ALLOW_USERS berisi karakter tidak valid."

valid_ip() { [[ "$1" =~ ^[0-9A-Fa-f:.]+(/[0-9]{1,3})?$ ]] && [[ "$1" == *.* || "$1" == *:* ]]; }

# ---------- deteksi ----------
detect_unit() {
    if systemctl list-unit-files ssh.service 2>/dev/null | grep -q '^ssh\.service'; then echo ssh
    elif systemctl list-unit-files sshd.service 2>/dev/null | grep -q '^sshd\.service'; then echo sshd
    else echo ""; fi
}

detect_ports() {
    local p
    p="$(sshd -T 2>/dev/null | awk '$1=="port"{print $2}' | sort -un | head -n 5 | tr '\n' ' ')"
    p="${p% }"
    echo "${p:-22}"
}

current_ip() {
    local ip="${SSH_CONNECTION:-}"
    ip="${ip%% *}"
    [[ -n "$ip" ]] || ip="$(who -m 2>/dev/null | sed -n 's/.*(\(.*\)).*/\1/p' | head -n1)"
    if valid_ip "${ip:-}"; then echo "$ip"; fi
}

ssh_ver_ge() {  # ssh_ver_ge MAJOR MINOR
    local M m
    read -r M m < <(ssh -V 2>&1 | sed -n 's/.*OpenSSH_\([0-9]*\)\.\([0-9]*\).*/\1 \2/p') || true
    [[ -n "${M:-}" ]] || return 1
    (( M > $1 || (M == $1 && m >= $2) ))
}

has_ssh_keys() {
    local f
    for f in /root/.ssh/authorized_keys /home/*/.ssh/authorized_keys; do
        [[ -s "$f" ]] && grep -qE '^(ssh-|ecdsa-|sk-)' "$f" 2>/dev/null && return 0
    done
    return 1
}

write_whitelist() {  # menulis ulang whitelist (unik, tervalidasi)
    local f="$CONF_DIR/whitelist" tmp ip
    tmp="$(mktemp)"
    { [[ -f "$f" ]] && cat "$f"; for ip in "$@"; do echo "$ip"; done; } | while read -r ip; do
        [[ -z "$ip" || "$ip" == \#* ]] && continue
        valid_ip "$ip" && echo "$ip"
    done | sort -u > "$tmp"
    install -m 600 "$tmp" "$f"; rm -f "$tmp"
}

# ---------- fail2ban jail ----------
write_f2b() {
    local ports ign logsrc="" backend="auto"
    # shellcheck disable=SC1090
    . "$CONF_DIR/ssh-guard.conf"
    ports="$(echo "$PORTS" | tr ' ' ',')"
    ign="127.0.0.1/8 ::1 $(grep -vE '^\s*(#|$)' "$CONF_DIR/whitelist" | tr '\n' ' ')"
    if [[ -f /var/log/auth.log ]]; then logsrc="logpath = /var/log/auth.log"
    elif [[ -f /var/log/secure ]]; then logsrc="logpath = /var/log/secure"
    else backend="systemd"; fi
    mkdir -p "$(dirname "$JAIL")"
    cat > "$JAIL" <<F2B
[sshd]
enabled = true
mode = aggressive
port = $ports
backend = $backend
$logsrc
maxretry = $MAX_RETRY
findtime = $FINDTIME
bantime = $BANTIME
bantime.increment = true
bantime.factor = 4
bantime.maxtime = 1w
ignoreip = $ign

[recidive]
enabled = true
backend = auto
logpath = /var/log/fail2ban.log
banaction = %(banaction_allports)s
maxretry = 3
findtime = 1d
bantime = 1w
ignoreip = $ign
F2B
    [[ -f /var/log/fail2ban.log ]] || sed -i '/^\[recidive\]/,$d' "$JAIL"
}

reload_f2b() {
    command -v fail2ban-client >/dev/null || return 0
    if fail2ban-client -t >/dev/null 2>&1; then
        systemctl enable fail2ban >/dev/null 2>&1 || true
        systemctl restart fail2ban || warn "fail2ban gagal start (cek: journalctl -u fail2ban)."
    else
        rm -f "$JAIL"
        warn "konfigurasi fail2ban tidak valid, jail dibatalkan (proteksi firewall & sshd tetap aktif)."
    fi
}

# ============================================================
# STATUS / WHITELIST / UNBAN / PAUSE
# ============================================================
case "$ACTION" in
    status)
        UNIT="$(detect_unit)"
        echo "== sshd =="; echo "unit: ${UNIT:-?} ($(systemctl is-active "${UNIT:-ssh}" 2>/dev/null || echo ?))"
        sshd -t 2>&1 && echo "konfigurasi sshd: valid"
        echo "== firewall (chain SSHGUARD) =="; iptables -w 5 -S SSHGUARD 2>/dev/null || echo "(tidak aktif)"
        echo "== fail2ban sshd =="; fail2ban-client status sshd 2>/dev/null || echo "(tidak aktif)"
        echo "== watchdog =="; systemctl is-active ssh-guard-watchdog.timer 2>/dev/null || echo "(tidak aktif)"
        [[ -e "$CONF_DIR/pause" ]] && echo "watchdog DIJEDA (ssh-guard resume untuk melanjutkan)"
        echo "== whitelist =="; cat "$CONF_DIR/whitelist" 2>/dev/null || true
        exit 0 ;;
    whitelist)
        ip="${2:-}"; valid_ip "$ip" || die "Pakai: $0 whitelist <IP atau CIDR>"
        [[ -f "$CONF_DIR/ssh-guard.conf" ]] || die "ssh-guard belum terpasang."
        write_whitelist "$ip"
        "$SBIN/ssh-guard-fw" apply || true
        write_f2b; reload_f2b
        msg "IP $ip ditambahkan ke whitelist."; exit 0 ;;
    unban)
        ip="${2:-}"; valid_ip "$ip" || die "Pakai: $0 unban <IP>"
        for j in sshd recidive; do fail2ban-client set "$j" unbanip "$ip" 2>/dev/null || true; done
        msg "Ban untuk $ip dibuka (jika ada)."; exit 0 ;;
    pause)  mkdir -p "$CONF_DIR"; touch "$CONF_DIR/pause"; msg "Watchdog dijeda."; exit 0 ;;
    resume) rm -f "$CONF_DIR/pause"; msg "Watchdog dilanjutkan."; exit 0 ;;
    install|uninstall) ;;
    *) die "Pakai: $0 [install|uninstall|status|whitelist IP|unban IP|pause|resume]" ;;
esac

command -v systemctl >/dev/null || die "systemd tidak ditemukan."
command -v sshd >/dev/null || [[ -x /usr/sbin/sshd ]] || die "OpenSSH server belum terpasang."
export PATH="$PATH:/usr/sbin:/sbin"
UNIT="$(detect_unit)"
[[ -n "$UNIT" ]] || die "unit ssh/sshd tidak ditemukan."

# ============================================================
# UNINSTALL
# ============================================================
if [[ "$ACTION" == uninstall ]]; then
    systemctl disable --now ssh-guard-watchdog.timer >/dev/null 2>&1 || true
    "$SBIN/ssh-guard-fw" clear 2>/dev/null || true
    systemctl disable --now ssh-guard-fw.service >/dev/null 2>&1 || true
    rm -f "$SYSD_DIR"/ssh-guard-fw.service "$SYSD_DIR"/ssh-guard-watchdog.service "$SYSD_DIR"/ssh-guard-watchdog.timer
    rm -f "$SYSD_DIR/$UNIT.service.d/ssh-guard.conf"
    rmdir "$SYSD_DIR/$UNIT.service.d" 2>/dev/null || true
    systemctl daemon-reload

    if [[ -f "$SSHD_DROPIN" || -f "$SSHD_DIR/sshd_config" ]]; then
        cp -a "$SSHD_DIR/sshd_config" "/tmp/sshd_config.guard.$TS" 2>/dev/null || true
        rm -f "$SSHD_DROPIN"
        sed -i "/$INCLUDE_MARK/,+1d" "$SSHD_DIR/sshd_config" 2>/dev/null || true
        if sshd -t 2>/dev/null; then
            systemctl reload "$UNIT" 2>/dev/null || true
        else
            cp -a "/tmp/sshd_config.guard.$TS" "$SSHD_DIR/sshd_config" 2>/dev/null || true
            warn "sshd -t gagal setelah uninstall, konfigurasi dikembalikan (cek manual)."
        fi
    fi
    rm -f "$JAIL"
    command -v fail2ban-client >/dev/null && systemctl restart fail2ban 2>/dev/null || true
    rm -f "$SBIN/ssh-guard-fw" "$SBIN/ssh-guard-watch" "$SELF"
    rm -rf "$CONF_DIR"
    msg "Selesai: SSH Guard dilepas. (Backup konfigurasi lama tetap ada di /root/ssh-guard-backup-*)"
    exit 0
fi

# ============================================================
# INSTALL
# ============================================================
sshd -t 2>/dev/null || die "konfigurasi sshd saat ini sudah tidak valid. Perbaiki dulu (sshd -t)."

PORTS="$(detect_ports)"
for p in $PORTS; do [[ "$p" =~ ^[0-9]+$ ]] || die "port SSH tidak valid: $p"; done
CUR_IP="$(current_ip || true)"

msg "Memasang SSH Guard (unit: $UNIT, port: $PORTS${CUR_IP:+, IP sesi kamu $CUR_IP di-whitelist})"

# paket
need=()
command -v iptables >/dev/null || need+=(iptables)
command -v fail2ban-client >/dev/null || need+=(fail2ban)
if ((${#need[@]})); then
    apt-get install -y "${need[@]}" >/dev/null 2>&1 || warn "gagal memasang: ${need[*]} (bagian terkait dilewati)."
fi

# lepas pemasangan lama bila ada (agar bisa dijalankan berulang)
[[ -x "$SBIN/ssh-guard-fw" ]] && "$SBIN/ssh-guard-fw" clear 2>/dev/null || true

BACKUP="/root/ssh-guard-backup-$TS"
mkdir -p "$BACKUP"; chmod 700 "$BACKUP"
cp -a "$SSHD_DIR/sshd_config" "$BACKUP/" 
[[ -d "$SSHD_DIR/sshd_config.d" ]] && cp -a "$SSHD_DIR/sshd_config.d" "$BACKUP/" || true

mkdir -p "$CONF_DIR"; chmod 700 "$CONF_DIR"
write_whitelist $WHITELIST ${CUR_IP:+"$CUR_IP"}

SOCKET=""
systemctl is-active --quiet ssh.socket 2>/dev/null && SOCKET="ssh.socket" || true
cat > "$CONF_DIR/ssh-guard.conf" <<CONF
UNIT="$UNIT"
SOCKET="$SOCKET"
PORTS="$PORTS"
RATE_NEW="$RATE_NEW"
BURST_NEW="$BURST_NEW"
MAX_CONN="$MAX_CONN"
MAX_RETRY="$MAX_RETRY"
FINDTIME="$FINDTIME"
BANTIME="$BANTIME"
CONF
chmod 600 "$CONF_DIR/ssh-guard.conf"

# ---------- 1. sshd ----------
rollback_sshd() {
    cp -a "$BACKUP/sshd_config" "$SSHD_DIR/sshd_config"
    rm -f "$SSHD_DROPIN"
}

mkdir -p "$SSHD_DIR/sshd_config.d"
if ! grep -qiE '^\s*Include\s+.*sshd_config\.d' "$SSHD_DIR/sshd_config"; then
    sed -i "1i $INCLUDE_MARK\nInclude $SSHD_DIR/sshd_config.d/*.conf" "$SSHD_DIR/sshd_config"
fi

{
    echo "# dibuat oleh ssh-guard (nilai pertama di sshd yang berlaku, jadi file ini diberi prefix 00)"
    echo "MaxAuthTries 3"
    echo "LoginGraceTime 20"
    echo "MaxStartups 10:30:40"
    echo "MaxSessions 10"
    echo "ClientAliveInterval 60"
    echo "ClientAliveCountMax 3"
    echo "PermitEmptyPasswords no"
    echo "UseDNS no"
    if ssh_ver_ge 8 7; then
        echo "PerSourceNetBlockSize 32:64"
        echo "PerSourceMaxStartups 4"
    fi
    if ssh_ver_ge 9 8; then
        echo "PerSourcePenalties crash:90s authfail:10m noauth:30s grace-exceeded:2m max:1h min:1m"
    fi
    if [[ "$PASSWORD_AUTH" == off ]]; then
        if has_ssh_keys; then
            echo "PasswordAuthentication no"
            if ssh_ver_ge 8 7; then echo "KbdInteractiveAuthentication no"; else echo "ChallengeResponseAuthentication no"; fi
            echo "PermitRootLogin prohibit-password"
        else
            warn "PASSWORD_AUTH=off dibatalkan: belum ada SSH key (authorized_keys) di server. Login password tetap aktif agar kamu tidak terkunci."
        fi
    fi
    if [[ -n "$ALLOW_USERS" ]]; then
        echo "AllowUsers $ALLOW_USERS"
    fi
} > "$SSHD_DROPIN"
chmod 644 "$SSHD_DROPIN"

if ! sshd -t 2>"/tmp/sshd-guard-err.$TS"; then
    err="$(cat "/tmp/sshd-guard-err.$TS")"
    rollback_sshd
    die "konfigurasi sshd baru ditolak, dikembalikan:\n$err"
fi
systemctl reload "$UNIT" 2>/dev/null || warn "reload sshd gagal (sesi lama tetap aman)."

# snapshot konfigurasi valid terakhir (dipakai watchdog untuk pemulihan)
rm -rf "$CONF_DIR/good"; mkdir -p "$CONF_DIR/good"
cp -a "$SSHD_DIR/sshd_config" "$CONF_DIR/good/"
cp -a "$SSHD_DIR/sshd_config.d" "$CONF_DIR/good/"

# ---------- 2. Anti Kill: systemd drop-in ----------
if [[ "$WATCHDOG" == 1 ]]; then
    mkdir -p "$SYSD_DIR/$UNIT.service.d"
    cat > "$SYSD_DIR/$UNIT.service.d/ssh-guard.conf" <<'DROP'
[Unit]
StartLimitIntervalSec=0

[Service]
Restart=always
RestartSec=2
OOMScoreAdjust=-1000
DROP
    systemctl daemon-reload
    # proses sshd yang sedang berjalan ikut dilindungi dari OOM killer (tanpa restart)
    pid="$(systemctl show -p MainPID --value "$UNIT" 2>/dev/null || echo 0)"
    [[ "$pid" =~ ^[0-9]+$ && "$pid" -gt 1 && -w "/proc/$pid/oom_score_adj" ]] && echo -1000 > "/proc/$pid/oom_score_adj" 2>/dev/null || true
fi

# ---------- 3. Firewall helper ----------
cat > "$SBIN/ssh-guard-fw" <<'FWSH'
#!/usr/bin/env bash
# dibuat oleh ssh-guard: pasang / lepas aturan firewall SSH
set -u
CONF="@CONF@"
# shellcheck disable=SC1090,SC1091
. "$CONF/ssh-guard.conf"
CH=SSHGUARD

drop_jumps() {
    local ipt="$1" p i
    for p in $PORTS; do
        for i in 1 2 3 4 5; do "$ipt" -w 5 -D INPUT -p tcp --dport "$p" -j "$CH" 2>/dev/null || break; done
    done
}

apply_one() {
    local ipt="$1" fam="$2" mask ip p
    command -v "$ipt" >/dev/null || return 0
    [[ "$fam" == 4 ]] && mask=32 || mask=64
    "$ipt" -w 5 -N "$CH" 2>/dev/null || true
    drop_jumps "$ipt"
    "$ipt" -w 5 -F "$CH"
    "$ipt" -w 5 -A "$CH" -i lo -j RETURN
    while read -r ip; do
        [[ -z "$ip" || "$ip" == \#* ]] && continue
        if [[ "$fam" == 6 && "$ip" == *:* ]] || [[ "$fam" == 4 && "$ip" != *:* ]]; then
            "$ipt" -w 5 -A "$CH" -s "$ip" -j RETURN
        fi
    done < "$CONF/whitelist"
    # koneksi bersamaan per IP (IPv6 dihitung per /64 supaya tidak bisa ganti-ganti alamat)
    "$ipt" -w 5 -A "$CH" -p tcp --syn -m connlimit --connlimit-above "$MAX_CONN" --connlimit-mask "$mask" -j DROP
    # laju koneksi baru per IP
    "$ipt" -w 5 -A "$CH" -p tcp --syn -m hashlimit --hashlimit-above "${RATE_NEW}/min" --hashlimit-burst "$BURST_NEW" \
        --hashlimit-mode srcip --hashlimit-srcmask "$mask" --hashlimit-name "sshg$fam" --hashlimit-htable-expire 120000 -j DROP
    for p in $PORTS; do
        "$ipt" -w 5 -I INPUT 1 -p tcp --dport "$p" -j "$CH"
    done
}

clear_one() {
    local ipt="$1"
    command -v "$ipt" >/dev/null || return 0
    drop_jumps "$ipt"
    "$ipt" -w 5 -F "$CH" 2>/dev/null || true
    "$ipt" -w 5 -X "$CH" 2>/dev/null || true
}

case "${1:-apply}" in
    apply) apply_one iptables 4; apply_one ip6tables 6 ;;
    clear) clear_one iptables; clear_one ip6tables ;;
    *) echo "pakai: $0 [apply|clear]"; exit 2 ;;
esac
exit 0
FWSH
sed -i "s|@CONF@|$CONF_DIR|g" "$SBIN/ssh-guard-fw"
chmod 755 "$SBIN/ssh-guard-fw"

cat > "$SYSD_DIR/ssh-guard-fw.service" <<UNITF
[Unit]
Description=SSH Guard firewall (rate limit per IP)
After=network-pre.target
Before=network.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=$SBIN/ssh-guard-fw apply
ExecStop=$SBIN/ssh-guard-fw clear

[Install]
WantedBy=multi-user.target
UNITF

# ---------- 4. Watchdog ----------
cat > "$SBIN/ssh-guard-watch" <<'WSH'
#!/usr/bin/env bash
# dibuat oleh ssh-guard: pastikan sshd selalu hidup & mendengarkan
set -u
CONF="@CONF@"
SSHD_DIR="@SSHD@"
[[ -e "$CONF/pause" ]] && exit 0
# shellcheck disable=SC1090,SC1091
. "$CONF/ssh-guard.conf"
log() { logger -t ssh-guard "$*" 2>/dev/null || true; echo "$*"; }

restore_good() {
    [[ -f "$CONF/good/sshd_config" ]] || return 1
    cp -a "$CONF/good/sshd_config" "$SSHD_DIR/sshd_config"
    rm -rf "$SSHD_DIR/sshd_config.d"
    [[ -d "$CONF/good/sshd_config.d" ]] && cp -a "$CONF/good/sshd_config.d" "$SSHD_DIR/sshd_config.d"
    sshd -t 2>/dev/null
}

if [[ -n "$SOCKET" ]]; then
    systemctl is-active --quiet "$SOCKET" || { log "$SOCKET mati, dihidupkan lagi"; systemctl start "$SOCKET"; }
fi

if [[ -z "$SOCKET" ]] && ! systemctl is-active --quiet "$UNIT"; then
    if ! sshd -t 2>/dev/null; then
        log "konfigurasi sshd rusak, memulihkan konfigurasi valid terakhir"
        restore_good || log "pemulihan konfigurasi gagal, cek manual (sshd -t)"
    fi
    systemctl reset-failed "$UNIT" 2>/dev/null
    if systemctl start "$UNIT"; then log "$UNIT mati, berhasil dihidupkan lagi"; else log "$UNIT gagal dihidupkan"; fi
    exit 0
fi

# aktif tetapi tidak mendengarkan di port
if [[ -z "$SOCKET" ]]; then
    for p in $PORTS; do
        if ! ss -H -ltn "sport = :$p" 2>/dev/null | grep -q .; then
            log "sshd tidak mendengarkan di port $p, restart"
            systemctl restart "$UNIT"
            exit 0
        fi
    done
fi

# simpan konfigurasi valid terbaru sebagai titik pemulihan
if sshd -t 2>/dev/null && ! diff -rq "$SSHD_DIR/sshd_config" "$CONF/good/sshd_config" >/dev/null 2>&1; then
    rm -rf "$CONF/good"; mkdir -p "$CONF/good"
    cp -a "$SSHD_DIR/sshd_config" "$CONF/good/"
    [[ -d "$SSHD_DIR/sshd_config.d" ]] && cp -a "$SSHD_DIR/sshd_config.d" "$CONF/good/"
fi
exit 0
WSH
sed -i "s|@CONF@|$CONF_DIR|g; s|@SSHD@|$SSHD_DIR|g" "$SBIN/ssh-guard-watch"
chmod 755 "$SBIN/ssh-guard-watch"

cat > "$SYSD_DIR/ssh-guard-watchdog.service" <<UNITW
[Unit]
Description=SSH Guard watchdog

[Service]
Type=oneshot
ExecStart=$SBIN/ssh-guard-watch
UNITW

cat > "$SYSD_DIR/ssh-guard-watchdog.timer" <<'UNITT'
[Unit]
Description=SSH Guard watchdog (tiap 30 detik)

[Timer]
OnBootSec=30s
OnUnitActiveSec=30s
AccuracySec=5s

[Install]
WantedBy=timers.target
UNITT

systemctl daemon-reload
systemctl enable ssh-guard-fw.service >/dev/null 2>&1 || true
systemctl restart ssh-guard-fw.service || warn "firewall SSH gagal diterapkan (cek: journalctl -u ssh-guard-fw)."
if [[ "$WATCHDOG" == 1 ]]; then
    systemctl enable --now ssh-guard-watchdog.timer >/dev/null 2>&1 || warn "watchdog timer gagal diaktifkan."
fi

# ---------- 5. fail2ban ----------
if command -v fail2ban-client >/dev/null; then
    write_f2b
    reload_f2b
else
    warn "fail2ban tidak terpasang: ban otomatis dilewati (firewall & sshd tetap aktif)."
fi

# salin diri agar perintah whitelist/unban/status/pause tersedia
if [[ "$(readlink -f "$0" 2>/dev/null)" != "$(readlink -f "$SELF" 2>/dev/null)" ]]; then
    install -m 755 "$0" "$SELF" 2>/dev/null || true
fi

echo
echo "SSH Guard terpasang."
echo "  Firewall : maks ${MAX_CONN} koneksi bersamaan & ${RATE_NEW}/menit koneksi baru per IP (port: $PORTS)"
echo "  sshd     : MaxAuthTries 3, LoginGraceTime 20s, MaxStartups 10:30:40"
echo "  fail2ban : ban setelah ${MAX_RETRY} gagal login dalam ${FINDTIME}s (ban bertambah lama untuk pelanggar berulang)"
[[ "$WATCHDOG" == 1 ]] && echo "  Anti Kill: Restart=always + watchdog tiap 30 detik + pemulihan config otomatis"
echo "  Backup   : $BACKUP"
echo
echo "Perintah: ssh-guard status | whitelist <IP> | unban <IP> | pause | resume"
echo "PENTING : jangan tutup sesi SSH ini sebelum membuka sesi baru dan memastikan login masih bisa."
RXMOD_ANTIKILL
chown root:root "$CAPTCHA_DIR/antikill.sh"
chmod 755 "$CAPTCHA_DIR/antikill.sh"

# modul yang sudah terpasang manual tetap dianggap aktif (tidak dilepas diam-diam)
python3 - "$GUARD_DIR/config.json" <<'RXSEED'
import json, os, sys
path = sys.argv[1]
cfg = json.load(open(path))
for key, mark in (("layer7", "/etc/nginx/conf.d/layer7-guard.conf"),
                  ("layer4", "/etc/systemd/system/layer4-guard.service"),
                  ("antiproxy", "/etc/nginx/conf.d/antiproxy.conf"),
                  ("antikill", "/etc/ssh-guard/ssh-guard.conf")):
    cfg.setdefault(key, os.path.exists(mark))
with open(path, "w") as f:      # tulis di tempat: pemilik dan izin file tetap
    json.dump(cfg, f)
RXSEED

printf '%s' "$PTERO/public" > "$GUARD_DIR/public_dir"
chmod 644 "$GUARD_DIR/public_dir"

if [[ "$GUARD_OK" -eq 1 ]]; then
cat > "${GUARD_BIN}.new" <<'RXGUARDPY'
#!/usr/bin/env python3
# Rexzzy Guard - CAPTCHA + monitor live (HTTP, jaringan, serangan, SSH, sistem). Berjalan sebagai root.
# Panel (www-data) hanya menulis config.json dan queue.txt; semua perintah divalidasi di sini.
import collections
import fcntl
import glob
import grp
import ipaddress
import json
import os
import re
import shutil
import signal
import socket
import struct
import subprocess
import sys
import tempfile
import time

BASE = os.environ.get("RX_BASE", "/var/lib/rexzzy-guard")
CFG_FILE = BASE + "/config.json"
QUEUE_FILE = BASE + "/queue.txt"
STATE_FILE = BASE + "/state.json"
BANS_FILE = BASE + "/bans.json"
TOTALS_FILE = BASE + "/totals.json"
EVENTS_FILE = BASE + "/attacks.json"
PUBLIC_FILE = BASE + "/public_dir"
LOG_GLOB = os.environ.get("RX_LOG", "/var/log/nginx/rexzzy-access.log")
CAPTCHA_SH = "/usr/local/share/rexzzy-guard/captcha.sh"
CAPTCHA_MARK = b"REXZZY_CAPTCHA_V1"
CH_RAW = "REXZZY_RAW"

TICK = 2              # detik: penyegaran data live
SCAN_EVERY = 6        # detik: pemindaian koneksi per IP
HISTORY = 150         # titik grafik (150 x 2 dtk = 5 menit)
SUS_CONNS = 120
SUS_SYN = 25
SUS_RPM = 600         # request HTTP per IP per menit
# ambang deteksi serangan: (waspada, diserang)
THRESHOLDS = {
    "rps": (50, 200, "request HTTP/detik"),
    "pps": (5000, 20000, "paket masuk/detik"),
    "syn": (50, 200, "koneksi half-open (SYN)"),
    "udp_ps": (2000, 10000, "datagram UDP/detik"),
    "mbps": (100, 400, "Mbit/detik masuk"),
}
WANT_UNITS = ["wings", "nginx", "mariadb", "mysql", "redis-server", "redis", "pteroq", "ssh", "sshd"]
PRIVATE_NETS = ["10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16", "127.0.0.0/8"]


def log(msg):
    print(msg, flush=True)


class Result(object):
    def __init__(self, code=1, out="", err=""):
        self.returncode = code
        self.stdout = out
        self.stderr = err


def run(cmd, timeout=15, data=None, env=None):
    try:
        r = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, input=data, env=env)
        return Result(r.returncode, r.stdout, r.stderr)
    except Exception as e:  # noqa
        return Result(1, "", str(e))


# ---------------------------------------------------------------- file helper

def read_json(path, default):
    try:
        fd = os.open(path, os.O_RDONLY | os.O_NOFOLLOW)
        with os.fdopen(fd, "r") as f:
            raw = f.read(1 << 20)
        value = json.loads(raw)
        return value if isinstance(value, type(default)) else default
    except Exception:  # noqa
        return default


def write_atomic(path, obj, mode=0o644, group=None):
    fd, tmp = tempfile.mkstemp(dir=BASE, prefix=".tmp-")
    try:
        with os.fdopen(fd, "w") as f:
            json.dump(obj, f)
        if group is not None:
            os.chown(tmp, -1, group)
        os.chmod(tmp, mode)
        os.replace(tmp, path)
    except Exception as e:  # noqa
        log("gagal menulis %s: %s" % (path, e))
        try:
            os.unlink(tmp)
        except OSError:
            pass


def read_text(path):
    try:
        with open(path) as f:
            return f.read()
    except OSError:
        return ""


def parse_ip(value):
    try:
        ip = ipaddress.ip_address(str(value).strip())
    except ValueError:
        return None
    return ip if ip.version == 4 else None


def load_cfg():
    raw = read_json(CFG_FILE, {})
    cfg = {k: bool(raw.get(k, False)) for k in ("proxy", "captcha")}
    cfg["mods"] = {k: bool(raw[k]) for k in MODULES if k in raw}
    wl = set()
    for key in ("whitelist", "node_ips"):
        items = raw.get(key)
        if isinstance(items, list):
            for s in items[:300]:
                ip = parse_ip(s)
                if ip:
                    wl.add(str(ip))
    cfg["wl"] = wl
    return cfg


def load_bans():
    bans = {}
    for ip, b in read_json(BANS_FILE, {}).items():
        # hanya blokir manual; blokir otomatis sisa versi lama dibuang
        if parse_ip(ip) is None or not isinstance(b, dict) or not b.get("manual"):
            continue
        bans[ip] = {"until": 0, "reason": str(b.get("reason", ""))[:80], "manual": True}
    return bans


# ---------------------------------------------------------------- log HTTP (nginx)

LINE_RE = re.compile(r'^(\S+) \[[^\]]*\] "([A-Z]{1,10}|-) ([^"]*)" (\d{3}) (\d+) (https?) "([^"]*)"')
SELF_PATHS = ("/admin/anti-ddos/live", "/admin/anti-ddos/map-data", "/admin/rexzzy/map-data")
SECRET_RE = re.compile(r"[A-Za-z0-9_\-=.]{32,}")


class HttpWatch(object):
    def __init__(self):
        self.files = {}                       # path -> (inode, posisi)
        self.window = collections.deque()     # (waktu, Counter dict) 60 detik terakhir
        self.recent = collections.deque(maxlen=30)
        self.first = True
        self.found = False

    def _read(self):
        paths = glob.glob(LOG_GLOB)
        self.found = bool(paths)
        for path in paths:
            try:
                st = os.stat(path)
            except OSError:
                continue
            ino, pos = self.files.get(path, (st.st_ino, st.st_size if self.first else 0))
            if ino != st.st_ino or st.st_size < pos:
                pos = 0
            if st.st_size > pos:
                try:
                    with open(path, "rb") as f:
                        f.seek(pos)
                        data = f.read(16 << 20)
                except OSError:
                    continue
                end = data.rfind(b"\n")
                if end >= 0:
                    pos += end + 1
                    for line in data[:end].split(b"\n"):
                        yield line.decode("utf-8", "replace")
                elif len(data) > 65536:
                    pos += len(data)
            self.files[path] = (st.st_ino, pos)
        self.first = False

    def poll(self, now):
        c = {k: collections.Counter() for k in ("n", "status", "method", "ip", "path", "ua")}
        for line in self._read():
            m = LINE_RE.match(line)
            if not m:
                continue
            ip, method, path, status, size, scheme, ua = m.groups()
            if path.split("?", 1)[0] in SELF_PATHS:
                continue
            path = SECRET_RE.sub("***", path.split("?", 1)[0])[:120]
            code = int(status)
            n = c["n"]
            n["req"] += 1
            n[scheme] += 1
            n["bytes"] += int(size)
            n["s%dxx" % (code // 100)] += 1
            if code == 429:
                n["s429"] += 1
            if code == 403:
                n["s403"] += 1
            if "challenge.php" in path:
                n["challenge"] += 1
            c["status"][status] += 1
            c["method"][method] += 1
            c["ip"][ip] += 1
            c["path"][path] += 1
            c["ua"][ua[:100] or "-"] += 1
            self.recent.appendleft({"t": now, "ip": ip, "m": method, "p": path, "s": code, "sc": scheme})
        for k in ("ip", "path", "ua"):       # batasi memori saat flood dengan nilai acak
            if len(c[k]) > 5000:
                c[k] = collections.Counter(dict(c[k].most_common(1000)))
        self.window.append((now, c))
        while self.window and now - self.window[0][0] >= 60:
            self.window.popleft()
        return c["n"]

    def minute(self, key):
        total = collections.Counter()
        for _t, c in self.window:
            total.update(c[key])
        return total


# ---------------------------------------------------------------- penghitung jaringan

def snmp(path):
    out = {}
    lines = read_text(path).splitlines()
    for i in range(0, len(lines) - 1, 2):
        head, vals = lines[i].split(), lines[i + 1].split()
        if head and vals and head[0] == vals[0]:
            for k, v in zip(head[1:], vals[1:]):
                try:
                    out[head[0][:-1] + "." + k] = int(v)
                except ValueError:
                    pass
    return out


def net_counters():
    c = {"rx_bytes": 0, "rx_pkts": 0, "rx_drop": 0, "tx_bytes": 0, "tx_pkts": 0}
    for line in read_text("/proc/net/dev").splitlines()[2:]:
        name, _, data = line.partition(":")
        name = name.strip()
        if name == "lo" or name.startswith(("veth", "docker", "br-", "pterodactyl")):
            continue
        p = data.split()
        if len(p) < 10:
            continue
        c["rx_bytes"] += int(p[0])
        c["rx_pkts"] += int(p[1])
        c["rx_drop"] += int(p[3])
        c["tx_bytes"] += int(p[8])
        c["tx_pkts"] += int(p[9])
    s = snmp("/proc/net/snmp")
    s.update(snmp("/proc/net/netstat"))
    for out, key in (("tcp_in", "Tcp.InSegs"), ("tcp_new", "Tcp.PassiveOpens"), ("tcp_err", "Tcp.InErrs"),
                     ("udp_in", "Udp.InDatagrams"), ("udp_noport", "Udp.NoPorts"), ("udp_err", "Udp.InErrors"),
                     ("icmp_in", "Icmp.InMsgs"), ("syncookies", "TcpExt.SyncookiesSent"),
                     ("listen_drop", "TcpExt.ListenDrops")):
        c[out] = s.get(key, 0)
    return c


def tcp_states():
    names = {"01": "established", "02": "syn_sent", "03": "syn_recv", "06": "time_wait", "08": "close_wait", "0A": "listen"}
    out = {v: 0 for v in names.values()}
    for path in ("/proc/net/tcp", "/proc/net/tcp6"):
        for line in read_text(path).splitlines()[1:]:
            p = line.split()
            if len(p) > 3 and p[3] in names:
                out[names[p[3]]] += 1
    return out


# ---------------------------------------------------------------- sistem

class System(object):
    def __init__(self):
        self.cpu = None

    def poll(self):
        out = {"cpu": 0.0}
        first = read_text("/proc/stat").split("\n", 1)[0].split()[1:9]
        if first:
            vals = [int(x) for x in first]
            total, idle = sum(vals), vals[3] + vals[4]
            if self.cpu and total > self.cpu[0]:
                out["cpu"] = round(100.0 * (1 - float(idle - self.cpu[1]) / (total - self.cpu[0])), 1)
            self.cpu = (total, idle)
        mem = dict(re.findall(r"^(\w+):\s+(\d+)", read_text("/proc/meminfo"), re.M))
        total = int(mem.get("MemTotal", 0))
        out["ram"] = round(100.0 * (total - int(mem.get("MemAvailable", 0))) / total, 1) if total else 0
        try:
            d = shutil.disk_usage("/")
            out["disk"] = round(100.0 * d.used / d.total, 1)
        except OSError:
            out["disk"] = 0
        out["load"] = (read_text("/proc/loadavg").split() or ["0"])[:3]
        out["uptime"] = int(float((read_text("/proc/uptime").split() or ["0"])[0]))
        out["ct"] = int(read_text("/proc/sys/net/netfilter/nf_conntrack_count").strip() or 0)
        out["ct_max"] = int(read_text("/proc/sys/net/netfilter/nf_conntrack_max").strip() or 0)
        return out


_units = {"t": 0, "list": []}


def service_status():
    if time.time() - _units["t"] >= 60:
        r = run(["systemctl", "list-unit-files", "--type=service", "--no-legend", "--no-pager"])
        res = []
        for line in r.stdout.splitlines():
            p = line.split()
            if len(p) < 2 or not p[0].endswith(".service") or p[1] != "enabled":
                continue
            base = p[0][:-8]
            if base in WANT_UNITS or re.match(r"^php[0-9.]*-fpm$", base):
                res.append(base)
        _units["t"] = time.time()
        _units["list"] = sorted(set(res))
    units = _units["list"]
    if not units:
        return []
    states = run(["systemctl", "is-active"] + [u + ".service" for u in units]).stdout.split()
    return [{"name": u, "active": i < len(states) and states[i] in ("active", "activating")} for i, u in enumerate(units)]


# ---------------------------------------------------------------- koneksi per IP

def local_ips():
    ips = set(["127.0.0.1"])
    for m in re.finditer(r"inet (\d+\.\d+\.\d+\.\d+)/", run(["ip", "-4", "-o", "addr"]).stdout):
        ips.add(m.group(1))
    return ips


CT_RE = re.compile(r"^ipv4\s+\d+\s+(\w+)\s+\d+\s+\d+\s+(?:([A-Z_]+)\s+)?src=(\S+)\s+dst=(\S+)\s+sport=(\d+)\s+dport=(\d+)")
_pub = {}


def is_pub(s):
    v = _pub.get(s)
    if v is None:
        ip = parse_ip(s)
        v = bool(ip and ip.is_global)
        if len(_pub) > 200000:
            _pub.clear()
        _pub[s] = v
    return v


def hex_ip(h):
    if len(h) == 8:
        return socket.inet_ntoa(struct.pack("<I", int(h, 16)))
    if len(h) == 32 and h[:24].upper() == "0000000000000000FFFF0000":
        return socket.inet_ntoa(struct.pack("<I", int(h[24:], 16)))
    return None


def scan(local):
    """Hitung koneksi per IP sumber (IP publik saja)."""
    stats = {}

    def add(src, proto, state):
        s = stats.setdefault(src, {"conns": 0, "syn": 0, "udp": 0})
        if proto == "udp":
            s["udp"] += 1
        else:
            s["conns"] += 1
            if state in ("SYN_RECV", "SYN_SENT"):
                s["syn"] += 1

    try:
        with open("/proc/net/nf_conntrack") as f:
            for line in f:
                m = CT_RE.match(line)
                if not m:
                    continue
                proto, state, src = m.group(1), m.group(2), m.group(3)
                if proto == "tcp":
                    if state not in ("ESTABLISHED", "SYN_RECV", "SYN_SENT"):
                        continue
                elif proto != "udp":
                    continue
                if src not in local and is_pub(src):
                    add(src, proto, state)
        return stats
    except OSError:
        stats.clear()

    for path in ("/proc/net/tcp", "/proc/net/tcp6"):
        for line in read_text(path).splitlines()[1:]:
            p = line.split()
            if len(p) < 4 or p[3] not in ("01", "03"):
                continue
            try:
                src = hex_ip(p[2].split(":")[0])
            except (ValueError, IndexError):
                continue
            if src and src not in local and is_pub(src):
                add(src, "tcp", "ESTABLISHED" if p[3] == "01" else "SYN_RECV")
    return stats


# ---------------------------------------------------------------- SSH

WHO_RE = re.compile(r"^(\S+)\s+(\S+)\s+(\d{4}-\d{2}-\d{2}\s+\d{2}:\d{2})\s+(\S+)\s+(\d+)\s*(?:\(([^)]*)\))?")


def list_ssh():
    out = []
    for line in run(["who", "-u"]).stdout.splitlines():
        m = WHO_RE.match(line)
        if not m:
            continue
        user, tty, since, _idle, pid, host = m.groups()
        try:
            with open("/proc/%d/cmdline" % int(pid), "rb") as f:
                cmd = f.read().replace(b"\0", b" ").decode("utf-8", "ignore")
        except OSError:
            continue
        if cmd.startswith("sshd"):
            out.append({"pid": int(pid), "user": user, "tty": tty, "since": since, "ip": host or "-"})
    return out


def kill_ssh(pid):
    if pid not in [s["pid"] for s in list_ssh()]:
        log("killssh %d ditolak: bukan sesi sshd aktif" % pid)
        return
    try:
        os.kill(pid, signal.SIGTERM)
        time.sleep(1)
        if os.path.exists("/proc/%d" % pid):
            os.kill(pid, signal.SIGKILL)
        log("sesi SSH pid %d diputus" % pid)
    except OSError as e:
        log("killssh %d gagal: %s" % (pid, e))


class AuthWatch(object):
    RE = re.compile(r"Failed password for (?:invalid user )?(\S+) from (\d+\.\d+\.\d+\.\d+)")

    def __init__(self):
        self.pos = None
        self.path = None
        self.events = []

    def poll(self, now):
        path = next((p for p in ("/var/log/auth.log", "/var/log/secure") if os.path.exists(p)), None)
        if path:
            try:
                size = os.path.getsize(path)
                if self.path != path or self.pos is None:
                    self.path, self.pos = path, size
                else:
                    if size < self.pos:
                        self.pos = 0
                    if size > self.pos:
                        with open(path, "rb") as f:
                            f.seek(self.pos)
                            data = f.read(min(size - self.pos, 1 << 20))
                        self.pos += len(data)
                        for m in self.RE.finditer(data.decode("utf-8", "ignore")):
                            self.events.append((now, m.group(2)))
            except OSError:
                pass
        self.events = [e for e in self.events if now - e[0] <= 600][-5000:]
        return collections.Counter(ip for _t, ip in self.events)


# ---------------------------------------------------------------- queue dari panel

def process_queue(bans, wl):
    try:
        fd = os.open(QUEUE_FILE, os.O_RDWR | os.O_NOFOLLOW)
    except OSError:
        return False
    try:
        fcntl.flock(fd, fcntl.LOCK_EX)
        data = os.read(fd, 65536).decode("utf-8", "ignore")
        if data:
            os.ftruncate(fd, 0)
    finally:
        os.close(fd)

    changed = False
    for line in data.splitlines()[:200]:
        parts = line.split()
        if not parts:
            continue
        cmd, arg = parts[0], parts[1] if len(parts) > 1 else ""
        ip = parse_ip(arg)
        if cmd == "block" and ip and ip.is_global and str(ip) not in wl:
            bans[str(ip)] = {"until": 0, "reason": "manual (panel)", "manual": True}
            changed = True
        elif cmd == "unblock" and ip and str(ip) in bans:
            del bans[str(ip)]
            changed = True
        elif cmd == "unblockall" and bans:
            bans.clear()
            changed = True
        elif cmd == "killssh" and arg.isdigit():
            kill_ssh(int(arg))
    return changed


# ---------------------------------------------------------------- iptables (hanya blokir manual)

def ipt(args, table="raw"):
    r = run(["iptables", "-w", "5", "-t", table] + args)
    return r.returncode == 0, (r.stderr or "").strip()


def apply_rules(wl, bans, rebuild):
    created, _ = ipt(["-N", CH_RAW])
    ok, _ = ipt(["-C", "PREROUTING", "-j", CH_RAW])
    if not ok:
        ok, e = ipt(["-I", "PREROUTING", "1", "-j", CH_RAW])
        if not ok:
            return False, ["tidak bisa memasang chain blokir: %s" % e[:80]]
        rebuild = True
    if not (rebuild or created):      # jangan reset penghitung DROP tanpa perubahan
        return True, []
    lines = [":%s - [0:0]" % CH_RAW, "-A %s -i lo -j RETURN" % CH_RAW]
    lines += ["-A %s -s %s -j RETURN" % (CH_RAW, n) for n in PRIVATE_NETS + sorted(wl)]
    lines += ["-A %s -s %s -j DROP" % (CH_RAW, ip) for ip in sorted(bans)]
    r = run(["iptables-restore", "--noflush"], timeout=30, data="*raw\n%s\nCOMMIT\n" % "\n".join(lines))
    if r.returncode != 0:
        return False, ["aturan blokir gagal: %s" % (r.stderr or "").strip()[:100]]
    return True, []


def dropped_counters():
    pkts = size = 0
    for line in run(["iptables", "-w", "5", "-t", "raw", "-L", CH_RAW, "-v", "-x", "-n"]).stdout.splitlines():
        p = line.split()
        if len(p) > 3 and p[2] == "DROP":
            pkts += int(p[0])
            size += int(p[1])
    return {"pkts": pkts, "bytes": size}


def remove_chain(table, chain, parent):
    for _ in range(10):
        if not ipt(["-D", parent, "-j", chain], table)[0]:
            break
    ipt(["-F", chain], table)
    ipt(["-X", chain], table)


def cleanup():
    remove_chain("raw", CH_RAW, "PREROUTING")
    remove_chain("filter", "REXZZY_GUARD", "INPUT")   # sisa V1/V2


# ---------------------------------------------------------------- CAPTCHA

_cap = {"t": 0, "err": ""}


def public_dir():
    p = read_text(PUBLIC_FILE).strip()
    return p if p.startswith("/") and os.path.isdir(p) else "/var/www/pterodactyl/public"


def captcha_files(pub):
    try:
        with open(pub + "/index.php", "rb") as f:
            wrapped = CAPTCHA_MARK in f.read(4096)
    except OSError:
        return False, False
    full = wrapped and all(os.path.isfile(pub + "/" + n) for n in ("challenge.php", "rx_lib.php", "index.php.bak"))
    return wrapped, full


def captcha_sync(want, now):
    """Pasang / lepas captcha.sh sesuai config. Juga memasang ulang jika update panel menimpa index.php."""
    pub = public_dir()
    wrapped, full = captcha_files(pub)
    if (full if want else not wrapped):
        _cap["err"] = ""
        return wrapped, ""
    if _cap["err"] and now - _cap["t"] < 60:
        return wrapped, _cap["err"]
    _cap["t"] = now
    if not os.path.isfile(CAPTCHA_SH):
        _cap["err"] = "captcha.sh tidak ada di %s (taruh satu folder dengan pr17.sh lalu jalankan ulang)" % CAPTCHA_SH
        return wrapped, _cap["err"]
    env = dict(os.environ, RX_PUBLIC_DIR=pub)
    r = run(["bash", CAPTCHA_SH, "install" if want else "uninstall"], timeout=60, env=env)
    wrapped, full = captcha_files(pub)
    if (full if want else not wrapped):
        _cap["err"] = ""
        return wrapped, ""
    tail = ((r.stdout or "") + (r.stderr or "")).strip().splitlines()
    _cap["err"] = (tail[-1] if tail else "captcha.sh gagal")[:140]
    log("captcha gagal: %s" % _cap["err"])
    return wrapped, _cap["err"]


# ---------------------------------------------------------------- modul proteksi
# Script modul dijalankan di latar belakang (satu per satu) agar monitor live tidak berhenti.

MOD_DIR = "/usr/local/share/rexzzy-guard"
MODULES = ("layer7", "layer4", "antiproxy", "antikill")
MOD_MARK = {                      # file penanda: modul sedang terpasang
    "layer7": "/etc/nginx/conf.d/layer7-guard.conf",
    "layer4": "/etc/systemd/system/layer4-guard.service",
    "antiproxy": "/etc/nginx/conf.d/antiproxy.conf",
    "antikill": "/etc/ssh-guard/ssh-guard.conf",
}
DEFAULT_WL = ["114.10.134.224", "68.183.228.145", "168.144.129.131"]
L4_CONF = "/etc/layer4.conf"
AP_CONF = "/etc/antiproxy/config.json"
MOD_TIMEOUT = 900
_job = {}                         # name, want, proc, start
_failed = {}                      # name -> (want, pesan)


def mod_whitelist(cfg):
    extra = sorted(ip for ip in cfg["wl"] if parse_ip(ip) and parse_ip(ip).is_global)
    return list(dict.fromkeys(DEFAULT_WL + extra))


def prepare_layer4(wl, proxy):
    """Layer 4 membaca /etc/layer4.conf: gabungkan whitelist panel tanpa menghapus isi lama."""
    text = read_text(L4_CONF) or "# Pengaturan Layer 4 (setelah diubah: systemctl restart layer4-guard)\n"
    old = re.search(r'(?m)^WHITELIST="([^"]*)"', text)
    merged = list(dict.fromkeys((old.group(1).split() if old else []) + wl))
    for key, value in (("WHITELIST", " ".join(merged)), ("BEHIND_CLOUDFLARE", "1" if proxy else "0")):
        line = '%s="%s"' % (key, value)
        text, n = re.subn(r"(?m)^%s=.*$" % key, line, text)
        if not n:
            text = text.rstrip("\n") + "\n" + line + "\n"
    with open(L4_CONF, "w") as f:
        f.write(text)
    os.chmod(L4_CONF, 0o600)


def prepare_antiproxy(wl):
    os.makedirs(os.path.dirname(AP_CONF), exist_ok=True)
    data = read_json(AP_CONF, {})
    data["whitelist"] = list(dict.fromkeys(data.get("whitelist", []) + wl))
    with open(AP_CONF, "w") as f:
        json.dump(data, f, indent=2)
    os.chmod(AP_CONF, 0o600)


# Layer 4.sh tidak punya perintah uninstall, jadi pelepasannya dilakukan di sini
L4_REMOVE = """
systemctl disable --now layer4-update.timer >/dev/null 2>&1
systemctl disable --now layer4-guard >/dev/null 2>&1
bash "$1" stop || exit 1
rm -f /etc/systemd/system/layer4-guard.service /etc/systemd/system/layer4-update.service \\
      /etc/systemd/system/layer4-update.timer /usr/local/sbin/layer4-guard \\
      /etc/sysctl.d/99-layer4.conf /etc/fail2ban/jail.d/layer4.conf
systemctl daemon-reload
command -v fail2ban-client >/dev/null && systemctl restart fail2ban
exit 0
"""


def start_job(name, want, cfg):
    script = "%s/%s.sh" % (MOD_DIR, name)
    if not os.path.isfile(script):
        _failed[name] = (want, "script %s tidak ada, jalankan ulang installer" % script)
        return
    wl = mod_whitelist(cfg)
    env = dict(os.environ, DEBIAN_FRONTEND="noninteractive")
    if name in ("layer7", "antikill"):
        env["WHITELIST"] = " ".join(wl)
    if name == "layer7":
        env["BEHIND_CLOUDFLARE"] = "1" if cfg["proxy"] else "0"
    if want and name == "layer4":
        prepare_layer4(wl, cfg["proxy"])
    if want and name == "antiproxy":
        prepare_antiproxy(wl)
    cmd = ["bash", script, "install" if want else "uninstall"]
    if name == "layer4" and not want:
        cmd = ["bash", "-c", L4_REMOVE, "l4-remove", script]
    with open("%s/mod-%s.log" % (BASE, name), "w") as out:
        proc = subprocess.Popen(cmd, stdin=subprocess.DEVNULL, stdout=out, stderr=subprocess.STDOUT,
                                env=env, start_new_session=True)
    _job.update(name=name, want=want, proc=proc, start=time.time())
    log("modul %s: %s dimulai" % (name, "install" if want else "uninstall"))


def finish_job():
    name, want, proc = _job["name"], _job["want"], _job["proc"]
    code = proc.poll()
    if code is None:
        if time.time() - _job["start"] < MOD_TIMEOUT:
            return
        os.killpg(proc.pid, signal.SIGKILL)
        proc.wait()
        code = -9
    if code != 0 or os.path.exists(MOD_MARK[name]) != want:
        lines = read_text("%s/mod-%s.log" % (BASE, name)).strip().splitlines()
        errs = [x for x in lines if "ERROR" in x]
        msg = (errs or lines or ["gagal"])[-1][:140]
        _failed[name] = (want, msg)
        log("modul %s gagal: %s" % (name, msg))
    else:
        log("modul %s selesai" % name)
    _job.clear()


def modules_sync(cfg):
    if _job:
        finish_job()
    for name, want in cfg["mods"].items():
        if name in _failed and _failed[name][0] != want:
            del _failed[name]              # tombol diubah: coba lagi
        if _job or name in _failed or os.path.exists(MOD_MARK[name]) == want:
            continue
        try:
            start_job(name, want, cfg)
        except Exception as e:  # noqa
            _failed[name] = (want, str(e)[:140])
    out = {}
    for name in MODULES:
        busy = _job.get("name") == name or (name in cfg["mods"] and name not in _failed
                                            and os.path.exists(MOD_MARK[name]) != cfg["mods"][name])
        out[name] = {"installed": os.path.exists(MOD_MARK[name]), "busy": busy,
                     "error": _failed.get(name, (None, ""))[1]}
    return out


# ---------------------------------------------------------------- deteksi serangan

def assess(rates):
    level, reasons = 0, []
    for key, (warn, crit, label) in THRESHOLDS.items():
        v = rates.get(key, 0)
        if v >= warn:
            level = max(level, 2 if v >= crit else 1)
            reasons.append("%s: %d" % (label, v))
    return level, reasons


def attack_layers(rates, level):
    """Layer 7 = banjir request HTTP; Layer 4 = banjir paket / SYN / UDP / bandwidth."""
    if not level:
        return []
    idx = 1 if level == 2 else 0
    hit = [k for k, v in THRESHOLDS.items() if rates.get(k, 0) >= v[idx]]
    out = []
    if "rps" in hit:
        out.append("LAYER 7")
    if any(k != "rps" for k in hit):
        out.append("LAYER 4")
    return out


# ---------------------------------------------------------------- loop utama

def panel_group():
    try:
        return os.stat(CFG_FILE).st_gid
    except OSError:
        try:
            return grp.getgrnam("www-data").gr_gid
        except KeyError:
            return None


def new_day(today):
    return {"date": today, "req": 0, "http": 0, "https": 0, "bytes": 0, "s429": 0, "s403": 0, "s5xx": 0,
            "challenge": 0, "rx_bytes": 0, "rx_pkts": 0, "tcp_new": 0, "udp_in": 0, "icmp_in": 0, "attacks": 0}


def main_loop(max_ticks=0):
    os.makedirs(BASE, mode=0o755, exist_ok=True)
    stop = {"v": False}

    def handler(_s, _f):
        stop["v"] = True

    signal.signal(signal.SIGTERM, handler)
    signal.signal(signal.SIGINT, handler)
    remove_chain("filter", "REXZZY_GUARD", "INPUT")

    bans = load_bans()
    totals = read_json(TOTALS_FILE, {})
    events = read_json(EVENTS_FILE, [])
    if events and not events[0].get("end"):
        events[0]["end"] = int(time.time())
    http, auth, system = HttpWatch(), AuthWatch(), System()
    history = collections.deque(maxlen=HISTORY)
    prev = prev_t = None
    last_sig = None
    last_apply = last_scan = last_slow = last_save = 0
    stats, ssh, services, errors = {}, [], [], []
    dropped = {"pkts": 0, "bytes": 0}
    wl_all = set()
    calm = ticks = 0
    log("Rexzzy Guard berjalan")

    while not stop["v"]:
        t0 = time.time()
        now = int(t0)
        try:
            cfg = load_cfg()
            if now - last_slow >= 10:
                wl_all = set(cfg["wl"]) | local_ips()
                services = service_status()
                dropped = dropped_counters()
                last_slow = now
            wl = wl_all | cfg["wl"]
            changed = process_queue(bans, wl)
            for ip in [i for i in bans if i in wl]:
                del bans[ip]
                changed = True
            if changed:
                write_atomic(BANS_FILE, bans, 0o600)
            sig = json.dumps([sorted(wl), sorted(bans)])
            if sig != last_sig or now - last_apply >= 15:
                _ok, errors = apply_rules(wl, bans, sig != last_sig)
                last_sig, last_apply = sig, now

            if now - last_scan >= SCAN_EVERY:
                stats = scan(wl_all)
                ssh = list_ssh()
                last_scan = now
            fails = auth.poll(now)
            cap_on, cap_err = captcha_sync(cfg["captcha"], now)
            mods = modules_sync(cfg)

            n = http.poll(now)
            net = net_counters()
            states = tcp_states()
            dt = max(t0 - prev_t, 0.001) if prev_t else TICK
            diff = {k: max(net[k] - prev[k], 0) if prev else 0 for k in net}
            prev, prev_t = net, t0
            rates = {
                "rps": round(n["req"] / dt, 1), "pps": int(diff["rx_pkts"] / dt), "tx_pps": int(diff["tx_pkts"] / dt),
                "mbps": round(diff["rx_bytes"] * 8 / dt / 1e6, 2), "tx_mbps": round(diff["tx_bytes"] * 8 / dt / 1e6, 2),
                "tcp_ps": int(diff["tcp_in"] / dt), "tcp_new_ps": int(diff["tcp_new"] / dt),
                "udp_ps": int(diff["udp_in"] / dt), "icmp_ps": int(diff["icmp_in"] / dt),
                "drop_ps": int(diff["rx_drop"] / dt), "syn": states["syn_recv"],
            }
            history.append({"t": now, "rps": rates["rps"], "pps": rates["pps"], "mbps": rates["mbps"],
                            "tx_mbps": rates["tx_mbps"], "udp": rates["udp_ps"], "syn": rates["syn"]})

            today = time.strftime("%Y-%m-%d")
            if totals.get("today", {}).get("date") != today:
                totals["today"] = new_day(today)
            totals.setdefault("since", now)
            totals.setdefault("all", new_day(""))
            add = {k: n[k] for k in ("req", "http", "https", "bytes", "s429", "s403", "s5xx", "challenge")}
            add.update({k: diff[k] for k in ("rx_bytes", "rx_pkts", "tcp_new", "udp_in", "icmp_in")})
            for bucket in (totals["today"], totals["all"]):
                for k, v in add.items():
                    bucket[k] = bucket.get(k, 0) + v

            level, reasons = assess(rates)
            current = events[0] if events and not events[0].get("end") else None
            ip_min = http.minute("ip")
            if level == 2:
                calm = 0
                if current is None:
                    current = {"start": now, "end": 0, "peak_rps": 0, "peak_pps": 0, "peak_mbps": 0, "reason": "", "top_ip": "-"}
                    events.insert(0, current)
                    del events[50:]
                    totals["today"]["attacks"] += 1
                    totals["all"]["attacks"] += 1
                current["reason"] = ", ".join(reasons)[:160]
            if current is not None:
                for key in ("rps", "pps", "mbps"):
                    current["peak_" + key] = max(current["peak_" + key], rates[key])
                if ip_min:
                    current["top_ip"] = ip_min.most_common(1)[0][0]
                if level < 2:
                    calm += 1
                    if calm * TICK >= 30:
                        current["end"] = now

            ips = set(ip for ip, _v in sorted(stats.items(), key=lambda kv: kv[1]["conns"] + kv[1]["udp"], reverse=True)[:30])
            ips.update(ip for ip, _v in ip_min.most_common(30))
            top = []
            for ip in ips:
                s = stats.get(ip, {"conns": 0, "syn": 0, "udp": 0})
                rpm = ip_min.get(ip, 0)
                public = is_pub(ip)
                top.append({"ip": ip, "conns": s["conns"], "syn": s["syn"], "udp": s["udp"], "rpm": rpm,
                            "wl": ip in wl, "public": public,
                            "sus": public and ip not in wl and (s["conns"] + s["udp"] >= SUS_CONNS or s["syn"] >= SUS_SYN or rpm >= SUS_RPM)})
            top.sort(key=lambda r: (r["sus"], r["rpm"] + r["conns"] + r["udp"]), reverse=True)

            minute = http.minute("n")
            span = [h["rps"] for h in history]
            write_atomic(STATE_FILE, {
                "ts": now,
                "mode": {"captcha": cfg["captcha"], "proxy": cfg["proxy"]},
                "captcha": {"installed": cap_on, "error": cap_err},
                "modules": mods,
                "attack": {"level": level, "layers": attack_layers(rates, level), "reasons": reasons, "active": current is not None and not current.get("end")},
                "events": events[:20],
                "rates": rates,
                "peak": {"rps": max(span), "pps": max(h["pps"] for h in history), "mbps": max(h["mbps"] for h in history)},
                "history": list(history),
                "totals": totals,
                "net": net,
                "states": states,
                "dropped": dropped,
                "system": system.poll(),
                "http": {
                    "log": http.found, "minute": dict(minute),
                    "status": http.minute("status").most_common(12), "method": http.minute("method").most_common(8),
                    "path": http.minute("path").most_common(10), "ua": http.minute("ua").most_common(10),
                    "recent": list(http.recent),
                },
                "total": {"tcp": sum(s["conns"] for s in stats.values()), "syn": sum(s["syn"] for s in stats.values()),
                          "udp": sum(s["udp"] for s in stats.values()), "ips": len(stats)},
                "top": top[:20],
                "bans": [{"ip": ip, "until": 0, "reason": b["reason"], "manual": True} for ip, b in sorted(bans.items())],
                "ssh": ssh,
                "ssh_fail": [{"ip": ip, "count": c} for ip, c in fails.most_common(10)],
                "services": services,
                "rules_ok": not errors,
                "errors": (errors + (["CAPTCHA: " + cap_err] if cap_err else [])
                           + ["%s: %s" % (k, m["error"]) for k, m in mods.items() if m["error"]])[:5],
            }, 0o640, panel_group())

            if now - last_save >= 10:
                write_atomic(TOTALS_FILE, totals, 0o600)
                write_atomic(EVENTS_FILE, events, 0o600)
                last_save = now
        except Exception as e:  # noqa
            log("error loop: %s" % e)

        ticks += 1
        if max_ticks and ticks >= max_ticks:
            break
        left = TICK - (time.time() - t0)
        if left > 0:
            time.sleep(left)

    write_atomic(TOTALS_FILE, totals, 0o600)
    write_atomic(EVENTS_FILE, events, 0o600)
    log("Rexzzy Guard berhenti")


if __name__ == "__main__":
    action = sys.argv[1] if len(sys.argv) > 1 else "run"
    if action == "cleanup":
        cleanup()
    elif action == "run":
        main_loop(int(os.environ.get("RX_TICKS", "0")))
    else:
        print("pemakaian: rexzzy-guard [run|cleanup]")
        sys.exit(2)
RXGUARDPY

    if python3 -c "import ast,sys; ast.parse(open(sys.argv[1]).read())" "${GUARD_BIN}.new" 2>/dev/null; then
        mv -f "${GUARD_BIN}.new" "$GUARD_BIN"
        chown root:root "$GUARD_BIN"
        chmod 755 "$GUARD_BIN"
    else
        rm -f "${GUARD_BIN}.new"
        echo "ERROR: Syntax daemon Guard tidak valid, layanan Guard tidak dipasang."
        GUARD_OK=0
    fi
fi

# ---------- 1c5. Log akses nginx untuk monitor HTTP ----------
if command -v nginx >/dev/null 2>&1; then
    if ! python3 - "$PTERO/public" "$TS" <<'RXNGINX'
import glob, os, re, shutil, subprocess, sys

public, ts = sys.argv[1], sys.argv[2]
fmt = "/etc/nginx/conf.d/rexzzy-log.conf"
line = "access_log /var/log/nginx/rexzzy-access.log rexzzy;"
files = set()
for p in glob.glob("/etc/nginx/sites-enabled/*") + glob.glob("/etc/nginx/conf.d/*.conf"):
    real = os.path.realpath(p)
    if os.path.isfile(real) and public in open(real, errors="ignore").read():
        files.add(real)
if not files:
    sys.exit("konfigurasi nginx panel tidak ditemukan")

backup = {}
had_fmt = os.path.exists(fmt)
if not had_fmt:
    with open(fmt, "w") as f:
        f.write("log_format rexzzy '$remote_addr [$time_local] \"$request_method $request_uri\" $status '\n"
                "                  '$body_bytes_sent $scheme \"$http_user_agent\"';\n")
for path in files:
    text = open(path).read()
    if line in text:
        continue
    backup[path] = text
    shutil.copy2(path, "/root/rexzzy-nginx-%s.%s.bak" % (os.path.basename(path), ts))
    new = re.sub(r"(?m)^[ \t]*access_log[ \t]+off;[ \t]*\n", "", text)
    new = re.sub(r"(?m)^([ \t]*server[ \t]*\{[ \t]*)$", lambda m: m.group(1) + "\n    " + line, new)
    open(path, "w").write(new)

if subprocess.run(["nginx", "-t"], capture_output=True).returncode != 0:
    for path, text in backup.items():
        open(path, "w").write(text)
    if not had_fmt:
        os.remove(fmt)
    sys.exit("nginx -t gagal, konfigurasi dikembalikan")
subprocess.run(["systemctl", "reload", "nginx"], check=False)
RXNGINX
    then
        echo "PERINGATAN: log akses nginx belum aktif, angka HTTP di monitor akan nol."
    fi
else
    echo "PERINGATAN: nginx tidak ditemukan, monitor HTTP tidak tersedia."
fi

if [[ "$GUARD_OK" -eq 1 ]]; then
cat > "$GUARD_UNIT" <<'RXGUARDUNIT'
[Unit]
Description=Rexzzy Guard (CAPTCHA + monitor live)
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/bin/python3 /usr/local/bin/rexzzy-guard run
ExecStopPost=/usr/bin/python3 /usr/local/bin/rexzzy-guard cleanup
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
RXGUARDUNIT
    chmod 644 "$GUARD_UNIT"
    systemctl daemon-reload
    systemctl enable rexzzy-guard >/dev/null 2>&1 || true
    systemctl restart rexzzy-guard || echo "PERINGATAN: layanan rexzzy-guard gagal start, cek: journalctl -u rexzzy-guard -n 50"
fi

# ---------- 1d. File penyimpan tema ----------
if [[ ! -f "$THEME_FILE" ]]; then
    printf 'normal' > "$THEME_FILE"
fi

# tema lama (red/neo) otomatis jadi normal
case "$(tr -d '[:space:]' < "$THEME_FILE" | tr 'A-Z' 'a-z')" in
    blue) printf 'khusus' > "$THEME_FILE" ;;
    khusus|dark|noobe|normal) ;;
    *) printf 'normal' > "$THEME_FILE" ;;
esac

# daftar white admin (ID 1 selalu ada)
if [[ ! -f "$WHITE_FILE" ]]; then
    printf '1' > "$WHITE_FILE"
fi

chown "$OWNER" "$PARTIAL_DIR" "$PARTIAL" "$CONTROLLER" "$THEME_VIEW" "$THEME_FILE" "$WHITE_FILE" "$GUARD_CONTROLLER" "$GUARD_VIEW"
chmod 755 "$PARTIAL_DIR"
chmod 644 "$PARTIAL" "$CONTROLLER" "$THEME_VIEW" "$GUARD_CONTROLLER" "$GUARD_VIEW"
chmod 664 "$THEME_FILE" "$WHITE_FILE"

# ---------- 1e. Route admin ----------
if ! grep -q "$ROUTE_MARKER" "$ROUTES"; then
    cp -a "$ROUTES" "${ROUTES}.bak.${TS}"
    cat >> "$ROUTES" <<'RXROUTES'

/* REXZZY_THEME_ROUTES */
Route::get('/theme', [\Pterodactyl\Http\Controllers\Admin\RexzzyThemeController::class, 'index'])->name('admin.theme');
Route::post('/theme', [\Pterodactyl\Http\Controllers\Admin\RexzzyThemeController::class, 'update'])->name('admin.theme.update');
RXROUTES
    if ! php -l "$ROUTES" >/dev/null 2>&1; then
        cp -a "${ROUTES}.bak.${TS}" "$ROUTES"
        echo "ERROR: Syntax routes tidak valid, file dikembalikan dari backup."
        exit 1
    fi
fi

# ---------- 1e2. Route white admin ----------
if ! grep -q "$WHITE_ROUTE_MARKER" "$ROUTES"; then
    cp -a "$ROUTES" "${ROUTES}.bak.white.${TS}"
    cat >> "$ROUTES" <<'RXWROUTES'

/* REXZZY_WHITEADMIN_ROUTES */
Route::post('/theme/white-admin', [\Pterodactyl\Http\Controllers\Admin\RexzzyThemeController::class, 'addWhiteAdmin'])->name('admin.theme.white.add');
Route::post('/theme/white-admin/remove', [\Pterodactyl\Http\Controllers\Admin\RexzzyThemeController::class, 'removeWhiteAdmin'])->name('admin.theme.white.remove');
RXWROUTES
    if ! php -l "$ROUTES" >/dev/null 2>&1; then
        cp -a "${ROUTES}.bak.white.${TS}" "$ROUTES"
        echo "ERROR: Syntax routes (white admin) tidak valid, file dikembalikan dari backup."
        exit 1
    fi
fi

# ---------- 1e3. Route Tools ----------
if [[ "$TOOLS_OK" -eq 1 ]] && ! grep -q "$TOOLS_ROUTE_MARKER" "$ROUTES"; then
    cp -a "$ROUTES" "${ROUTES}.bak.tools.${TS}"
    cat >> "$ROUTES" <<'RXTROUTES'

/* REXZZY_TOOLS_ROUTES */
Route::get('/tools', [\Pterodactyl\Http\Controllers\Admin\RexzzyToolsController::class, 'index'])->name('admin.tools');
Route::post('/tools/toggle', [\Pterodactyl\Http\Controllers\Admin\RexzzyToolsController::class, 'toggle'])->name('admin.tools.toggle');
Route::post('/tools/action', [\Pterodactyl\Http\Controllers\Admin\RexzzyToolsController::class, 'action'])->name('admin.tools.action');
RXTROUTES
    if ! php -l "$ROUTES" >/dev/null 2>&1; then
        cp -a "${ROUTES}.bak.tools.${TS}" "$ROUTES"
        echo "ERROR: Syntax routes (Tools) tidak valid, file dikembalikan dari backup."
        exit 1
    fi
fi

# ---------- 1e4. Route Clear Offline ----------
if [[ "$TOOLS_OK" -eq 1 ]] && ! grep -q "$TOOLS_CLEAR_MARKER" "$ROUTES"; then
    cp -a "$ROUTES" "${ROUTES}.bak.clear.${TS}"
    cat >> "$ROUTES" <<'RXCROUTES'

/* REXZZY_TOOLS_CLEAR_ROUTE */
Route::post('/tools/clear-offline', [\Pterodactyl\Http\Controllers\Admin\RexzzyToolsController::class, 'clearOffline'])->name('admin.tools.clear');
RXCROUTES
    if ! php -l "$ROUTES" >/dev/null 2>&1; then
        cp -a "${ROUTES}.bak.clear.${TS}" "$ROUTES"
        echo "ERROR: Syntax routes (Clear Offline) tidak valid, file dikembalikan dari backup."
        exit 1
    fi
fi

# ---------- 1e5. Route Anti DDoS ----------
cp -a "$ROUTES" "${ROUTES}.bak.guard.${TS}"
sed -i -e '/REXZZY_GUARD_ROUTES/d' -e '/^Route::.*RexzzyGuardController::class/d' "$ROUTES"
cat >> "$ROUTES" <<'RXGROUTES'

/* REXZZY_GUARD_ROUTES */
Route::get('/anti-ddos', [\Pterodactyl\Http\Controllers\Admin\RexzzyGuardController::class, 'index'])->name('admin.guard');
Route::get('/anti-ddos/live', [\Pterodactyl\Http\Controllers\Admin\RexzzyGuardController::class, 'live'])->name('admin.guard.live');
Route::get('/anti-ddos/map-data', [\Pterodactyl\Http\Controllers\Admin\RexzzyGuardController::class, 'mapData'])->name('admin.guard.map');
Route::post('/anti-ddos/toggle', [\Pterodactyl\Http\Controllers\Admin\RexzzyGuardController::class, 'toggle'])->name('admin.guard.toggle');
Route::post('/anti-ddos/whitelist', [\Pterodactyl\Http\Controllers\Admin\RexzzyGuardController::class, 'addWhitelist'])->name('admin.guard.whitelist.add');
Route::post('/anti-ddos/whitelist/remove', [\Pterodactyl\Http\Controllers\Admin\RexzzyGuardController::class, 'removeWhitelist'])->name('admin.guard.whitelist.remove');
Route::post('/anti-ddos/block', [\Pterodactyl\Http\Controllers\Admin\RexzzyGuardController::class, 'block'])->name('admin.guard.block');
Route::post('/anti-ddos/unblock', [\Pterodactyl\Http\Controllers\Admin\RexzzyGuardController::class, 'unblock'])->name('admin.guard.unblock');
Route::post('/anti-ddos/kill-ssh', [\Pterodactyl\Http\Controllers\Admin\RexzzyGuardController::class, 'killSsh'])->name('admin.guard.kill');
RXGROUTES
if ! php -l "$ROUTES" >/dev/null 2>&1; then
    cp -a "${ROUTES}.bak.guard.${TS}" "$ROUTES"
    echo "ERROR: Syntax routes (Anti DDoS) tidak valid, file dikembalikan dari backup."
    exit 1
fi

# ---------- 1f. Pasang theme ke wrapper (login + panel pengguna) ----------
if ! grep -q "rexzzy.theme" "$WRAPPER"; then
    cp -a "$WRAPPER" "${WRAPPER}.bak.${TS}"
    if ! python3 - "$WRAPPER" <<'PY2'
import sys
from pathlib import Path

path = Path(sys.argv[1])
source = path.read_text(encoding="utf-8")

tag = "@include('rexzzy.theme', ['rexzzyContext' => 'panel'])"
index = source.rfind("</head>")

if index == -1:
    sys.exit("ERROR: </head> tidak ditemukan pada wrapper.")

updated = source[:index] + "    " + tag + "\n    " + source[index:]
path.write_text(updated, encoding="utf-8")
print("Theme berhasil dipasang ke wrapper panel.")
PY2
    then
        cp -a "${WRAPPER}.bak.${TS}" "$WRAPPER"
        echo "GAGAL memasang theme ke wrapper! File dikembalikan."
        exit 1
    fi
fi

# ============================================================
# BAGIAN 2 - KUNCI MENU ADMIN (layouts/admin.blade.php)
# ============================================================
echo "🚀 Mengunci menu: Nodes, Locations, Databases, Settings, Mounts, Nests..."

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

    {{-- Theme global (KHUSUS / DARK / NORMAL) --}}
    @include('rexzzy.theme', ['rexzzyContext' => 'admin'])
</head>

<body class="hold-transition skin-blue fixed sidebar-mini">
@php
    $rxIsWhite = (int) Auth::user()->id === 1;
    try {
        if (class_exists('\\Pterodactyl\\Http\\Controllers\\Admin\\RexzzyThemeController')) {
            $rxIsWhite = \Pterodactyl\Http\Controllers\Admin\RexzzyThemeController::isWhiteAdmin(Auth::user()->id);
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

{{-- Protect Setting - HANYA TAMPIL UNTUK ADMIN ID 1 --}}
@if(Auth::user()->id == 1 && Route::has('admin.theme'))
<li class="{{ ! str_starts_with(Route::currentRouteName(), 'admin.theme') ?: 'active' }}">
    <a href="{{ route('admin.theme') }}">
        <i class="fa fa-shield"></i> <span>Protect Setting</span>
    </a>
</li>
@endif

{{-- Anti DDoS - HANYA TAMPIL UNTUK ADMIN ID 1 --}}
@if(Auth::user()->id == 1 && Route::has('admin.guard'))
<li class="{{ ! str_starts_with(Route::currentRouteName(), 'admin.guard') ?: 'active' }}">
    <a href="{{ route('admin.guard') }}">
        <i class="fa fa-bolt"></i> <span>Anti DDoS</span>
    </a>
</li>
@endif

{{-- Tools - TAMPIL UNTUK WHITE ADMIN (ID 1 selalu white admin) --}}
@if($rxIsWhite && Route::has('admin.tools'))
<li class="{{ ! str_starts_with(Route::currentRouteName(), 'admin.tools') ?: 'active' }}">
    <a href="{{ route('admin.tools') }}">
        <i class="fa fa-cubes"></i> <span>Tools</span>
    </a>
</li>
@endif

{{-- Settings - DIKUNCI KECUALI WHITE ADMIN (ID 1 selalu white admin) --}}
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

{{-- Application API - DIKUNCI KECUALI WHITE ADMIN (ID 1 selalu white admin) --}}
<li class="{{ ! str_starts_with(Route::currentRouteName(), 'admin.api') ?: 'active' }}">
    <a href="{{ route('admin.api.index') }}">
        <i class="fa fa-gamepad"></i> <span>Application API</span>
    </a>
</li>

<li class="header">MANAGEMENT</li>

{{-- Databases - DIKUNCI KECUALI WHITE ADMIN (ID 1 selalu white admin) --}}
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

{{-- Locations - DIKUNCI KECUALI WHITE ADMIN (ID 1 selalu white admin) --}}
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

{{-- Nodes - DIKUNCI KECUALI WHITE ADMIN (ID 1 selalu white admin) --}}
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

{{-- Mounts - DIKUNCI KECUALI WHITE ADMIN (ID 1 selalu white admin) --}}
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

{{-- Nests - DIKUNCI KECUALI WHITE ADMIN (ID 1 selalu white admin) --}}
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

# ============================================================
# BAGIAN 3 - TOMBOL REXZZY PROTECT DI OVERVIEW (admin/index.blade.php)
# ============================================================
cp -a "$VIEW" "$OVERVIEW_BACKUP"

if ! python3 - "$VIEW" "$MARKER" <<'PY'
import re
import sys
from pathlib import Path

path = Path(sys.argv[1])
marker = sys.argv[2]
source = path.read_text(encoding="utf-8")

button = '''
    {{-- REXZZY_PROTECT_OVERVIEW_BUTTON --}}
    <div class="row" style="margin:20px 0;">
        <div class="col-xs-12 text-center">
            <a href="https://t.me/Reexzzy"
               target="_blank"
               rel="noopener noreferrer"
               class="btn btn-danger"
               style="display:inline-block;width:45%;max-width:310px;min-width:0;padding:10px 12px;font-size:14px;box-sizing:border-box;">
                <i class="fa fa-shield"></i>
                Rexzzy Protect
            </a>
        </div>
    </div>
'''

if marker in source:
    pattern = re.compile(
        r'(?P<start>\s*{{--\s*' + re.escape(marker) +
        r'\s*--}}.*?<a\b.*?style=")[^"]*(")',
        re.S
    )

    updated, count = pattern.subn(
        lambda m: m.group("start") +
        "display:inline-block;width:45%;max-width:310px;min-width:0;padding:10px 12px;font-size:14px;box-sizing:border-box;" +
        m.group(2),
        source,
        count=1
    )

    if count == 0:
        sys.exit("ERROR: Tombol lama ditemukan tetapi style gagal diperbarui.")

else:
    pattern = re.compile(
        r"(@section\s*\(\s*['\"]content['\"]\s*\))(.*?)(@endsection|@stop)",
        re.S
    )

    match = pattern.search(source)

    if not match:
        sys.exit("ERROR: Section content tidak ditemukan.")

    updated_section = (
        match.group(1) +
        match.group(2) +
        button +
        "\n" +
        match.group(3)
    )

    updated = (
        source[:match.start()] +
        updated_section +
        source[match.end():]
    )

path.write_text(updated, encoding="utf-8")
print("Tombol Rexzzy Protect berhasil dipasang/diperbarui.")
PY
then
    echo "GAGAL memasang tombol Overview! Backup: $OVERVIEW_BACKUP"
    exit 1
fi

# ============================================================
# BAGIAN 4 - BERSIHKAN CACHE
# ============================================================
cd "$PTERO"
php artisan view:clear
php artisan route:clear || echo "Peringatan: route:clear gagal, jalankan manual: php artisan route:clear"

echo ""
echo "════════════════════════════════════════════════════════════"
echo "✅ MENU, TOMBOL, PROTECT SETTING & ANTI DDOS REXZZY BERHASIL DIPASANG"
echo "════════════════════════════════════════════════════════════"
echo ""
echo "📌 MENU YANG BISA DIGUNAKAN:"
echo "   ✅ Overview"
echo "   ✅ Protect Setting (khusus admin ID 1)"
echo "   ✅ Anti DDoS (khusus admin ID 1)"
echo "   ✅ Tools (admin ID 1 + white admin)"
echo "   ✅ Application API"
echo "   ✅ Servers"
echo "   ✅ Users"
echo ""
echo "🔒 MENU YANG DIKUNCI untuk admin biasa (white admin tidak dikunci):"
echo "   ❌ Settings"
echo "   ❌ Databases"
echo "   ❌ Locations"
echo "   ❌ Nodes"
echo "   ❌ Mounts"
echo "   ❌ Nests"
echo ""
echo "🎨 TEMA: KHUSUS, DARK, NOOBE, NORMAL"
echo "   Atur di: /admin/theme (menu Protect Setting, khusus admin ID 1)"
echo "   Berlaku untuk: login, panel pengguna, dan admin"
echo ""
echo "⚡ ANTI DDOS: /admin/anti-ddos (khusus admin ID 1)"
echo "   • CAPTCHA, ANTI DDOS LAYER 7, LAYER 4, ANTI PROXY, ANTI KILL SSH (tombol aktif/nonaktif)"
echo "   • Monitor serangan live, peta serangan, whitelist, blokir IP"
echo "   Layanan: systemctl status rexzzy-guard  (log: journalctl -u rexzzy-guard)"
echo ""
echo "🧰 TOOLS: /admin/tools (aktif/nonaktifkan tool dari halaman itu, khusus admin ID 1)"
echo "   • Monitor IP & Serangan DDoS (blokir cepat)"
echo "   • Sesi SSH & Kill SSH"
echo "   • Clear Offline (hapus server offline + user tanpa server, wajib ketik HAPUS)"
echo ""
echo "🛡️ WHITE ADMIN:"
echo "   Tambah ID (contoh 1 atau 1,2,8) di Protect Setting lalu klik Tambahkan"
echo "   Tersimpan di: $WHITE_FILE"
echo ""
echo "🛡️ TOMBOL OVERVIEW:"
echo "   Rexzzy Protect → https://t.me/Reexzzy"
echo ""
echo "════════════════════════════════════════════════════════════"
echo "📂 Layout   : $REMOTE_PATH"
echo "🗂️ Backup   : $BACKUP_PATH"
echo "📂 Overview : $VIEW"
echo "🗂️ Backup   : $OVERVIEW_BACKUP"
echo "📂 Wrapper  : $WRAPPER (backup: ${WRAPPER}.bak.${TS})"
echo "📂 Routes   : $ROUTES (backup: ${ROUTES}.bak.${TS})"
echo "📂 Guard    : $GUARD_BIN (data: $GUARD_DIR, captcha.sh: /usr/local/share/rexzzy-guard)"
echo "════════════════════════════════════════════════════════════"


# ============================================================
# BAGIAN TAMBAHAN - Tab Tools, Broadcast, Peta Serangan, Tema baru
# (dalam subshell supaya variabel & trap tidak bentrok)
# ============================================================
(
# Rexzzy add-on: tab Tools (Tools | Anti DDoS | Protect Setting), Broadcast,
# Peta Serangan Live, dan perbaikan tema. Jalankan SETELAH pr17.sh.
set -Eeuo pipefail

PTERO="${PTERO:-/var/www/pterodactyl}"
TS="$(date +%Y%m%d_%H%M%S)"
V="$PTERO/resources/views"
LAYOUT="$V/layouts/admin.blade.php"
WRAPPER="$V/templates/wrapper.blade.php"
ROUTES="$PTERO/routes/admin.php"
RX="$V/rexzzy"
CTRL="$PTERO/app/Http/Controllers/Admin/RexzzyAddonController.php"
TOOLS_V="$V/admin/rexzzy-tools.blade.php"
GUARD_V="$V/admin/rexzzy-guard.blade.php"
THEME_V="$V/admin/rexzzy-theme.blade.php"
BC_FILE="$PTERO/storage/app/rexzzy-broadcast.json"

[[ "$EUID" -eq 0 || -n "${RX_TEST:-}" ]] || { echo "Jalankan sebagai root."; exit 1; }
for f in "$LAYOUT" "$WRAPPER" "$ROUTES" "$TOOLS_V" "$GUARD_V" "$THEME_V" "$RX/theme.blade.php"; do
    [[ -f "$f" ]] || { echo "ERROR: $f tidak ada. Jalankan pr17.sh dulu."; exit 1; }
done
command -v python3 >/dev/null || { echo "ERROR: python3 belum ada."; exit 1; }
command -v php >/dev/null || { echo "ERROR: php belum ada."; exit 1; }
OWNER="$(stat -c '%U:%G' "$V")"

# ---------- backup + rollback otomatis ----------
BK="$PTERO/storage/rexzzy-addon-backup-$TS"
EDITED=("$LAYOUT" "$WRAPPER" "$ROUTES" "$TOOLS_V" "$GUARD_V" "$THEME_V" "$RX/theme.blade.php")
mkdir -p "$BK"
for f in "${EDITED[@]}"; do cp -a "$f" "$BK/$(basename "$f")"; done
rollback() {
    echo "GAGAL. Mengembalikan file dari $BK ..."
    for f in "${EDITED[@]}"; do cp -a "$BK/$(basename "$f")" "$f"; done
}
trap rollback ERR

# ============================================================
# 1. TAB DI ATAS (Tools | Anti DDoS | Protect Setting)
# ============================================================
cat > "$RX/tabs.blade.php" <<'EOF'
@php
    $rxNow = (string) Route::currentRouteName();
    $rxOwner = (int) Auth::user()->id === 1;
    $rxTabs = [['admin.tools', 'fa-cubes', 'Tools']];
    if ($rxOwner) {
        $rxTabs[] = ['admin.guard', 'fa-bolt', 'Anti DDoS'];
        $rxTabs[] = ['admin.theme', 'fa-shield', 'Protect Setting'];
    }
@endphp
<div style="display:flex;gap:8px;margin-bottom:16px;">
    @foreach($rxTabs as $rxT)
        @if(Route::has($rxT[0]))
            <a href="{{ route($rxT[0]) }}"
               class="btn {{ str_starts_with($rxNow, $rxT[0]) ? 'btn-primary' : 'btn-default' }}"
               style="flex:1;padding:10px 4px;white-space:normal;">
                <i class="fa {{ $rxT[1] }}"></i> {{ $rxT[2] }}
            </a>
        @endif
    @endforeach
</div>
EOF

# ============================================================
# 2. BROADCAST PENGUMUMAN
# ============================================================
cat > "$RX/broadcast-form.blade.php" <<'EOF'
@if((int) Auth::user()->id === 1 && Route::has('admin.addon.broadcast'))
@php
    $rxB = [];
    $rxF = storage_path('app/rexzzy-broadcast.json');
    if (is_file($rxF)) { $rxB = json_decode((string) file_get_contents($rxF), true) ?: []; }
@endphp
<div class="box box-primary">
    <div class="box-header with-border"><h3 class="box-title"><i class="fa fa-bullhorn"></i> Broadcast Pengumuman</h3></div>
    <form method="POST" action="{{ route('admin.addon.broadcast') }}">
        {{ csrf_field() }}
        <div class="box-body">
            <input type="text" name="title" class="form-control" maxlength="80" placeholder="Judul" value="{{ $rxB['title'] ?? '' }}">
            <textarea name="message" class="form-control" rows="3" maxlength="600" placeholder="Isi pengumuman" style="margin-top:8px;">{{ $rxB['message'] ?? '' }}</textarea>
            <select name="type" class="form-control" style="margin-top:8px;">
                @foreach(['info' => 'Info', 'warning' => 'Peringatan', 'danger' => 'Penting'] as $rxK => $rxL)
                    <option value="{{ $rxK }}" {{ ($rxB['type'] ?? 'info') === $rxK ? 'selected' : '' }}>{{ $rxL }}</option>
                @endforeach
            </select>
        </div>
        <div class="box-footer">
            <button type="submit" name="do" value="send" class="btn btn-primary"><i class="fa fa-paper-plane"></i> Kirim</button>
            <button type="submit" name="do" value="delete" class="btn btn-danger"><i class="fa fa-trash"></i> Hapus</button>
            <span class="text-muted">{{ !empty($rxB['message']) ? 'Sedang tayang' : 'Tidak ada pengumuman' }}</span>
        </div>
    </form>
</div>
@endif
EOF

cat > "$RX/broadcast.blade.php" <<'EOF'
@php
    $rxB = null;
    try {
        $rxF = storage_path('app/rexzzy-broadcast.json');
        if (Auth::check() && is_file($rxF)) { $rxB = json_decode((string) file_get_contents($rxF), true); }
    } catch (\Throwable $e) { $rxB = null; }
@endphp
@if(!empty($rxB['message']))
<script>
(function () {
    var b = {!! json_encode($rxB, JSON_HEX_TAG | JSON_HEX_AMP | JSON_HEX_APOS | JSON_HEX_QUOT) !!};
    var key = 'rx-bc-' + b.id;
    try { if (localStorage.getItem(key)) return; } catch (e) {}
    function show() {
        var color = {info: '#3b82f6', warning: '#f59e0b', danger: '#ef4444'}[b.type] || '#3b82f6';
        function el(tag, css, text) {
            var n = document.createElement(tag);
            n.style.cssText = css;
            if (text) n.textContent = text;
            return n;
        }
        var box = el('div', 'position:fixed;left:12px;right:12px;bottom:16px;max-width:460px;margin:auto;z-index:99999;background:#151a26;color:#eef2ff;padding:16px;border-radius:14px;border:1px solid ' + color + ';box-shadow:0 10px 40px rgba(0,0,0,.5);font-size:14px;');
        box.appendChild(el('div', 'font-weight:700;margin-bottom:6px;color:' + color, b.title || 'Pengumuman'));
        box.appendChild(el('div', 'white-space:pre-wrap;word-break:break-word;max-height:40vh;overflow:auto;', b.message));
        var ok = el('button', 'margin-top:12px;border:0;border-radius:8px;padding:8px 18px;color:#fff;cursor:pointer;background:' + color, 'Mengerti');
        ok.type = 'button';
        ok.onclick = function () { box.remove(); try { localStorage.setItem(key, '1'); } catch (e) {} };
        box.appendChild(ok);
        document.body.appendChild(box);
    }
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', show); else show();
})();
</script>
@endif
EOF

# ============================================================
# 3. PETA SERANGAN LIVE
# ============================================================
cat > "$RX/map.blade.php" <<'EOF'
@if(Route::has('admin.addon.map'))
<link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.css">
<script src="https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.js"></script>
<style>
    #rx-map{height:360px;background:#0b1020;z-index:1;}
    #rx-map .leaflet-tile{filter:invert(1) hue-rotate(180deg) brightness(.9) contrast(.9);}
    .rx-line{stroke-dasharray:8 10;animation:rxdash 1s linear infinite;}
    @keyframes rxdash{to{stroke-dashoffset:-18;}}
</style>
<div class="box box-primary">
    <div class="box-header with-border">
        <h3 class="box-title"><i class="fa fa-globe"></i> Peta Serangan Live</h3>
    </div>
    <div class="box-body no-padding"><div id="rx-map"></div></div>
    <div class="box-footer">
        <span id="rx-map-info">Memuat data...</span><br>
        <span class="text-muted small">Merah: diblokir. Oranye: mencurigakan. Hijau: koneksi biasa. Lokasi IP bersifat perkiraan (layanan geojs.io).</span>
    </div>
</div>
<script>
document.addEventListener('DOMContentLoaded', function () {
    var info = document.getElementById('rx-map-info');
    if (!window.L) { info.textContent = 'Library peta gagal dimuat.'; return; }
    var map = L.map('rx-map', {worldCopyJump: true, scrollWheelZoom: false}).setView([5, 110], 2);
    L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', {maxZoom: 8, attribution: '&copy; OpenStreetMap'}).addTo(map);
    var layer = L.layerGroup().addTo(map);
    var colors = {ban: '#ff3b5c', sus: '#ffa726', ok: '#2ee6a6'};
    function tip(p) {
        var d = document.createElement('div');
        d.textContent = p.ip + ' | ' + p.country + ' | ' + p.detail;
        return d;
    }
    function load() {
        fetch('{{ route('admin.addon.map') }}', {credentials: 'same-origin', headers: {'Accept': 'application/json'}})
            .then(function (r) { if (!r.ok) throw new Error(r.status); return r.json(); })
            .then(function (d) {
                layer.clearLayers();
                if (!d.active) { info.textContent = 'Layanan Guard tidak aktif.'; return; }
                d.points.forEach(function (p) {
                    var c = colors[p.kind];
                    L.circleMarker([p.lat, p.lon], {radius: p.kind === 'ok' ? 4 : 7, color: c, fillOpacity: .8}).bindPopup(tip(p)).addTo(layer);
                    if (d.server && p.kind !== 'ok') {
                        L.polyline([[p.lat, p.lon], [d.server.lat, d.server.lon]], {color: c, weight: 2, className: 'rx-line'}).addTo(layer);
                    }
                });
                if (d.server) L.circleMarker([d.server.lat, d.server.lon], {radius: 9, color: '#38bdf8', fillOpacity: 1}).bindPopup('Server panel').addTo(layer);
                info.textContent = d.attackers + ' IP penyerang/mencurigakan, ' + d.points.length + ' titik terpetakan.';
            })
            .catch(function () { info.textContent = 'Gagal mengambil data peta.'; });
    }
    load();
    setInterval(function () { if (!document.hidden) load(); }, 10000);
});
</script>
@endif
EOF

# ============================================================
# 4. CONTROLLER + ROUTE
# ============================================================
cat > "$CTRL" <<'EOF'
<?php

namespace Pterodactyl\Http\Controllers\Admin;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Pterodactyl\Http\Controllers\Controller;

class RexzzyAddonController extends Controller
{
    private function owner(Request $request): void
    {
        abort_unless($request->user() && (int) $request->user()->id === 1, 403);
    }

    public function broadcast(Request $request)
    {
        $this->owner($request);
        $file = storage_path('app/rexzzy-broadcast.json');
        $message = trim((string) $request->input('message', ''));

        if ($request->input('do') === 'delete') {
            $data = [];
            $note = 'Pengumuman dihapus.';
        } elseif ($message === '') {
            return redirect()->route('admin.tools')->with('rexzzy_error', 'Isi pengumuman masih kosong.');
        } else {
            $type = (string) $request->input('type', 'info');
            $data = [
                'id' => time(),
                'title' => mb_substr(trim((string) $request->input('title', '')), 0, 80),
                'message' => mb_substr($message, 0, 600),
                'type' => in_array($type, ['info', 'warning', 'danger'], true) ? $type : 'info',
            ];
            $note = 'Pengumuman dikirim. User melihatnya saat membuka atau me-refresh panel.';
        }

        if (@file_put_contents($file, json_encode($data), LOCK_EX) === false) {
            return redirect()->route('admin.tools')->with('rexzzy_error', 'Gagal menyimpan pengumuman.');
        }

        return redirect()->route('admin.tools')->with('rexzzy_ok', $note);
    }

    public function mapData(Request $request)
    {
        $this->owner($request);
        $state = RexzzyGuardController::state();

        if ($state === null) {
            return response()->json(['active' => false]);
        }

        $list = [];
        foreach (array_slice($state['bans'] ?? [], 0, 60) as $b) {
            $list[$b['ip']] = ['kind' => 'ban', 'detail' => (string) $b['reason']];
        }
        foreach ($state['top'] ?? [] as $t) {
            if (!isset($list[$t['ip']])) {
                $list[$t['ip']] = [
                    'kind' => (!empty($t['sus']) && empty($t['wl'])) ? 'sus' : 'ok',
                    'detail' => $t['conns'] . ' TCP, ' . $t['syn'] . ' SYN, ' . $t['udp'] . ' UDP',
                ];
            }
        }

        $host = (string) parse_url((string) config('app.url'), PHP_URL_HOST);
        $serverIp = $host !== '' ? gethostbyname($host) : '';
        $geo = $this->locate(array_merge(array_keys($list), [$serverIp]));

        $points = [];
        $attackers = 0;
        foreach ($list as $ip => $row) {
            if ($row['kind'] !== 'ok') {
                $attackers++;
            }
            if (isset($geo[$ip])) {
                $points[] = array_merge(['ip' => $ip], $row, $geo[$ip]);
            }
        }

        return response()->json([
            'active' => true,
            'points' => $points,
            'attackers' => $attackers,
            'server' => $geo[$serverIp] ?? null,
        ]);
    }

    private function locate(array $ips): array
    {
        $out = [];
        $need = [];

        foreach (array_unique($ips) as $ip) {
            if (!RexzzyGuardController::validPublicIp($ip)) {
                continue;
            }
            $hit = Cache::get('rx_geo_' . $ip);
            if (is_array($hit)) {
                if ($hit) {
                    $out[$ip] = $hit;
                }
            } else {
                $need[] = $ip;
            }
        }

        if (!$need) {
            return $out;
        }

        try {
            $json = Http::timeout(6)->get('https://get.geojs.io/v1/ip/geo.json', ['ip' => implode(',', $need)])->json();
            $rows = isset($json['ip']) ? [$json] : (array) $json;

            foreach ($rows as $r) {
                if (!isset($r['ip'])) {
                    continue;
                }
                $geo = [];
                if (isset($r['latitude'], $r['longitude']) && is_numeric($r['latitude']) && is_numeric($r['longitude'])) {
                    $geo = ['lat' => (float) $r['latitude'], 'lon' => (float) $r['longitude'], 'country' => (string) ($r['country'] ?? '?')];
                    $out[$r['ip']] = $geo;
                }
                Cache::put('rx_geo_' . $r['ip'], $geo, 86400);
            }
        } catch (\Throwable $e) {
            // layanan lokasi tidak terjangkau: coba lagi di refresh berikutnya
        }

        return $out;
    }
}
EOF
php -l "$CTRL" >/dev/null

if ! grep -q REXZZY_ADDON_ROUTES "$ROUTES"; then
    cat >> "$ROUTES" <<'EOF'

/* REXZZY_ADDON_ROUTES */
Route::post('/rexzzy/broadcast', [\Pterodactyl\Http\Controllers\Admin\RexzzyAddonController::class, 'broadcast'])->name('admin.addon.broadcast');
Route::get('/rexzzy/map-data', [\Pterodactyl\Http\Controllers\Admin\RexzzyAddonController::class, 'mapData'])->name('admin.addon.map');
EOF
fi
php -l "$ROUTES" >/dev/null

# ============================================================
# 5. TEMA BARU (tanpa filter, tanpa bulatan, tanpa vignette)
# ============================================================
cat > "$RX/theme.blade.php" <<'EOF'
{{-- REXZZY_THEME_PARTIAL v2 --}}
@php
    $rxCtx = isset($rexzzyContext) ? $rexzzyContext : 'panel';
    $rxTheme = 'normal';
    try {
        $rxFile = storage_path('app/rexzzy-theme.txt');
        if (is_file($rxFile)) { $rxTheme = strtolower(trim((string) file_get_contents($rxFile))); }
    } catch (\Throwable $e) {}
    $rxAll = [
        'dark' => ['bg'=>'#0a0a0c','nav'=>'#111114','card'=>'#18181d','input'=>'#202027','border'=>'#2e2e38','text'=>'#ececf1','muted'=>'#9a9aa8','link'=>'#a5b4fc',
            'primary'=>'linear-gradient(135deg,#6366f1,#4338ca)','success'=>'linear-gradient(135deg,#22c55e,#15803d)','danger'=>'linear-gradient(135deg,#ef4444,#b91c1c)','warning'=>'linear-gradient(135deg,#f59e0b,#b45309)','glow'=>'rgba(99,102,241,.35)'],
        'noobe' => ['bg'=>'#0b0718','nav'=>'#120b26','card'=>'#1a1133','input'=>'#241845','border'=>'#4a2f80','text'=>'#f3edff','muted'=>'#b3a3d9','link'=>'#67e8f9',
            'primary'=>'linear-gradient(135deg,#d946ef,#7c3aed 55%,#06b6d4)','success'=>'linear-gradient(135deg,#34f5c5,#0891b2)','danger'=>'linear-gradient(135deg,#ff4d8d,#c026d3)','warning'=>'linear-gradient(135deg,#ffd166,#ff6b6b)','glow'=>'rgba(192,70,239,.55)'],
    ];
    $c = $rxAll[$rxTheme] ?? null;
@endphp
@if($c)
<style id="rexzzy-theme-css">
:root{
    @foreach($c as $k => $val)
    --rx-{{ $k }}:{!! $val !!};
    @endforeach
    --rx-box:{{ $c['card'] }};
}
html{color-scheme:dark;}
::selection{background:#6d5ae6;color:#fff;}
::-webkit-scrollbar{width:9px;height:9px;}
::-webkit-scrollbar-track{background:var(--rx-bg);}
::-webkit-scrollbar-thumb{background:var(--rx-border);border-radius:9px;}
@if($rxCtx === 'panel')
body{background:var(--rx-bg)!important;color:var(--rx-text);}
[data-rx-m]{transition:none!important;}
[data-rx="nav"]{background-color:var(--rx-nav)!important;}
[data-rx="bg"]{background-color:var(--rx-bg)!important;}
[data-rx="card"]{background-color:var(--rx-card)!important;border-color:var(--rx-border)!important;}
[data-rx="input"],input:not([type=checkbox]):not([type=radio]),select,textarea{background-color:var(--rx-input)!important;border-color:var(--rx-border)!important;color:var(--rx-text)!important;}
.xterm input,.xterm textarea{background:transparent!important;}
[data-rx="primary"],[data-rx="success"],[data-rx="danger"],[data-rx="ghost"]{border-radius:10px!important;color:#fff!important;}
[data-rx="primary"]{background:var(--rx-primary)!important;border-color:transparent!important;box-shadow:0 4px 16px var(--rx-glow);}
[data-rx="success"]{background:var(--rx-success)!important;border-color:transparent!important;}
[data-rx="danger"]{background:var(--rx-danger)!important;border-color:transparent!important;}
[data-rx="ghost"]{background:var(--rx-input)!important;border-color:var(--rx-border)!important;}
button[data-rx]:hover,a[data-rx]:hover{filter:brightness(1.15);}
@else
body.skin-blue .wrapper,body.skin-blue .content-wrapper,body.skin-blue .right-side{background:var(--rx-bg)!important;color:var(--rx-text);}
body.skin-blue .main-header .logo,body.skin-blue .main-header .navbar,body.skin-blue .main-sidebar,body.skin-blue .left-side{background:var(--rx-nav)!important;}
body.skin-blue .main-header{border-bottom:2px solid var(--rx-border);}
body.skin-blue .main-footer{background:var(--rx-nav)!important;color:var(--rx-muted);border-color:var(--rx-border);}
body.skin-blue .sidebar-menu>li.header{background:transparent!important;color:var(--rx-muted)!important;}
body.skin-blue .sidebar-menu>li>a{color:var(--rx-muted)!important;border-left:3px solid transparent;}
body.skin-blue .sidebar-menu>li.active>a,body.skin-blue .sidebar-menu>li:hover>a{background:var(--rx-input)!important;color:#fff!important;border-left-color:var(--rx-link);}
.content-header>h1,.box-title,.modal-title{color:var(--rx-text);}
.content-header>h1>small,.content-wrapper .text-muted,.content-wrapper .help-block,.content-header>.breadcrumb a{color:var(--rx-muted)!important;}
.content-header>.breadcrumb{background:transparent;}
.content-wrapper a:not(.btn):not(.label){color:var(--rx-link);}
body.skin-blue .box,.nav-tabs-custom,.nav-tabs-custom>.tab-content,.info-box,.well,.modal-content,.dropdown-menu,.sweet-alert,.select2-dropdown,.pagination>li>a,.pagination>li>span{background:var(--rx-card)!important;color:var(--rx-text);border-color:var(--rx-border);}
body.skin-blue .box{border:1px solid var(--rx-border);border-radius:14px;box-shadow:0 8px 24px rgba(0,0,0,.35);}
body.skin-blue .box.box-primary{border-top:2px solid var(--rx-link);}
.box-header,.box-footer,.modal-header,.modal-footer,.nav-tabs-custom>.nav-tabs{background:transparent!important;border-color:var(--rx-border)!important;color:var(--rx-text);}
.nav-tabs-custom>.nav-tabs>li>a{color:var(--rx-muted);}
.nav-tabs-custom>.nav-tabs>li.active>a{background:var(--rx-input);color:#fff;border-color:var(--rx-border);}
.table>thead>tr>th,.table>tbody>tr>th,.table>thead>tr>td,.table>tbody>tr>td,.content-wrapper hr{border-color:var(--rx-border)!important;}
.table-hover>tbody>tr:hover,.table-striped>tbody>tr:nth-of-type(odd),.dropdown-menu>li>a:hover{background:var(--rx-input);}
.dropdown-menu>li>a,.sweet-alert h2,.sweet-alert p{color:var(--rx-text);}
.form-control,.input-group-addon,.select2-selection,code{background:var(--rx-input)!important;color:var(--rx-text)!important;border-color:var(--rx-border)!important;}
.select2-selection__rendered,.select2-selection__choice{color:var(--rx-text)!important;background:transparent!important;}
.form-control:focus{box-shadow:0 0 0 3px var(--rx-glow);}
.btn{border-radius:10px;border:0;color:#fff;transition:filter .2s,transform .2s;}
.btn:hover,.btn:focus{color:#fff;filter:brightness(1.15);}
.btn-default,.btn-box-tool{background:var(--rx-input)!important;border:1px solid var(--rx-border);color:var(--rx-text)!important;}
.btn-primary,.btn-info,.label-primary,.bg-blue,.pagination>.active>a,.pagination>.active>span{background:var(--rx-primary)!important;color:#fff!important;}
.btn-primary{box-shadow:0 4px 14px var(--rx-glow);}
.btn-success,.label-success,.bg-green,.progress-bar-success{background:var(--rx-success)!important;}
.btn-danger,.label-danger,.bg-red,.progress-bar-danger{background:var(--rx-danger)!important;}
.btn-warning,.label-warning,.bg-yellow,.progress-bar-warning{background:var(--rx-warning)!important;}
.progress{background:var(--rx-input);}
@endif
@if($rxTheme === 'noobe')
@keyframes rxflow{0%{background-position:0% 50%;}50%{background-position:100% 50%;}100%{background-position:0% 50%;}}
[data-rx="primary"],.btn-primary{background-size:220% 220%!important;animation:rxflow 5s ease infinite;text-shadow:0 1px 3px rgba(0,0,0,.4);}
[data-rx="primary"]:hover,.btn:hover{transform:translateY(-2px);box-shadow:0 0 22px var(--rx-glow)!important;}
[data-rx="card"],body.skin-blue .box,.info-box{box-shadow:0 0 0 1px rgba(168,85,247,.35),0 8px 28px rgba(124,58,237,.28)!important;border-radius:14px!important;}
body::before{content:"";position:fixed;top:0;left:0;right:0;height:3px;z-index:99999;background:linear-gradient(90deg,#d946ef,#06b6d4,#d946ef);background-size:200% 100%;animation:rxflow 4s linear infinite;pointer-events:none;}
@media (prefers-reduced-motion:reduce){[data-rx="primary"],.btn-primary,body::before{animation:none;}}
@endif
</style>
@if($rxCtx === 'panel')
{{-- Panel React memakai nama class acak, jadi elemen dikenali dari warna aslinya --}}
<script>
(function () {
    function kind(el) {
        var m = getComputedStyle(el).backgroundColor.match(/[\d.]+/g);
        if (!m || (m.length > 3 && +m[3] < .3)) return null;
        var r = m[0] / 255, g = m[1] / 255, b = m[2] / 255;
        var max = Math.max(r, g, b), min = Math.min(r, g, b), d = max - min, l = (max + min) / 2;
        var s = d ? d / (1 - Math.abs(2 * l - 1)) : 0, h = 0;
        if (d) h = max === r ? ((g - b) / d + 6) % 6 : max === g ? (b - r) / d + 2 : (r - g) / d + 4;
        h *= 60;
        var btn = el.tagName === 'BUTTON' || el.tagName === 'A';
        var neutral = h >= 190 && h <= 230 && s < .35;
        if (btn && s > .45 && l > .2 && l < .75) {
            if (h >= 190 && h <= 240) return 'primary';
            if (h >= 90 && h <= 180) return 'success';
            if (h < 20 || h > 340) return 'danger';
        }
        if (!neutral || l > .46) return null;
        if (btn && el.tagName === 'BUTTON') return 'ghost';
        return l < .2 ? 'nav' : l < .27 ? 'bg' : l < .34 ? 'card' : 'input';
    }
    function paint(el) {
        if (el.nodeType !== 1 || el === document.body || el.closest('svg,.xterm,#rexzzy-theme-css')) return;
        el.setAttribute('data-rx-m', '');
        el.removeAttribute('data-rx');
        var k = kind(el);
        if (k) el.setAttribute('data-rx', k);
        getComputedStyle(el).backgroundColor;
        el.removeAttribute('data-rx-m');
    }
    function tree(n) {
        if (n.nodeType !== 1) return;
        paint(n);
        n.querySelectorAll('*').forEach(paint);
    }
    document.addEventListener('DOMContentLoaded', function () {
        tree(document.body);
        new MutationObserver(function (list) {
            list.forEach(function (m) {
                if (m.type === 'childList') m.addedNodes.forEach(tree); else paint(m.target);
            });
        }).observe(document.body, {subtree: true, childList: true, attributes: true, attributeFilter: ['class', 'disabled']});
    });
})();
</script>
@endif
@endif
@if($rxTheme === 'khusus')
@verbatim
<style id="bd-css">
:root{--bg:#0d1520;--dot:#25364d;--nav:#111c2b;--card:#162336;--input:#0f1a29;--line:#7fa9d4;--text:#e8f2ff;--muted:#93a9c4;--yellow:#ffd95a;--blue:#8cc8f5;--pink:#ffa9c2;--mint:#94e8c0;--ink:#0a1420;--shadow:4px 4px 0 #000;}
html{color-scheme:dark;}
body{background-color:var(--bg)!important;background-image:radial-gradient(var(--dot) 1.5px,transparent 1.5px)!important;background-size:22px 22px!important;color:var(--text);}
::selection{background:var(--yellow);color:var(--ink);}
::-webkit-scrollbar{width:10px;height:10px;}
::-webkit-scrollbar-track{background:var(--bg);}
::-webkit-scrollbar-thumb{background:var(--line);border-color:var(--bg);}
input:not([type=checkbox]):not([type=radio]):not(.xterm input),select,textarea:not(.xterm-helper-textarea),.form-control,.input-group-addon,.select2-selection{background:var(--input)!important;color:var(--text)!important;border-color:var(--line)!important;}
input:focus,select:focus,textarea:not(.xterm-helper-textarea):focus,.form-control:focus{border-color:var(--yellow)!important;}
.btn,[data-bd=yellow],[data-bd=mint],[data-bd=pink],[data-bd=ghost]{border-color:#000!important;}
.btn-primary,.label-primary,.bg-blue,[data-bd=yellow],.pagination>.active>a,.pagination>.active>span{background:var(--yellow)!important;color:var(--ink)!important;}
.btn-success,.label-success,.bg-green,.progress-bar-success,[data-bd=mint]{background:var(--mint)!important;color:var(--ink)!important;}
.btn-danger,.label-danger,.bg-red,.progress-bar-danger,[data-bd=pink]{background:var(--pink)!important;color:var(--ink)!important;}
.btn-info,.label-info,.bg-aqua{background:var(--blue)!important;color:var(--ink)!important;}
.btn-warning,.label-warning,.bg-yellow,.progress-bar-warning{background:#ffbd73!important;color:var(--ink)!important;}
.btn-default,.btn-box-tool,[data-bd=ghost]{background:#2b415f!important;color:var(--text)!important;border-color:var(--line)!important;}
[data-bd=yellow] *,[data-bd=mint] *,[data-bd=pink] *{color:var(--ink)!important;}
[data-bd=nav]{background-color:var(--nav)!important;}
[data-bd=bg]{background-color:transparent!important;}
[data-bd=card],[data-bd=light]{background-color:var(--card)!important;border-color:var(--line)!important;}
[data-bd=light],[data-bd=light] label,[data-bd=light] p,[data-bd=light] h2,[data-bd=light] span{color:var(--text)!important;}
[data-bd=inner]{background-color:var(--input)!important;}
[data-bd-m]{transition:none!important;}
body.skin-blue .wrapper,body.skin-blue .content-wrapper,body.skin-blue .right-side{background:transparent!important;color:var(--text);}
body.skin-blue .main-header .logo,body.skin-blue .main-header .navbar,body.skin-blue .main-sidebar,body.skin-blue .left-side,body.skin-blue .main-footer{background:var(--nav)!important;color:var(--text);}
body.skin-blue .main-header{border-bottom-color:var(--line);}
body.skin-blue .main-header .logo{color:var(--yellow)!important;}
body.skin-blue .main-sidebar{border-right-color:var(--line);}
body.skin-blue .main-footer{border-top-color:var(--line);}
body.skin-blue .sidebar-menu>li.header{background:transparent!important;color:var(--blue)!important;}
body.skin-blue .sidebar-menu>li>a{color:var(--muted)!important;border-color:transparent;}
body.skin-blue .sidebar-menu>li.active>a,body.skin-blue .sidebar-menu>li:hover>a{background:var(--yellow)!important;color:var(--ink)!important;border-color:#000;}
body.skin-blue .sidebar-menu>li.active>a *,body.skin-blue .sidebar-menu>li:hover>a *{color:var(--ink)!important;}
body.skin-blue .box,.nav-tabs-custom,.info-box,.small-box,.well,.modal-content,.dropdown-menu,.sweet-alert,.select2-dropdown{background:var(--card)!important;color:var(--text);border-color:var(--line)!important;}
.box-header,.box-body,.box-footer,.modal-header,.modal-footer,.nav-tabs-custom>.tab-content,.nav-tabs-custom>.nav-tabs{background:transparent!important;border-color:var(--dot)!important;color:var(--text);}
.nav-tabs-custom>.nav-tabs>li>a{color:var(--muted)!important;}
.nav-tabs-custom>.nav-tabs>li.active>a{background:var(--blue)!important;color:var(--ink)!important;}
.content-header>h1,.box-title,.modal-title,.sweet-alert h2,.sweet-alert p,.dropdown-menu>li>a{color:var(--text)!important;}
.content-header>h1>small,.text-muted,.help-block,.breadcrumb a{color:var(--muted)!important;}
.breadcrumb{background:transparent!important;}
.content-wrapper a:not(.btn):not(.label){color:var(--blue);}
.table>thead>tr>th,.table>tbody>tr>th,.table>tbody>tr>td{border-color:var(--dot)!important;}
.table-hover>tbody>tr:hover,.table-striped>tbody>tr:nth-of-type(odd),.dropdown-menu>li>a:hover{background:var(--input)!important;}
.pagination>li>a,.pagination>li>span,code,.progress{background:var(--input)!important;border-color:var(--line)!important;color:var(--text);}
:root{--bg:#14171c;--dot:#2a2f38;--nav:#191d23;--card:#1d222a;--input:#15191f;--line:#3a424f;--text:#e6e4df;--muted:#979da7;--yellow:#e9c25a;--blue:#86acd1;--pink:#d9868f;--mint:#85bd9c;--ink:#17181a;}
[data-bd=card],[data-bd=light],body.skin-blue .box,.nav-tabs-custom,.info-box,.small-box,.modal-content,.dropdown-menu,.sweet-alert{box-shadow:0 0 0 1px var(--line),4px 4px 0 1px #0a0b0e!important;}
input:not([type=checkbox]):not([type=radio]):not(.xterm input),select,textarea:not(.xterm-helper-textarea),.form-control{box-shadow:inset 0 0 0 1px var(--line)!important;}
input:focus,select:focus,textarea:not(.xterm-helper-textarea):focus,.form-control:focus{box-shadow:inset 0 0 0 1px var(--yellow)!important;}
.btn,[data-bd=yellow],[data-bd=mint],[data-bd=pink],[data-bd=ghost]{box-shadow:2px 2px 0 #0a0b0e!important;}
.btn:hover,button[data-bd]:hover,a[data-bd]:hover{filter:brightness(1.07);}
.btn:active,button[data-bd]:active,a[data-bd]:active{box-shadow:none!important;}
button:disabled,.btn.disabled{filter:grayscale(.6) brightness(.7);}
.btn-default,[data-bd=ghost]{background:#2c333e!important;}
[data-bd=nav],body.skin-blue .main-header{box-shadow:0 1px 0 var(--line);}
</style>
<script>
/* Panel React memakai class acak, jadi elemen dikenali dari warna aslinya */
(function () {
    function kind(el) {
        var m = getComputedStyle(el).backgroundColor.match(/[\d.]+/g);
        if (!m || (m.length > 3 && +m[3] < .3)) return null;
        var r = m[0] / 255, g = m[1] / 255, b = m[2] / 255;
        var max = Math.max(r, g, b), min = Math.min(r, g, b), d = max - min, l = (max + min) / 2;
        var s = d ? d / (1 - Math.abs(2 * l - 1)) : 0, h = 0;
        if (d) h = max === r ? ((g - b) / d + 6) % 6 : max === g ? (b - r) / d + 2 : (r - g) / d + 4;
        h *= 60;
        var tag = el.tagName, btn = tag === 'BUTTON' || tag === 'A';
        if (btn && s > .45 && l > .2 && l < .75) {
            if (h >= 190 && h <= 250) return 'yellow';
            if (h >= 90 && h <= 180) return 'mint';
            if (h < 20 || h > 340) return 'pink';
        }
        var big = el.offsetWidth > 200 && el.offsetHeight > 48;
        if (l > .93) return big && !btn ? 'light' : null;
        if (h < 190 || h > 230 || s >= .4 || l > .46) return null;
        if (tag === 'BUTTON') return 'ghost';
        if (l < .2) return 'nav';
        if (l < .27) return 'bg';
        /* bingkai hanya untuk kotak luar, bukan kotak di dalam kotak */
        return big && !el.parentElement.closest('[data-bd=card],[data-bd=light]') ? 'card' : 'inner';
    }
    function paint(el) {
        if (el.nodeType !== 1 || el === document.body || /^(INPUT|SELECT|TEXTAREA|STYLE|SCRIPT)$/.test(el.tagName) || el.closest('svg,.xterm')) return;
        el.setAttribute('data-bd-m', '');
        el.removeAttribute('data-bd');
        var k = kind(el);
        if (k) el.setAttribute('data-bd', k);
        getComputedStyle(el).backgroundColor;
        el.removeAttribute('data-bd-m');
    }
    function tree(n) {
        if (n.nodeType !== 1) return;
        paint(n);
        n.querySelectorAll('*').forEach(paint);
    }
    document.addEventListener('DOMContentLoaded', function () {
        if (document.body.classList.contains('skin-blue')) return; /* admin cukup CSS */
        tree(document.body);
        new MutationObserver(function (list) {
            list.forEach(function (m) {
                if (m.type === 'childList') m.addedNodes.forEach(tree); else paint(m.target);
            });
        }).observe(document.body, {subtree: true, childList: true, attributes: true, attributeFilter: ['class', 'disabled']});
    });
})();
</script>
@endverbatim
@endif
EOF

# ============================================================
# 6. PASANG KE HALAMAN
# ============================================================
sed -i "/@include('brutaldark')/d" "$LAYOUT" "$WRAPPER"
rm -f "$V/brutaldark.blade.php"

python3 - "$LAYOUT" "$WRAPPER" "$TOOLS_V" "$GUARD_V" "$THEME_V" <<'PY'
import re, sys
from pathlib import Path

layout, wrapper, tools, guard, theme = [Path(p) for p in sys.argv[1:6]]

# sidebar: buang menu Anti DDoS & Protect Setting, Tools aktif di ketiga halaman
s = layout.read_text(encoding="utf-8")
for name in ("Protect Setting", "Anti DDoS"):
    s = re.sub(r"\{\{-- " + name + r" - HANYA.*?@endif\s*\n", "", s, count=1, flags=re.S)
s = s.replace("! str_starts_with(Route::currentRouteName(), 'admin.tools')",
              "! preg_match('/^admin\\.(tools|guard|theme)/', (string) Route::currentRouteName())")
if "route('admin.theme')" in s or "route('admin.guard')" in s:
    sys.exit("ERROR: menu lama di sidebar tidak bisa dihapus (layout berbeda).")
if "rexzzy.broadcast" not in s:
    if "</body>" not in s:
        sys.exit("ERROR: </body> tidak ada di layout.")
    s = s.replace("</body>", "@include('rexzzy.broadcast')\n</body>")
layout.write_text(s, encoding="utf-8")

w = wrapper.read_text(encoding="utf-8")
if "rexzzy.broadcast" not in w:
    if "</head>" not in w:
        sys.exit("ERROR: </head> tidak ada di wrapper.")
    w = w.replace("</head>", "    @include('rexzzy.broadcast')\n    </head>", 1)
    wrapper.write_text(w, encoding="utf-8")

def after_content(path, include):
    t = path.read_text(encoding="utf-8")
    if include in t:
        return
    if "@section('content')\n" not in t:
        sys.exit("ERROR: section content tidak ada di " + path.name)
    t = t.replace("@section('content')\n", "@section('content')\n" + include + "\n", 1)
    path.write_text(t, encoding="utf-8")

# urutan: yang disisipkan terakhir tampil paling atas
after_content(tools, "@include('rexzzy.broadcast-form')")
after_content(tools, "@include('rexzzy.tabs')")
after_content(guard, "@include('rexzzy.tabs')")
after_content(theme, "@include('rexzzy.tabs')")

# preview kartu NOOBE di Protect Setting
t = theme.read_text(encoding="utf-8")
t = t.replace("linear-gradient(90deg,#a78bfa,#7c3aed)", "linear-gradient(90deg,#d946ef,#7c3aed,#06b6d4)")
t = t.replace("Dark glass ungu dengan efek blur, gaya Noobee.", "Neon ungu, pink, dan cyan dengan tombol menyala.")
theme.write_text(t, encoding="utf-8")
PY

[[ -f "$BC_FILE" ]] || printf '{}' > "$BC_FILE"
chown "$OWNER" "$RX"/*.blade.php "$CTRL" "$BC_FILE"
chmod 644 "$RX"/*.blade.php "$CTRL"
chmod 664 "$BC_FILE"

cd "$PTERO"
php artisan view:clear
php artisan route:clear
trap - ERR

echo "✅ Selesai. Backup: $BK"
echo "Buka /admin/tools lalu pilih tab: Tools | Anti DDoS | Protect Setting"
)
