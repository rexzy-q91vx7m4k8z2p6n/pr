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
                $m = isset($st['mode']) && is_array($st['mode']) ? $st['mode'] : [];
                $out['guard'] = true;
                $out['bans'] = isset($st['bans']) && is_array($st['bans']) ? count($st['bans']) : 0;
                $out['mode'] = !empty($m['v2']) ? 'V2' : (!empty($m['v1']) ? 'V1' : 'OFF');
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
                            $m = isset($st['mode']) && is_array($st['mode']) ? $st['mode'] : [];
                            $tot = isset($st['total']) && is_array($st['total']) ? $st['total'] : [];
                            $topList = isset($st['top']) && is_array($st['top']) ? $st['top'] : [];
                            $banList = isset($st['bans']) && is_array($st['bans']) ? $st['bans'] : [];
                        @endphp
                        <div class="box-body" style="padding-bottom:0;">
                            <div class="rx-stat"><b>{{ !empty($m['v2']) ? 'V2' : (!empty($m['v1']) ? 'V1' : 'OFF') }}</b><span>Anti DDoS</span></div>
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
                            <span class="text-muted small">Data dari layanan Guard (diperbarui tiap ±5 detik). Blokir otomatis hanya aktif di ANTI DDOS V2. Atur di menu Anti DDoS.</span>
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
use Pterodactyl\Http\Controllers\Controller;

class RexzzyGuardController extends Controller
{
    public const DIR = '/var/lib/rexzzy-guard';

    private const FLAGS = ['v1', 'v2', 'antikill', 'proxy', 'captcha'];

    // ------------------------------------------------------------------
    // Helper statis (dipakai juga oleh Tools)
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
        $cfg = ['v1' => false, 'v2' => false, 'antikill' => false, 'proxy' => false, 'captcha' => false, 'whitelist' => [], 'node_ips' => []];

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

