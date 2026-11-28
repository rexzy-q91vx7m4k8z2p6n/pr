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

rx_white_helper "/var/www/pterodactyl"


REMOTE_PATH="/var/www/pterodactyl/app/Services/Nodes/NodeUpdateService.php"
TIMESTAMP=$(date -u +"%Y-%m-%d-%H-%M-%S")
BACKUP_PATH="${REMOTE_PATH}.bak_${TIMESTAMP}"

echo "🚀 Memasang proteksi ANTI MAINTENANCE (khusus ID 1)..."

[ -f "$REMOTE_PATH" ] || { echo "❌ File tidak ditemukan: $REMOTE_PATH"; exit 1; }
command -v perl >/dev/null 2>&1 || { echo "❌ perl tidak tersedia"; exit 1; }

if grep -q "MAINTENANCE-LOCK" "$REMOTE_PATH"; then
  rx_migrate_guard "$REMOTE_PATH"
  echo "⚠️ Proteksi sudah terpasang."
  exit 0
fi

cp "$REMOTE_PATH" "$BACKUP_PATH"
echo "📦 Backup dibuat: $BACKUP_PATH"

# Disisipkan ke handle() ASLI (reset token & sinkron Wings tetap utuh)
GUARD=$(mktemp)
cat > "$GUARD" <<'PHP'

        // MAINTENANCE-LOCK
        $__mUser = request()->user();
        if ($__mUser && !\Pterodactyl\Helpers\RexzzyWhite::is($__mUser->id)) {
            if (!empty($data['maintenance_mode'])) {
                throw new \Pterodactyl\Exceptions\DisplayException('🚫 Akses ditolak! Hanya admin ID 1 yang bisa mengaktifkan maintenance node.');
            }
            // Paksa OFF
            $data['maintenance_mode'] = false;
        }
PHP

GUARD="$GUARD" perl -0777 -i -pe '
BEGIN { open(G, "<", $ENV{GUARD}) or die; local $/; $g = <G>; close G; $g =~ s/\s+\z//; }
s/(public\s+function\s+handle\s*\([^)]*\)[^{]*\{)/$1$g/
' "$REMOTE_PATH"
rm -f "$GUARD"

if ! grep -q "MAINTENANCE-LOCK" "$REMOTE_PATH" || ! php -l "$REMOTE_PATH" >/dev/null 2>&1; then
  echo "❌ Patch gagal / syntax error, dikembalikan ke backup."
  cp "$BACKUP_PATH" "$REMOTE_PATH"
  exit 1
fi

chmod 644 "$REMOTE_PATH"

echo "✅ Proteksi aktif:"
echo "👑 ID 1 bisa maintenance"
echo "🚫 Selain itu tidak bisa"
echo "📂 File: $REMOTE_PATH"
echo "🗂️ Backup: $BACKUP_PATH"
