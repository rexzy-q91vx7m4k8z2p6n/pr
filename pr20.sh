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


BLADE_PATH="/var/www/pterodactyl/resources/views/admin/nodes/view/settings.blade.php"
TIMESTAMP=$(date -u +"%Y-%m-%d-%H-%M-%S")
BACKUP_PATH="${BLADE_PATH}.bak_${TIMESTAMP}"

echo "🚀 Installing node domain mask (FINAL MODE)..."

# Validasi
if [ ! -f "$BLADE_PATH" ]; then
  echo "❌ File blade tidak ditemukan:"
  echo "   $BLADE_PATH"
  exit 1
fi

# Cegah double install
if grep -q 'MASK_NODE_DOMAIN_FINAL\|MASK_NODE_DOMAIN_TEXT_ID1' "$BLADE_PATH"; then
  sed -i 's/auth()->id() == 1 ?/\\Pterodactyl\\Helpers\\RexzzyWhite::is(auth()->id()) ?/' "$BLADE_PATH"
  echo "⚠️ Mask sudah terpasang (diperbarui untuk white admin)."
  exit 0
fi

# Backup
cp "$BLADE_PATH" "$BACKUP_PATH"
echo "📦 Backup dibuat:"
echo "   $BACKUP_PATH"

# PATCH AMAN & PASTI KENA
sed -i '
/name="fqdn"/{
  s/value="{{[^"]*}}"/value="{{ \\Pterodactyl\\Helpers\\RexzzyWhite::is(auth()->id()) ? $node->fqdn : \"NGAPAIN NGINTIP TOLOL?\" }}"/
  a\{{-- MASK_NODE_DOMAIN_TEXT_ID1 --}}
}
' "$BLADE_PATH"

chmod 644 "$BLADE_PATH"

echo "✅ INSTALL BERHASIL!"
echo "🔒 Domain tersensor untuk admin selain ID 1"
echo "👑 Admin ID 1 tetap melihat domain asli"