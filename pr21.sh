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


FILE="/var/www/pterodactyl/resources/views/admin/nodes/view/configuration.blade.php"
TIMESTAMP=$(date -u +"%Y-%m-%d-%H-%M-%S")
BACKUP="${FILE}.bak_${TIMESTAMP}"

echo "🚀 Installing admin ID 1 only Configuration File & Auto-Deploy..."

# Validasi
[ ! -f "$FILE" ] && echo "❌ File tidak ditemukan" && exit 1

# Backup
cp "$FILE" "$BACKUP"
echo "📦 Backup dibuat:"
echo "   $BACKUP"

# Cegah double install
if head -n1 "$FILE" | grep -q 'RexzzyWhite'; then
  echo "⚠️ Sudah terpasang."
  exit 0
fi
if head -n1 "$FILE" | grep -q '@if(auth()->id() == 1)'; then
  sed -i '1s/@if(auth()->id() == 1)/@if(\\Pterodactyl\\Helpers\\RexzzyWhite::is(auth()->id()))/' "$FILE"
  echo "⚠️ Sudah terpasang (diperbarui untuk white admin)."
  exit 0
fi

# Bungkus seluruh konten dengan auth()->id() == 1
sed -i '
1s/^/@if(\\Pterodactyl\\Helpers\\RexzzyWhite::is(auth()->id()))\n/
$s/$/\n@endif/
' "$FILE"

echo "✅ PATCH BERHASIL"
echo "🔒 Configuration File & Auto-Deploy hanya muncul untuk Admin ID 1"

if [ -f /var/www/pterodactyl/artisan ]; then
  cd /var/www/pterodactyl || exit 1
  php artisan view:clear
  php artisan cache:clear
fi