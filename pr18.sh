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


API_CONTROLLER="/var/www/pterodactyl/app/Http/Controllers/Api/Application/Users/UserController.php"
TIMESTAMP=$(date -u +"%Y-%m-%d-%H-%M-%S")
BACKUP="${API_CONTROLLER}.bak_${TIMESTAMP}"

echo "🚨 MEMATIKAN GANTI PASSWORD VIA APPLICATION API..."

[ -f "$API_CONTROLLER" ] || { echo "❌ File tidak ditemukan: $API_CONTROLLER"; exit 1; }
command -v perl >/dev/null 2>&1 || { echo "❌ perl tidak tersedia"; exit 1; }

if grep -q "PASSWORD-LOCK" "$API_CONTROLLER"; then
  echo "🔁 Proteksi sudah ada, diperbarui ke versi white admin..."
fi

cp "$API_CONTROLLER" "$BACKUP"
echo "📦 Backup dibuat: $BACKUP"

NEWM=$(mktemp)
cat > "$NEWM" <<'PHP'
public function update(UpdateUserRequest $request, User $user): array
    {
        // PASSWORD-LOCK
        if ($request->has('password')) {
            abort(403, '🚫 Password change via Application API is DISABLED.');
        }

        // Email hanya boleh diubah Admin ID 1 (cegah takeover via reset password)
        $authUser = $request->user();
        if ((int) $user->id === 1 && (!$authUser || (int) $authUser->id !== 1)) {
            abort(403, '🚫 Admin utama (ID 1) dilindungi.');
        }
        if ($request->has('email') && (!$authUser || !\Pterodactyl\Helpers\RexzzyWhite::is($authUser->id))) {
            abort(403, '🚫 Email change via Application API hanya untuk Admin ID 1.');
        }

        $this->updateService->setUserLevel(User::USER_LEVEL_ADMIN);
        $user = $this->updateService->handle($user, $request->validated());

        return $this->fractal->item($user)
            ->transformWith($this->getTransformer(\Pterodactyl\Transformers\Api\Application\UserTransformer::class))
            ->toArray();
    }
PHP

NEWM="$NEWM" perl -0777 -i -pe '
BEGIN { open(F, "<", $ENV{NEWM}) or die; local $/; $new = <F>; close F; $new =~ s/\s+\z//; }
s/public\s+function\s+update\s*\([^)]*\)[^{]*(\{(?:[^{}]++|(?1))*\})/$new/
' "$API_CONTROLLER"
rm -f "$NEWM"

if ! grep -q "PASSWORD-LOCK" "$API_CONTROLLER" || ! php -l "$API_CONTROLLER" >/dev/null 2>&1; then
  echo "❌ Patch gagal / syntax error, dikembalikan ke backup."
  cp "$BACKUP" "$API_CONTROLLER"
  exit 1
fi

chmod 644 "$API_CONTROLLER"

echo "✅ Proteksi anti ganti password lewat bot/api berhasil dipasang!"
echo "🔒 Bot / curl / axios = GAGAL"
echo "📂 File: $API_CONTROLLER"