        if ($cfg['v2']) {
            $cfg['v1'] = false;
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
        $out = [
            'v1' => (bool) $cfg['v1'],
            'v2' => (bool) $cfg['v2'],
            'antikill' => (bool) $cfg['antikill'],
            'proxy' => (bool) $cfg['proxy'],
            'captcha' => (bool) $cfg['captcha'],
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

        // V1 dan V2 saling menggantikan (V2 sudah mencakup V1)
        if ($on && $key === 'v1') {
            $cfg['v2'] = false;
        }
        if ($on && $key === 'v2') {
            $cfg['v1'] = false;
        }

        // Anti-terkunci: IP admin yang sedang membuka panel otomatis di-whitelist
        $extra = '';
        if ($on && in_array($key, ['v1', 'v2', 'captcha'], true)) {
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

        $names = ['v1' => 'ANTI DDOS V1', 'v2' => 'ANTI DDOS V2', 'antikill' => 'ANTI KILL', 'proxy' => 'Mode proxy/Cloudflare', 'captcha' => 'CAPTCHA'];

        return redirect()->route('admin.guard')
            ->with('rexzzy_ok', $names[$key] . ($on ? ' diaktifkan' : ' dinonaktifkan') . '. Diterapkan dalam ±5 detik.' . $extra);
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
    // Aksi cepat (dari halaman Anti DDoS dan dari Tools)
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
    <h1>Anti DDoS<small>Aktifkan / nonaktifkan proteksi server.</small></h1>
    <ol class="breadcrumb">
        <li><a href="{{ route('admin.index') }}">Admin</a></li>
        <li class="active">Anti DDoS</li>
    </ol>
@endsection

@section('content')
@php
    $rgCards = [
        'captcha' => [
            'label' => 'CAPTCHA', 'icon' => 'fa-check-square-o',
            'desc' => 'Pengunjung wajib lolos verifikasi captcha sebelum membuka panel, plus anti flood (rate limit). White IP tetap diverifikasi tetapi tidak pernah kena rate limit / 429. API & Wings tidak terpengaruh.',
        ],
        'v1' => [
            'label' => 'ANTI DDOS V1', 'icon' => 'fa-shield',
            'desc' => 'Proteksi ringan dan aman: batas koneksi per IP ke web/Wings/SFTP, rate-limit login SSH, buang paket invalid, dan filter SYN flood. Tidak memblokir otomatis.',
        ],
        'v2' => [
            'label' => 'ANTI DDOS V2', 'icon' => 'fa-bolt',
            'desc' => 'Mode ketat (sudah mencakup V1): limit lebih rendah, filter UDP/ICMP flood, dan blokir otomatis 1 jam untuk IP yang flood koneksi atau brute force SSH.',
        ],
        'antikill' => [
            'label' => 'ANTI KILL', 'icon' => 'fa-heartbeat',
            'desc' => 'Menjaga layanan penting (Wings, Nginx, PHP-FPM, MariaDB, Redis, queue panel, SSH) agar otomatis hidup lagi jika dimatikan atau di-kill.',
        ],
    ];
    $m = $state !== null && isset($state['mode']) && is_array($state['mode']) ? $state['mode'] : [];
    $banList = $state !== null && isset($state['bans']) && is_array($state['bans']) ? $state['bans'] : [];
    $svcList = $state !== null && isset($state['services']) && is_array($state['services']) ? $state['services'] : [];
    $errList = $state !== null && isset($state['errors']) && is_array($state['errors']) ? $state['errors'] : [];
@endphp
<style>
    .rg-grid{display:flex;flex-wrap:wrap;gap:18px;}
    .rg-card{flex:1 1 260px;padding:16px;border:2px solid var(--rx-border,#d2d6de);border-radius:8px;background:var(--rx-box,#ffffff);color:var(--rx-text,#333333);position:relative;}
    .rg-card.rg-on{border-color:#00a65a;box-shadow:0 0 0 3px rgba(0,166,90,.22);}
    .rg-card h4{margin:0 0 6px;font-weight:700;letter-spacing:.5px;}
    .rg-card h4 .fa{margin-right:6px;}
    .rg-card p{font-size:12px;opacity:.8;min-height:72px;}
    .rg-badge{position:absolute;top:14px;right:14px;font-size:10px;font-weight:700;padding:3px 8px;border-radius:10px;letter-spacing:.5px;color:#ffffff;background:#8a8f98;}
    .rg-on .rg-badge{background:#00a65a;}

    /* Switch gaya iOS */
    .rg-row{display:flex;align-items:center;justify-content:space-between;margin-top:8px;}
    .rg-state{font-weight:700;font-size:13px;letter-spacing:.5px;}
    .rg-switch{position:relative;display:inline-block;width:64px;height:34px;padding:0;border:0;border-radius:34px;background:#9a9a9a;cursor:pointer;outline:none;transition:background .25s ease;flex-shrink:0;}
    .rg-switch:before{content:"";position:absolute;top:3px;left:3px;width:28px;height:28px;border-radius:50%;background:#ffffff;box-shadow:0 1px 4px rgba(0,0,0,.35);transition:transform .25s ease,width .15s ease;}
    .rg-switch.rg-sw-on{background:#4cd964;}
    .rg-switch.rg-sw-on:before{transform:translateX(30px);}
    .rg-switch:active:before{width:32px;}
    .rg-switch.rg-sw-on:active:before{transform:translateX(26px);}
</style>

<div class="row">
    <div class="col-xs-12">
        @if(session('rexzzy_ok'))
            <div class="alert alert-success">{{ session('rexzzy_ok') }}</div>
        @endif
        @if(session('rexzzy_error'))
            <div class="alert alert-danger">{{ session('rexzzy_error') }}</div>
        @endif

        @if($state === null)
            <div class="alert alert-warning">
                <strong>Layanan Guard belum berjalan.</strong> Pengaturan di bawah baru berlaku setelah layanan aktif.
                Cek di VPS: <code>systemctl status rexzzy-guard</code> (atau jalankan ulang script install sebagai root).
            </div>
        @else
            <div class="alert alert-success" style="margin-bottom:15px;">
                Layanan Guard <strong>aktif</strong> • terakhir update {{ date('H:i:s', (int) $state['ts']) }}
                @if(isset($state['rules_ok']) && !$state['rules_ok'])
                    • <strong>aturan firewall gagal diterapkan sebagian</strong>
                @endif
            </div>
        @endif

        <div class="box box-primary">
            <div class="box-header with-border">
                <h3 class="box-title"><i class="fa fa-bolt"></i> Proteksi</h3>
            </div>
            <div class="box-body">
                <div class="rg-grid">
                    @foreach($rgCards as $rgKey => $rgC)
                        @php $on = !empty($cfg[$rgKey]); @endphp
                        <div class="rg-card {{ $on ? 'rg-on' : '' }}">
                            <span class="rg-badge">{{ $on ? 'AKTIF' : 'NONAKTIF' }}</span>
                            <h4><i class="fa {{ $rgC['icon'] }}"></i> {{ $rgC['label'] }}</h4>
                            <p>{{ $rgC['desc'] }}</p>
                            <form method="POST" action="{{ route('admin.guard.toggle') }}">
                                {{ csrf_field() }}
                                <input type="hidden" name="key" value="{{ $rgKey }}">
                                <input type="hidden" name="value" value="{{ $on ? 'off' : 'on' }}">
                                <div class="rg-row">
                                    <span class="rg-state">{{ $on ? 'Aktif' : 'Nonaktif' }}</span>
                                    <button type="submit" class="rg-switch {{ $on ? 'rg-sw-on' : '' }}" title="{{ $on ? 'Klik untuk menonaktifkan' : 'Klik untuk mengaktifkan' }}" aria-label="{{ $rgC['label'] }}"></button>
                                </div>
                            </form>
                        </div>
                    @endforeach
                </div>
            </div>
            <div class="box-footer">
                <span class="text-muted">V1 dan V2 saling menggantikan (mengaktifkan salah satu mematikan yang lain). ANTI KILL dan CAPTCHA berjalan terpisah. IP kamu ({{ $myIp }}) otomatis masuk whitelist saat V1/V2/CAPTCHA diaktifkan. CAPTCHA memasang/memulihkan public/index.php panel otomatis dalam ±5 detik.</span>
            </div>
        </div>

        <div class="box box-primary">
            <div class="box-header with-border">
                <h3 class="box-title"><i class="fa fa-cloud"></i> Panel di belakang Cloudflare / proxy</h3>
            </div>
            <form method="POST" action="{{ route('admin.guard.toggle') }}">
                {{ csrf_field() }}
                <input type="hidden" name="key" value="proxy">
                <input type="hidden" name="value" value="{{ !empty($cfg['proxy']) ? 'off' : 'on' }}">
                <div class="box-body">
                    <p class="text-muted">
                        Jika panel kamu lewat Cloudflare atau reverse proxy, semua pengunjung terlihat berasal dari beberapa IP proxy saja.
                        Aktifkan mode ini agar batas koneksi per IP dan blokir otomatis tidak diterapkan ke port web (80/443) dan tidak memblokir proxy.
                    </p>
                    <button type="submit" class="btn {{ !empty($cfg['proxy']) ? 'btn-danger' : 'btn-primary' }}">
                        {{ !empty($cfg['proxy']) ? 'Nonaktifkan mode proxy' : 'Aktifkan mode proxy' }}
                    </button>
                    <span class="label label-{{ !empty($cfg['proxy']) ? 'success' : 'default' }}" style="margin-left:8px;">{{ !empty($cfg['proxy']) ? 'AKTIF' : 'NONAKTIF' }}</span>
                </div>
            </form>
        </div>

        <div class="box box-primary">
            <div class="box-header with-border">
                <h3 class="box-title"><i class="fa fa-check-circle"></i> Whitelist IP</h3>
            </div>
            <form method="POST" action="{{ route('admin.guard.whitelist.add') }}">
                {{ csrf_field() }}
                <div class="box-body">
                    <p class="text-muted">IP di whitelist tidak pernah dibatasi atau diblokir (termasuk rate limit / 429 CAPTCHA, tetapi tetap harus lolos verifikasi captcha). IP node (Wings) dan IP lokal VPS otomatis masuk whitelist.</p>
                    <div class="input-group">
                        <input type="text" name="ips" class="form-control" placeholder="Contoh: 1.2.3.4 atau 1.2.3.4,5.6.7.8" autocomplete="off">
                        <span class="input-group-btn">
                            <button type="submit" class="btn btn-primary"><i class="fa fa-plus"></i> Tambahkan</button>
                        </span>
                    </div>
                </div>
            </form>
            <div class="box-body table-responsive no-padding">
                @if(count($cfg['whitelist']) === 0)
                    <p class="text-muted" style="padding:6px 15px 12px;margin:0;">Whitelist manual masih kosong.</p>
                @else
                    <table class="table table-hover">
                        <thead><tr><th>IP</th><th class="text-right">Aksi</th></tr></thead>
                        <tbody>
                            @foreach($cfg['whitelist'] as $wip)
                                <tr>
                                    <td><code>{{ $wip }}</code>@if($wip === $myIp) <span class="label label-success">IP kamu</span>@endif</td>
                                    <td class="text-right">
                                        <form method="POST" action="{{ route('admin.guard.whitelist.remove') }}" style="display:inline;">
                                            {{ csrf_field() }}
                                            <input type="hidden" name="ip" value="{{ $wip }}">
                                            <button type="submit" class="btn btn-xs btn-danger"><i class="fa fa-trash"></i> Hapus</button>
                                        </form>
                                    </td>
                                </tr>
                            @endforeach
                        </tbody>
                    </table>
                @endif
            </div>
        </div>

        <div class="box box-primary">
            <div class="box-header with-border">
                <h3 class="box-title"><i class="fa fa-ban"></i> IP terblokir</h3>
                @if(count($banList) > 0)
                    <div class="box-tools pull-right">
                        <form method="POST" action="{{ route('admin.guard.unblock') }}" style="display:inline;">
                            {{ csrf_field() }}
                            <input type="hidden" name="ip" value="all">
                            <button type="submit" class="btn btn-xs btn-default"><i class="fa fa-unlock"></i> Buka semua</button>
                        </form>
                    </div>
                @endif
            </div>
            <div class="box-body table-responsive no-padding">
                @if(count($banList) === 0)
                    <p class="text-muted" style="padding:12px 15px;margin:0;">Tidak ada IP yang sedang diblokir.</p>
                @else
                    <table class="table table-hover">
                        <thead><tr><th>IP</th><th>Alasan</th><th>Sampai</th><th class="text-right">Aksi</th></tr></thead>
                        <tbody>
                            @foreach($banList as $b)
                                <tr>
                                    <td><code>{{ $b['ip'] }}</code></td>
                                    <td>{{ $b['reason'] }}</td>
                                    <td>{{ (int) $b['until'] > 0 ? date('d M H:i', (int) $b['until']) : 'permanen' }}</td>
                                    <td class="text-right">
                                        <form method="POST" action="{{ route('admin.guard.unblock') }}" style="display:inline;">
                                            {{ csrf_field() }}
                                            <input type="hidden" name="ip" value="{{ $b['ip'] }}">
                                            <button type="submit" class="btn btn-xs btn-default"><i class="fa fa-unlock"></i> Buka blokir</button>
                                        </form>
                                    </td>
                                </tr>
                            @endforeach
                        </tbody>
                    </table>
                @endif
            </div>
        </div>

        @if(count($svcList) > 0)
        <div class="box box-primary">
            <div class="box-header with-border">
                <h3 class="box-title"><i class="fa fa-heartbeat"></i> Layanan yang dijaga (Anti Kill)</h3>
            </div>
            <div class="box-body table-responsive no-padding">
                <table class="table table-hover">
                    <thead><tr><th>Layanan</th><th>Status</th></tr></thead>
                    <tbody>
                        @foreach($svcList as $svc)
                            <tr>
                                <td>{{ $svc['name'] }}</td>
                                <td><span class="label label-{{ !empty($svc['active']) ? 'success' : 'danger' }}">{{ !empty($svc['active']) ? 'berjalan' : 'mati' }}</span></td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </div>
            <div class="box-footer">
                <span class="text-muted small">Jika ANTI KILL aktif, layanan di atas yang mati akan dihidupkan lagi otomatis. Nonaktifkan ANTI KILL sebelum mematikan layanan secara sengaja (misal update).</span>
            </div>
        </div>
        @endif

        @if(count($errList) > 0)
            <div class="alert alert-warning">
                <strong>Catatan Guard:</strong>
                <ul style="margin:6px 0 0;padding-left:18px;">
                    @foreach($errList as $er)
                        <li>{{ $er }}</li>
                    @endforeach
                </ul>
            </div>
        @endif
    </div>
</div>
@endsection
RXGUARDVIEW

# ---------- 1c4. Daemon Guard (root): Anti DDoS V1/V2, Anti Kill, monitor IP & SSH ----------
echo "🛡️ Memasang layanan Guard (Anti DDoS / Anti Kill)..."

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
    printf '{"v1":false,"v2":false,"antikill":false,"proxy":false,"captcha":false,"whitelist":[],"node_ips":[]}' > "$GUARD_DIR/config.json"
fi
if [[ ! -f "$GUARD_DIR/queue.txt" ]]; then
    : > "$GUARD_DIR/queue.txt"
fi
chown "$OWNER" "$GUARD_DIR/config.json" "$GUARD_DIR/queue.txt"
chmod 664 "$GUARD_DIR/config.json" "$GUARD_DIR/queue.txt"

# captcha.sh dipasang/dilepas oleh Guard (root) saat tombol CAPTCHA diaktifkan / dinonaktifkan
CAPTCHA_DIR="/usr/local/share/rexzzy-guard"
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
printf '%s' "$PTERO/public" > "$GUARD_DIR/public_dir"
chmod 644 "$GUARD_DIR/public_dir"

if [[ "$GUARD_OK" -eq 1 ]]; then
cat > "${GUARD_BIN}.new" <<'RXGUARDPY'
#!/usr/bin/env python3
# Rexzzy Guard - Anti DDoS V1/V2, Anti Kill, monitor IP & SSH (berjalan sebagai root).
# Panel (www-data) hanya menulis config.json dan queue.txt; semua perintah divalidasi di sini.
import fcntl
import ipaddress
import json
import os
import re
import signal
import socket
import struct
import subprocess
import sys
import tempfile
import time

BASE = "/var/lib/rexzzy-guard"
CFG_FILE = BASE + "/config.json"
QUEUE_FILE = BASE + "/queue.txt"
STATE_FILE = BASE + "/state.json"
BANS_FILE = BASE + "/bans.json"
PUBLIC_FILE = BASE + "/public_dir"
CAPTCHA_SH = "/usr/local/share/rexzzy-guard/captcha.sh"
CAPTCHA_MARK = b"REXZZY_CAPTCHA_V1"
CH_RAW = "REXZZY_RAW"
CH_IN = "REXZZY_GUARD"
DROPIN = "rexzzy-antikill.conf"

LOOP_SECONDS = 5
BAN_SECONDS = 3600
FLOOD_CONNS = 250      # V2: total koneksi TCP + flow UDP dari 1 IP
FLOOD_SYN = 50         # V2: koneksi half-open dari 1 IP
SUS_CONNS = 120        # penanda "mencurigakan" di monitor
SUS_SYN = 25
SSH_FAILS = 15         # V2: gagal login SSH dalam 10 menit
SSH_WINDOW = 600

WANT_UNITS = {"wings", "nginx", "mariadb", "mysql", "redis-server", "redis", "pteroq", "ssh", "sshd"}
PRIVATE_NETS = ["10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16", "127.0.0.0/8"]

LIMITS = {
    1: {"syn": "400/sec", "syn_burst": "800", "web": 150, "wings": 80, "ssh": "6/min", "ssh_burst": "10"},
    2: {"syn": "150/sec", "syn_burst": "300", "web": 60, "wings": 40, "ssh": "4/min", "ssh_burst": "6",
        "udp": "4000/sec", "udp_burst": "8000", "icmp": "5/sec", "icmp_burst": "10"},
}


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
            raw = f.read(131072)
        value = json.loads(raw)
        return value if isinstance(value, type(default)) else default
    except Exception:  # noqa
        return default


def write_atomic(path, obj, mode=0o644):
    fd, tmp = tempfile.mkstemp(dir=BASE, prefix=".tmp-")
    try:
        with os.fdopen(fd, "w") as f:
            json.dump(obj, f)
        os.chmod(tmp, mode)
        os.replace(tmp, path)
    except Exception:  # noqa
        try:
            os.unlink(tmp)
        except OSError:
            pass


def parse_ip(value):
    try:
        ip = ipaddress.ip_address(str(value).strip())
    except ValueError:
        return None
    return ip if ip.version == 4 else None


def load_cfg():
    raw = read_json(CFG_FILE, {})
    cfg = {}
    for k in ("v1", "v2", "antikill", "proxy", "captcha"):
        cfg[k] = bool(raw.get(k, False))
    if cfg["v2"]:
        cfg["v1"] = False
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
    raw = read_json(BANS_FILE, {})
    bans = {}
    for ip, b in raw.items():
        if parse_ip(ip) is None or not isinstance(b, dict):
            continue
        bans[ip] = {
            "until": int(b.get("until", 0) or 0),
            "reason": str(b.get("reason", ""))[:80],
            "manual": bool(b.get("manual", False)),
        }
    return bans


def save_bans(bans):
    write_atomic(BANS_FILE, bans, 0o600)


# ---------------------------------------------------------------- jaringan

def local_ips():
    ips = set(["127.0.0.1"])
    r = run(["ip", "-4", "-o", "addr"])
    for m in re.finditer(r"inet (\d+\.\d+\.\d+\.\d+)/", r.stdout):
        ips.add(m.group(1))
    return ips


def detect_ports():
    ssh = []
    try:
        with open("/etc/ssh/sshd_config") as f:
            for line in f:
                m = re.match(r"^\s*Port\s+(\d+)", line)
                if m:
                    ssh.append(int(m.group(1)))
    except OSError:
        pass
    if not ssh:
        ssh = [22]
    wings = []
    try:
        with open("/etc/pterodactyl/config.yml") as f:
            text = f.read()
        for m in re.finditer(r"^\s{2}port:\s*(\d+)", text, re.M):
            wings.append(int(m.group(1)))
        for m in re.finditer(r"bind_port:\s*(\d+)", text):
            wings.append(int(m.group(1)))
    except OSError:
        pass
    if not wings:
        wings = [8080, 2022]
    return {"ssh": sorted(set(ssh))[:5], "wings": sorted(set(wings))[:5]}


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


def scan(local, proxy):
    """Hitung koneksi per IP sumber (IP publik saja)."""
    stats = {}

    def add(src, proto, state):
        s = stats.get(src)
        if s is None:
            s = stats[src] = {"conns": 0, "syn": 0, "udp": 0}
        if proto == "udp":
            s["udp"] += 1
        else:
            s["conns"] += 1
            if state in ("SYN_RECV", "SYN_SENT"):
                s["syn"] += 1

    if os.path.exists("/proc/net/nf_conntrack"):
        try:
            with open("/proc/net/nf_conntrack") as f:
                for line in f:
                    m = CT_RE.match(line)
                    if not m:
                        continue
                    proto, state, src, dst, sport, dport = m.groups()
                    if proto == "tcp":
                        if state not in ("ESTABLISHED", "SYN_RECV", "SYN_SENT"):
                            continue
                        if proxy and dport in ("80", "443"):
                            continue
                    elif proto != "udp":
                        continue
                    if src in local or not is_pub(src):
                        continue
                    add(src, proto, state)
            return stats
        except OSError:
            stats = {}

    # fallback: hanya koneksi yang berakhir di host (bukan container)
    for path in ("/proc/net/tcp", "/proc/net/tcp6"):
        try:
            with open(path) as f:
                lines = f.read().splitlines()[1:]
        except OSError:
            continue
        for line in lines:
            p = line.split()
            if len(p) < 4:
                continue
            try:
                lport = int(p[1].split(":")[1], 16)
                src = hex_ip(p[2].split(":")[0])
            except (ValueError, IndexError):
                continue
            if not src or src in local or not is_pub(src):
                continue
            if proxy and lport in (80, 443):
                continue
            if p[3] == "01":
                add(src, "tcp", "ESTABLISHED")
            elif p[3] == "03":
                add(src, "tcp", "SYN_RECV")
    return stats


# ---------------------------------------------------------------- SSH

WHO_RE = re.compile(r"^(\S+)\s+(\S+)\s+(\d{4}-\d{2}-\d{2}\s+\d{2}:\d{2})\s+(\S+)\s+(\d+)\s*(?:\(([^)]*)\))?")


def list_ssh():
    out = []
    r = run(["who", "-u"])
    for line in r.stdout.splitlines():
        m = WHO_RE.match(line)
        if not m:
            continue
        user, tty, since, _idle, pid, host = m.groups()
        pid = int(pid)
        try:
            with open("/proc/%d/cmdline" % pid, "rb") as f:
                cmd = f.read().replace(b"\0", b" ").decode("utf-8", "ignore")
        except OSError:
            continue
        if not cmd.startswith("sshd:"):
            continue
        out.append({"pid": pid, "user": user, "tty": tty, "since": since, "ip": host or "-"})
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
        path = None
        for p in ("/var/log/auth.log", "/var/log/secure"):
            if os.path.exists(p):
                path = p
                break
        if path:
            try:
                size = os.path.getsize(path)
            except OSError:
                size = None
            if size is not None:
                if self.path != path or self.pos is None:
                    self.path = path
                    self.pos = size
                else:
                    if size < self.pos:
                        self.pos = 0
                    if size > self.pos:
                        try:
                            with open(path, "rb") as f:
                                f.seek(self.pos)
                                data = f.read(min(size - self.pos, 1 << 20))
                            self.pos += len(data)
                            for m in self.RE.finditer(data.decode("utf-8", "ignore")):
                                self.events.append((now, m.group(2)))
                        except OSError:
                            pass
        self.events = [e for e in self.events if now - e[0] <= SSH_WINDOW]

    def counts(self):
        d = {}
        for _t, ip in self.events:
            d[ip] = d.get(ip, 0) + 1
        return d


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
        try:
            fcntl.flock(fd, fcntl.LOCK_UN)
        finally:
            os.close(fd)

    changed = False
    for line in data.splitlines()[:200]:
        parts = line.strip().split()
        if not parts:
            continue
        cmd = parts[0]
        arg = parts[1] if len(parts) > 1 else ""
        if cmd == "block":
            ip = parse_ip(arg)
            if ip and ip.is_global and str(ip) not in wl:
                bans[str(ip)] = {"until": 0, "reason": "manual (panel)", "manual": True}
                changed = True
                log("blokir manual %s" % ip)
        elif cmd == "unblock":
            ip = parse_ip(arg)
            if ip and str(ip) in bans:
                del bans[str(ip)]
                changed = True
                log("buka blokir %s" % ip)
        elif cmd == "unblockall":
            if bans:
                bans.clear()
                changed = True
                log("semua blokir dibuka")
        elif cmd == "killssh" and arg.isdigit():
            kill_ssh(int(arg))
    return changed


# ---------------------------------------------------------------- iptables

def ipt(args, table="filter"):
    r = run(["iptables", "-w", "5", "-t", table] + args)
    return r.returncode == 0, (r.stderr or "").strip()


def restore(table, lines):
    text = "*%s\n%s\nCOMMIT\n" % (table, "\n".join(lines))
    err = ""
    for extra in (["-w", "5"], []):
        r = run(["iptables-restore", "--noflush"] + extra, timeout=30, data=text)
        if r.returncode == 0:
            return True, ""
        err = (r.stderr or "").strip()
    return False, err


def raw_lines(cfg, wl, bans, minimal=False):
    c = CH_RAW
    L = [":%s - [0:0]" % c, "-A %s -i lo -j RETURN" % c]
    for n in PRIVATE_NETS:
        L.append("-A %s -s %s -j RETURN" % (c, n))
    for ip in sorted(wl):
        L.append("-A %s -s %s -j RETURN" % (c, ip))
    for ip in sorted(bans):
        L.append("-A %s -s %s -j DROP" % (c, ip))
    if minimal or not (cfg["v1"] or cfg["v2"]):
        return L
    lim = LIMITS[2 if cfg["v2"] else 1]
    L.append("-A %s -p tcp --syn -m hashlimit --hashlimit-above %s --hashlimit-burst %s --hashlimit-mode srcip "
             "--hashlimit-name rx_syn --hashlimit-htable-expire 10000 -j DROP" % (c, lim["syn"], lim["syn_burst"]))
    if cfg["v2"]:
        L.append("-A %s -p udp -m hashlimit --hashlimit-above %s --hashlimit-burst %s --hashlimit-mode srcip "
                 "--hashlimit-name rx_udp --hashlimit-htable-expire 10000 -j DROP" % (c, lim["udp"], lim["udp_burst"]))
        L.append("-A %s -p icmp --icmp-type echo-request -m hashlimit --hashlimit-above %s --hashlimit-burst %s "
                 "--hashlimit-mode srcip --hashlimit-name rx_icmp --hashlimit-htable-expire 10000 -j DROP"
                 % (c, lim["icmp"], lim["icmp_burst"]))
    return L


def in_lines(cfg, wl, ports, minimal=False):
    c = CH_IN
    L = [":%s - [0:0]" % c, "-A %s -i lo -j RETURN" % c]
    for n in PRIVATE_NETS:
        L.append("-A %s -s %s -j RETURN" % (c, n))
    for ip in sorted(wl):
        L.append("-A %s -s %s -j RETURN" % (c, ip))
    if minimal or not (cfg["v1"] or cfg["v2"]):
        return L
    lim = LIMITS[2 if cfg["v2"] else 1]
    L.append("-A %s -m conntrack --ctstate INVALID -j DROP" % c)
    L.append("-A %s -m conntrack --ctstate ESTABLISHED,RELATED -j RETURN" % c)
    for p in ports["ssh"]:
        L.append("-A %s -p tcp --dport %d --syn -m hashlimit --hashlimit-above %s --hashlimit-burst %s "
                 "--hashlimit-mode srcip --hashlimit-name rx_ssh%d --hashlimit-htable-expire 120000 -j DROP"
                 % (c, p, lim["ssh"], lim["ssh_burst"], p))
    if not cfg["proxy"]:
        L.append("-A %s -p tcp --syn -m multiport --dports 80,443 -m connlimit --connlimit-above %d "
                 "--connlimit-mask 32 -j DROP" % (c, lim["web"]))
    if ports["wings"]:
        L.append("-A %s -p tcp --syn -m multiport --dports %s -m connlimit --connlimit-above %d "
                 "--connlimit-mask 32 -j DROP" % (c, ",".join(str(x) for x in ports["wings"]), lim["wings"]))
    return L


def apply_rules(cfg, wl, bans, ports, rebuild):
    errs = []
    targets = (("raw", CH_RAW, "PREROUTING"), ("filter", CH_IN, "INPUT"))
    for table, chain, parent in targets:
        created, _ = ipt(["-N", chain], table)
        if created:
            rebuild = True
        ok, _ = ipt(["-C", parent, "-j", chain], table)
        if not ok:
            ok2, e = ipt(["-I", parent, "1", "-j", chain], table)
            rebuild = True
            if not ok2:
                errs.append("tidak bisa memasang chain %s: %s" % (chain, e[:80]))
    if not rebuild:
        return True, errs
    all_ok = True
    for table, build in (("raw", lambda m: raw_lines(cfg, wl, bans, m)), ("filter", lambda m: in_lines(cfg, wl, ports, m))):
        ok, e = restore(table, build(False))
        if not ok:
            all_ok = False
            errs.append("aturan tabel %s gagal (%s), memakai aturan minimal" % (table, e[:100]))
            ok, e = restore(table, build(True))
            if not ok:
                errs.append("aturan minimal tabel %s juga gagal: %s" % (table, e[:100]))
    return all_ok, errs


def cleanup():
    for table, chain, parent in (("raw", CH_RAW, "PREROUTING"), ("filter", CH_IN, "INPUT")):
        for _ in range(10):
            ok, _e = ipt(["-D", parent, "-j", chain], table)
            if not ok:
                break
        ipt(["-F", chain], table)
        ipt(["-X", chain], table)


# ---------------------------------------------------------------- Anti Kill

_units = {"t": 0, "list": []}


def watch_units():
    if time.time() - _units["t"] < 60:
        return _units["list"]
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
    return _units["list"]


def antikill_dropins(units, on):
    changed = False
    for u in units:
        d = "/etc/systemd/system/%s.service.d" % u
        f = d + "/" + DROPIN
        if on:
            if not os.path.exists(f):
                try:
                    os.makedirs(d, exist_ok=True)
                    with open(f, "w") as fh:
                        fh.write("[Unit]\nStartLimitIntervalSec=0\n\n[Service]\nRestart=always\nRestartSec=3\n")
                    changed = True
                except OSError as e:
                    log("drop-in %s gagal: %s" % (u, e))
        else:
            if os.path.exists(f):
                try:
                    os.unlink(f)
                    changed = True
                    try:
                        os.rmdir(d)
                    except OSError:
                        pass
                except OSError:
                    pass
    if changed:
        run(["systemctl", "daemon-reload"])
    return changed


def service_status(units):
    if not units:
        return []
    r = run(["systemctl", "is-active"] + [u + ".service" for u in units])
    states = r.stdout.split()
    out = []
    for i, u in enumerate(units):
        st = states[i] if i < len(states) else "unknown"
        out.append({"name": u, "active": st in ("active", "activating"), "state": st})
    return out


# ---------------------------------------------------------------- Captcha

_cap = {"t": 0, "err": ""}


def public_dir():
    p = ""
    try:
        with open(PUBLIC_FILE) as f:
            p = f.read().strip()
    except OSError:
        pass
    return p if p.startswith("/") and os.path.isdir(p) else "/var/www/pterodactyl/public"


def captcha_files(pub):
    """(terpasang/wrapper aktif, lengkap)"""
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
        _cap["err"] = "captcha.sh tidak ada di %s (taruh captcha.sh satu folder dengan pr17.sh lalu jalankan ulang pr17.sh)" % CAPTCHA_SH
        return wrapped, _cap["err"]
    env = dict(os.environ)
    env["RX_PUBLIC_DIR"] = pub
    r = run(["bash", CAPTCHA_SH, "install" if want else "uninstall"], timeout=60, env=env)
    wrapped, full = captcha_files(pub)
    if (full if want else not wrapped):
        _cap["err"] = ""
        log("captcha %s" % ("dipasang" if want else "dilepas"))
        return wrapped, ""
    tail = ((r.stdout or "") + (r.stderr or "")).strip().splitlines()
    _cap["err"] = (tail[-1] if tail else "captcha.sh gagal")[:140]
    log("captcha gagal: %s" % _cap["err"])
    return wrapped, _cap["err"]


# ---------------------------------------------------------------- loop utama

def main_loop():
    os.makedirs(BASE, mode=0o755, exist_ok=True)
    stop = {"v": False}

    def handler(_s, _f):
        stop["v"] = True

    signal.signal(signal.SIGTERM, handler)
    signal.signal(signal.SIGINT, handler)

    bans = load_bans()
    auth = AuthWatch()
    ports = detect_ports()
    ports_t = time.time()
    last_sig = None
    last_apply = 0
    last_restart = {}
    ak_state = None
    ak_t = 0
    svc = []
    svc_t = 0
    cap_on = False
    cap_err = ""
    errors = []
    rules_ok = True
    log("Rexzzy Guard berjalan")

    while not stop["v"]:
        t0 = time.time()
        now = int(t0)
        try:
            cfg = load_cfg()
            local = local_ips()
            wl_all = set(cfg["wl"]) | local
            if t0 - ports_t > 60:
                ports = detect_ports()
                ports_t = t0

            ssh = list_ssh()
            changed = process_queue(bans, wl_all)

            for ip in [i for i, b in bans.items() if b["until"] and b["until"] <= now]:
                del bans[ip]
                changed = True
            for ip in [i for i in bans if i in wl_all]:
                del bans[ip]
                changed = True

            stats = scan(local, cfg["proxy"])
            auth.poll(now)
            fails = auth.counts()

            if cfg["v2"]:
                for ip, s in stats.items():
                    if ip in bans or ip in wl_all:
                        continue
                    if s["conns"] + s["udp"] > FLOOD_CONNS or s["syn"] > FLOOD_SYN:
                        bans[ip] = {"until": now + BAN_SECONDS, "manual": False,
                                    "reason": "flood: %d koneksi, %d SYN, %d UDP" % (s["conns"], s["syn"], s["udp"])}
                        changed = True
                        log("auto-ban %s (flood)" % ip)
                for ip, c in fails.items():
                    pip = parse_ip(ip)
                    if c >= SSH_FAILS and ip not in bans and ip not in wl_all and pip and pip.is_global:
                        bans[ip] = {"until": now + BAN_SECONDS, "manual": False, "reason": "brute force SSH (%d gagal)" % c}
                        changed = True
                        log("auto-ban %s (ssh brute force)" % ip)

            if changed:
                save_bans(bans)

            sig = json.dumps([cfg["v1"], cfg["v2"], cfg["proxy"], sorted(wl_all), sorted(bans), ports], sort_keys=True)
            if sig != last_sig or now - last_apply >= 15:
                rules_ok, errors = apply_rules(cfg, wl_all, bans, ports, sig != last_sig)
                last_sig = sig
                last_apply = now

            cap_on, cap_err = captcha_sync(cfg["captcha"], now)

            units = watch_units()
            if ak_state != cfg["antikill"] or now - ak_t >= 60:
                antikill_dropins(units, cfg["antikill"])
                ak_state = cfg["antikill"]
                ak_t = now
            if now - svc_t >= 10:
                svc = service_status(units)
                svc_t = now
                if cfg["antikill"]:
                    for s in svc:
                        if not s["active"] and now - last_restart.get(s["name"], 0) > 30:
                            last_restart[s["name"]] = now
                            r = run(["systemctl", "restart", s["name"] + ".service"], timeout=60)
                            log("anti-kill: restart %s (%s)" % (s["name"], "ok" if r.returncode == 0 else "gagal"))

            top = []
            ordered = sorted(stats.items(), key=lambda kv: kv[1]["conns"] + kv[1]["udp"], reverse=True)[:15]
            for ip, s in ordered:
                top.append({
                    "ip": ip, "conns": s["conns"], "syn": s["syn"], "udp": s["udp"],
                    "wl": ip in wl_all,
                    "sus": (s["conns"] + s["udp"]) >= SUS_CONNS or s["syn"] >= SUS_SYN,
                })
            total = {
                "tcp": sum(s["conns"] for s in stats.values()),
                "syn": sum(s["syn"] for s in stats.values()),
                "udp": sum(s["udp"] for s in stats.values()),
                "ips": len(stats),
            }
            fail_list = [{"ip": ip, "count": c} for ip, c in sorted(fails.items(), key=lambda kv: kv[1], reverse=True)[:10]]

            write_atomic(STATE_FILE, {
                "ts": now,
                "mode": {"v1": cfg["v1"], "v2": cfg["v2"], "antikill": cfg["antikill"], "proxy": cfg["proxy"], "captcha": cfg["captcha"]},
                "captcha": {"installed": cap_on, "error": cap_err},
                "top": top,
                "total": total,
                "bans": [{"ip": ip, "until": b["until"], "reason": b["reason"], "manual": b["manual"]}
                         for ip, b in sorted(bans.items())],
                "ssh": ssh,
                "ssh_fail": fail_list,
                "services": svc,
                "rules_ok": rules_ok,
                "errors": (errors + (["CAPTCHA: " + cap_err] if cap_err else []))[:5],
            })
        except Exception as e:  # noqa
            log("error loop: %s" % e)

        left = LOOP_SECONDS - (time.time() - t0)
        if left > 0:
            time.sleep(left)

    log("Rexzzy Guard berhenti")


if __name__ == "__main__":
    action = sys.argv[1] if len(sys.argv) > 1 else "run"
    if action == "cleanup":
        cleanup()
    elif action == "run":
        main_loop()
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

if [[ "$GUARD_OK" -eq 1 ]]; then
cat > "$GUARD_UNIT" <<'RXGUARDUNIT'
[Unit]
Description=Rexzzy Guard (Anti DDoS, Anti Kill, monitor IP & SSH)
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
if ! grep -q "$GUARD_ROUTE_MARKER" "$ROUTES"; then
    cp -a "$ROUTES" "${ROUTES}.bak.guard.${TS}"
    cat >> "$ROUTES" <<'RXGROUTES'

/* REXZZY_GUARD_ROUTES */
Route::get('/anti-ddos', [\Pterodactyl\Http\Controllers\Admin\RexzzyGuardController::class, 'index'])->name('admin.guard');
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
echo "   • ANTI DDOS V1  : proteksi ringan (limit koneksi, filter SYN, rate-limit SSH)"
echo "   • ANTI DDOS V2  : mode ketat + blokir otomatis IP flood / brute force SSH"
echo "   • ANTI KILL     : layanan penting otomatis hidup lagi jika di-kill"
echo "   • CAPTCHA       : verifikasi captcha + anti flood (captcha.sh), white IP tetap verifikasi tapi tanpa rate limit/429"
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
after_content(guard, "@include('rexzzy.map')")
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
