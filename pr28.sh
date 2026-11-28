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

# Proteksi: Sembunyikan server orang lain (toggle "Showing others' servers")
# Aman dijalankan dengan: bash pr28.sh  (tidak memakai exit, jadi tidak membuat SSH logout)

pr28_main() {
  local PANEL="${PANEL_DIR:-/var/www/pterodactyl}"
  local REL="app/Http/Controllers/Api/Client/ClientController.php"
  local REMOTE_PATH="$PANEL/$REL"
  local TIMESTAMP
  TIMESTAMP=$(date -u +"%Y-%m-%d-%H-%M-%S")

  echo "🚀 Memasang proteksi Sembunyikan Server Orang Lain..."

  if [ ! -f "$REMOTE_PATH" ]; then
    local FOUND
    FOUND=$(find /var/www -maxdepth 6 -path "*$REL" 2>/dev/null | head -n1)
    if [ -n "$FOUND" ]; then
      REMOTE_PATH="$FOUND"
      PANEL="${FOUND%/$REL}"
    fi
  fi

  if [ ! -f "$REMOTE_PATH" ]; then
    echo "❌ File tidak ditemukan: $REMOTE_PATH"
    echo "   Jalankan dengan: PANEL_DIR=/path/panel bash pr28.sh"
    return 1
  fi
  if ! command -v perl >/dev/null 2>&1; then
    echo "❌ perl tidak tersedia"
    return 1
  fi
  if ! grep -qE 'public[[:space:]]+function[[:space:]]+index[[:space:]]*\(' "$REMOTE_PATH"; then
    echo "❌ Fungsi index() tidak ditemukan di $REMOTE_PATH"
    return 1
  fi
  rx_white_helper "$PANEL"
  if grep -q "HIDE-OTHERS-SERVERS" "$REMOTE_PATH"; then
    rx_migrate_guard "$REMOTE_PATH"
    echo "⚠️ Proteksi sudah terpasang."
    return 0
  fi

  local BACKUP_PATH="${REMOTE_PATH}.bak_${TIMESTAMP}"
  cp "$REMOTE_PATH" "$BACKUP_PATH"
  echo "📦 Backup dibuat: $BACKUP_PATH"

  local GUARD
  GUARD=$(mktemp)
  cat > "$GUARD" <<'PHP'

        // HIDE-OTHERS-SERVERS
        // "Showing others' servers" (type=admin / admin-all): selain ID 1 => kosong
        if (in_array($request->query('type'), ['admin', 'admin-all'], true) && !\Pterodactyl\Helpers\RexzzyWhite::is($request->user()->id)) {
            return [
                'object' => 'list',
                'data' => [],
                'meta' => [
                    'pagination' => [
                        'total' => 0,
                        'count' => 0,
                        'per_page' => 50,
                        'current_page' => 1,
                        'total_pages' => 1,
                        'links' => [],
                    ],
                ],
            ];
        }
PHP

  GUARD="$GUARD" perl -0777 -i -pe '
  BEGIN { open(G, "<", $ENV{GUARD}) or die; local $/; $g = <G>; close G; $g =~ s/\s+\z//; }
  s/(public\s+function\s+index\s*\([^)]*\)[^{]*\{)/$1$g/
  ' "$REMOTE_PATH"
  rm -f "$GUARD"

  if ! grep -q "HIDE-OTHERS-SERVERS" "$REMOTE_PATH"; then
    echo "❌ Gagal menyisipkan guard, dikembalikan ke backup."
    cp "$BACKUP_PATH" "$REMOTE_PATH"
    return 1
  fi

  if command -v php >/dev/null 2>&1; then
    if ! php -l "$REMOTE_PATH" >/dev/null 2>&1; then
      echo "❌ Syntax PHP error, dikembalikan ke backup."
      cp "$BACKUP_PATH" "$REMOTE_PATH"
      return 1
    fi
  fi

  chmod 644 "$REMOTE_PATH"

  if [ -f "$PANEL/artisan" ]; then
    ( cd "$PANEL" && php artisan view:clear >/dev/null 2>&1; php artisan optimize:clear >/dev/null 2>&1 )
  fi

  echo ""
  echo "✅ Proteksi Sembunyikan Server Orang Lain berhasil dipasang!"
  echo "📂 Lokasi file: $REMOTE_PATH"
  echo "🗂️ Backup file lama: $BACKUP_PATH"
  echo "🔒 Selain ID 1: 'Showing others' servers' = kosong"
  echo "👑 ID 1: tetap melihat semua server"
  echo "↩️ Rollback: cp $BACKUP_PATH $REMOTE_PATH"
  return 0
}

pr28_main "$@"
