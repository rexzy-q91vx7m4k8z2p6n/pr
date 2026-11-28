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

# ---- Upgrade guard lama (hanya ID 1) menjadi white admin pada file yang sudah terpasang ----
rx_migrate_guard() {
  local F="$1" B
  [ -f "$F" ] || return 0
  grep -q 'RexzzyWhite' "$F" && return 0
  grep -qE '(->id|->id\(\))[[:space:]]*!==[[:space:]]*1\b' "$F" || return 0
  command -v perl >/dev/null 2>&1 || return 0
  B="$F.bak_wl_$(date +%s)"
  cp "$F" "$B"
  perl -0777 -i -pe 's/(?:\(int\)\s*)?(\$[A-Za-z_]+(?:->user\(\))?->id|auth\(\)->id\(\))\s*!==\s*1\b/!\\Pterodactyl\\Helpers\\RexzzyWhite::is($1)/g' "$F"
  if grep -q 'RexzzyWhite' "$F" && { ! command -v php >/dev/null 2>&1 || php -l "$F" >/dev/null 2>&1; }; then
    echo "🔁 Guard lama diperbarui (white admin ikut dikecualikan): $F"
  else
    cp "$B" "$F"
    echo "⚠️  Gagal memperbarui guard lama, dikembalikan: $F"
  fi
  return 0
}

# Protect: kelola/lihat server orang lain di panel admin hanya ID 1
# Aman: tidak memakai exit (tidak bikin SSH logout), ada backup, cek syntax PHP, rollback otomatis, idempoten.
# Jalankan: bash pr31.sh   (panel lain: PANEL_DIR=/path/panel bash pr31.sh)

PANEL="${PANEL_DIR:-/var/www/pterodactyl}"
TS=$(date -u +"%Y-%m-%d-%H-%M-%S")
RC=0

inject() {
  # inject FILE MARKER PERL_REGEX GUARDFILE LABEL
  local F="$1" MARK="$2" RX="$3" G="$4" LABEL="$5" SOFT="$6"
  if [ ! -f "$F" ]; then echo "⏭️  $LABEL: file tidak ada ($F)"; return 0; fi
  if grep -q "$MARK" "$F"; then rx_migrate_guard "$F"; echo "⚠️  $LABEL: sudah terpasang"; return 0; fi
  cp "$F" "$F.bak_$TS"
  RX="$RX" G="$G" perl -0777 -i -pe '
    BEGIN { open(GF, "<", $ENV{G}) or die; local $/; $g = <GF>; close GF; $g =~ s/\s+\z//; $g = "\n" . $g; $rx = $ENV{RX}; }
    s/($rx)/$1$g/g
  ' "$F"
  if ! grep -q "$MARK" "$F"; then
    if [ "$SOFT" = "soft" ]; then rm -f "$F.bak_$TS"; echo "⏭️  $LABEL: tidak ada method yang cocok (dilewati)"; return 0; fi
    echo "❌ $LABEL: pola tidak cocok dengan versi panel ini, dibatalkan (file tidak diubah)"
    cp "$F.bak_$TS" "$F"; rm -f "$F.bak_$TS"; RC=1; return 1
  fi
  if command -v php >/dev/null 2>&1 && ! php -l "$F" >/dev/null 2>&1; then
    echo "❌ $LABEL: syntax PHP error, dikembalikan ke backup"
    cp "$F.bak_$TS" "$F"; RC=1; return 1
  fi
  chmod 644 "$F" 2>/dev/null
  echo "🔒 $LABEL terpasang  (backup: $F.bak_$TS)"
  return 0
}

clear_cache() {
  if [ -f "$PANEL/artisan" ]; then
    ( cd "$PANEL" && php artisan view:clear >/dev/null 2>&1; php artisan optimize:clear >/dev/null 2>&1 )
  fi
}

main() {
  command -v perl >/dev/null 2>&1 || { echo "❌ perl tidak tersedia"; return 1; }
  [ -d "$PANEL/app" ] || { echo "❌ Panel tidak ditemukan di $PANEL (pakai PANEL_DIR=...)"; return 1; }
  rx_white_helper "$PANEL"
  echo "🚀 Protect: kelola/lihat server orang lain di panel admin hanya ID 1"
  G=$(mktemp)

  cat > "$G" <<'PHP'
        // PROTECT-ADMIN-SERVER
        $__pu = request()->user();
        if (!$__pu || (!\Pterodactyl\Helpers\RexzzyWhite::is($__pu->id) && (int) $server->owner_id !== (int) $__pu->id)) {
            \Illuminate\Support\Facades\Log::warning('PROTECT blocked', ['user' => optional(request()->user())->id, 'ip' => request()->ip(), 'url' => request()->fullUrl(), 'rule' => 'PROTECT-ADMIN-SERVER']);
            abort(403, '🚫 Akses ditolak! Anda hanya bisa mengelola server milik sendiri.');
        }
PHP
  inject "$PANEL/app/Http/Controllers/Admin/ServersController.php" "PROTECT-ADMIN-SERVER" 'public\s+function\s+(?!__construct\b)\w+\s*\([^)]*\bServer\s+\$server\b[^)]*\)[^{]*\{' "$G" "Admin ServersController"
  if [ -d "$PANEL/app/Http/Controllers/Admin/Servers" ]; then
    for f in "$PANEL"/app/Http/Controllers/Admin/Servers/*.php; do
      inject "$f" "PROTECT-ADMIN-SERVER" 'public\s+function\s+(?!__construct\b)\w+\s*\([^)]*\bServer\s+\$server\b[^)]*\)[^{]*\{' "$G" "Admin/Servers/$(basename "$f")" soft
    done
  fi

  cat > "$G" <<'PHP'
        // PROTECT-ADMIN-CREATE
        $__pu = request()->user();
        if (!$__pu || (!\Pterodactyl\Helpers\RexzzyWhite::is($__pu->id) && (int) request()->input('owner_id') !== (int) $__pu->id)) {
            \Illuminate\Support\Facades\Log::warning('PROTECT blocked', ['user' => optional(request()->user())->id, 'ip' => request()->ip(), 'url' => request()->fullUrl(), 'rule' => 'PROTECT-ADMIN-CREATE']);
            abort(403, '🚫 Anda hanya bisa membuat server untuk akun sendiri.');
        }
PHP
  inject "$PANEL/app/Http/Controllers/Admin/Servers/CreateServerController.php" "PROTECT-ADMIN-CREATE" 'public\s+function\s+store\s*\([^)]*\)[^{]*\{' "$G" "Create server (owner harus diri sendiri)"

  rm -f "$G"
  clear_cache
  echo ""
  if [ "$RC" = "0" ]; then echo "✅ Selesai: Protect: kelola/lihat server orang lain di panel admin hanya ID 1"; else echo "⚠️ Selesai dengan peringatan (lihat ❌ di atas)"; fi
  return $RC
}

main "$@"
