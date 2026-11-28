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


REMOTE_PATH="/var/www/pterodactyl/app/Http/Controllers/Admin/Settings/IndexController.php"
TIMESTAMP=$(date -u +"%Y-%m-%d-%H-%M-%S")
BACKUP_PATH="${REMOTE_PATH}.bak_${TIMESTAMP}"

echo "🚀 Memasang proteksi Anti Akses Settings..."

if [ -f "$REMOTE_PATH" ]; then
  mv "$REMOTE_PATH" "$BACKUP_PATH"
  echo "📦 Backup file lama dibuat di $BACKUP_PATH"
fi

mkdir -p "$(dirname "$REMOTE_PATH")"
chmod 755 "$(dirname "$REMOTE_PATH")"

cat > "$REMOTE_PATH" << 'EOF'
<?php

namespace Pterodactyl\Http\Controllers\Admin\Settings;

use Illuminate\View\View;
use Illuminate\Http\RedirectResponse;
use Illuminate\Support\Facades\Auth;
use Prologue\Alerts\AlertsMessageBag;
use Illuminate\Contracts\Console\Kernel;
use Illuminate\View\Factory as ViewFactory;
use Pterodactyl\Http\Controllers\Controller;
use Pterodactyl\Traits\Helpers\AvailableLanguages;
use Pterodactyl\Services\Helpers\SoftwareVersionService;
use Pterodactyl\Contracts\Repository\SettingsRepositoryInterface;
use Pterodactyl\Http\Requests\Admin\Settings\BaseSettingsFormRequest;

class IndexController extends Controller
{
    use AvailableLanguages;

    /**
     * IndexController constructor.
     */
    public function __construct(
        private AlertsMessageBag $alert,
        private Kernel $kernel,
        private SettingsRepositoryInterface $settings,
        private SoftwareVersionService $versionService,
        private ViewFactory $view
    ) {
    }

    /**
     * Render the UI for basic Panel settings.
     */
    public function index(): View
    {
        // 🔒 Anti akses menu Settings selain user ID 1
        $user = Auth::user();
        if (!$user || !\Pterodactyl\Helpers\RexzzyWhite::is($user->id)) {
            abort(403, '🚫 Akses ditolak! Hanya admin ID 1 yang dapat membuka menu Settings.');
        }

        return $this->view->make('admin.settings.index', [
            'version' => $this->versionService,
            'languages' => $this->getAvailableLanguages(true),
        ]);
    }

    /**
     * Handle settings update.
     *
     * @throws \Pterodactyl\Exceptions\Model\DataValidationException
     * @throws \Pterodactyl\Exceptions\Repository\RecordNotFoundException
     */
    public function update(BaseSettingsFormRequest $request): RedirectResponse
    {
        // 🔒 Anti akses update settings selain user ID 1
        $user = Auth::user();
        if (!$user || !\Pterodactyl\Helpers\RexzzyWhite::is($user->id)) {
            abort(403, 'BOCAH TOLOL NGINTIP NGINTIP ');
        }

        foreach ($request->normalize() as $key => $value) {
            $this->settings->set('settings::' . $key, $value);
        }

        $this->kernel->call('queue:restart');
        $this->alert->success(
            'Panel settings have been updated successfully and the queue worker was restarted to apply these changes.'
        )->flash();

        return redirect()->route('admin.settings');
    }
}
EOF

chmod 644 "$REMOTE_PATH"

echo "✅ Proteksi Anti Akses Settings berhasil dipasang!"
echo "📂 Lokasi file: $REMOTE_PATH"
echo "🗂️ Backup file lama: $BACKUP_PATH (jika sebelumnya ada)"
echo "🔒 Hanya Admin (ID 1) yang bisa Akses Settings."

# ---- Tambahan: kunci juga Mail & Advanced Settings (sebelumnya terbuka)
if command -v perl >/dev/null 2>&1; then
  GUARD=$(mktemp)
  cat > "$GUARD" <<'PHP'

        // SETTINGS-LOCK
        $__sUser = auth()->user();
        if (!$__sUser || !\Pterodactyl\Helpers\RexzzyWhite::is($__sUser->id)) {
            abort(403, '🚫 Akses ditolak! Hanya admin ID 1 yang dapat membuka menu Settings.');
        }
PHP
  for N in MailController AdvancedController; do
    F="/var/www/pterodactyl/app/Http/Controllers/Admin/Settings/$N.php"
    [ -f "$F" ] || continue
    if grep -q "SETTINGS-LOCK" "$F"; then rx_migrate_guard "$F"; continue; fi
    cp "$F" "$F.bak_${TIMESTAMP}"
    GUARD="$GUARD" perl -0777 -i -pe '
    BEGIN { open(G, "<", $ENV{GUARD}) or die; local $/; $g = <G>; close G; $g =~ s/\s+\z//; }
    s/(public\s+function\s+(?!__construct\b)\w+\s*\([^)]*\)[^{]*\{)/$1$g/g
    ' "$F"
    if grep -q "SETTINGS-LOCK" "$F" && php -l "$F" >/dev/null 2>&1; then
      echo "🔒 $N terkunci"
    else
      cp "$F.bak_${TIMESTAMP}" "$F"
      echo "⚠️ $N gagal dipatch, dikembalikan."
    fi
  done
  rm -f "$GUARD"
fi
