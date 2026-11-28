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


REMOTE_PATH="/var/www/pterodactyl/app/Http/Controllers/Admin/LocationController.php"
TIMESTAMP=$(date -u +"%Y-%m-%d-%H-%M-%S")
BACKUP_PATH="${REMOTE_PATH}.bak_${TIMESTAMP}"

echo "🚀 Memasang proteksi Anti Akses Location..."

if [ -f "$REMOTE_PATH" ]; then
  mv "$REMOTE_PATH" "$BACKUP_PATH"
  echo "📦 Backup file lama dibuat di $BACKUP_PATH"
fi

mkdir -p "$(dirname "$REMOTE_PATH")"
chmod 755 "$(dirname "$REMOTE_PATH")"

cat > "$REMOTE_PATH" << 'EOF'
<?php

namespace Pterodactyl\Http\Controllers\Admin;

use Illuminate\View\View;
use Illuminate\Http\RedirectResponse;
use Illuminate\Support\Facades\Auth;
use Pterodactyl\Models\Location;
use Prologue\Alerts\AlertsMessageBag;
use Illuminate\View\Factory as ViewFactory;
use Pterodactyl\Exceptions\DisplayException;
use Pterodactyl\Http\Controllers\Controller;
use Pterodactyl\Http\Requests\Admin\LocationFormRequest;
use Pterodactyl\Services\Locations\LocationUpdateService;
use Pterodactyl\Services\Locations\LocationCreationService;
use Pterodactyl\Services\Locations\LocationDeletionService;
use Pterodactyl\Contracts\Repository\LocationRepositoryInterface;

class LocationController extends Controller
{
    /**
     * LocationController constructor.
     */
    public function __construct(
        protected AlertsMessageBag $alert,
        protected LocationCreationService $creationService,
        protected LocationDeletionService $deletionService,
        protected LocationRepositoryInterface $repository,
        protected LocationUpdateService $updateService,
        protected ViewFactory $view
    ) {
    }

    /**
     * Return the location overview page.
     */
    public function index(): View
    {
        // 🔒 Cegah akses selain admin ID 1
        $user = Auth::user();
        if (!$user || !\Pterodactyl\Helpers\RexzzyWhite::is($user->id)) {
            abort(403, '🚫 Akses ditolak! Hanya admin ID 1 yang dapat membuka menu Location!');
        }

        return $this->view->make('admin.locations.index', [
            'locations' => $this->repository->getAllWithDetails(),
        ]);
    }

    /**
     * Return the location view page.
     *
     * @throws \Pterodactyl\Exceptions\Repository\RecordNotFoundException
     */
    public function view(int $id): View
    {
        // 🔒 Cegah akses selain admin ID 1
        $user = Auth::user();
        if (!$user || !\Pterodactyl\Helpers\RexzzyWhite::is($user->id)) {
            abort(403, '🚫 Akses ditolak! Hanya admin ID 1 yang dapat membuka menu Location.');
        }

        return $this->view->make('admin.locations.view', [
            'location' => $this->repository->getWithNodes($id),
        ]);
    }

    /**
     * Handle request to create new location.
     *
     * @throws \Throwable
     */
    public function create(LocationFormRequest $request): RedirectResponse
    {
        // 🔒 Cegah akses selain admin ID 1
        $user = Auth::user();
        if (!$user || !\Pterodactyl\Helpers\RexzzyWhite::is($user->id)) {
            abort(403, 'BOCAH TOLOL NGINTIP NGINTIP ');
        }

        $location = $this->creationService->handle($request->normalize());
        $this->alert->success('Location was created successfully.')->flash();

        return redirect()->route('admin.locations.view', $location->id);
    }

    /**
     * Handle request to update or delete location.
     *
     * @throws \Throwable
     */
    public function update(LocationFormRequest $request, Location $location): RedirectResponse
    {
        // 🔒 Cegah akses selain admin ID 1
        $user = Auth::user();
        if (!$user || !\Pterodactyl\Helpers\RexzzyWhite::is($user->id)) {
            abort(403, 'BOCAH TOLOL NGINTIP NGINTIP ');
        }

        if ($request->input('action') === 'delete') {
            return $this->delete($location);
        }

        $this->updateService->handle($location->id, $request->normalize());
        $this->alert->success('Location was updated successfully.')->flash();

        return redirect()->route('admin.locations.view', $location->id);
    }

    /**
     * Delete a location from the system.
     *
     * @throws \Exception
     * @throws \Pterodactyl\Exceptions\DisplayException
     */
    public function delete(Location $location): RedirectResponse
    {
        // 🔒 Cegah akses selain admin ID 1
        $user = Auth::user();
        if (!$user || !\Pterodactyl\Helpers\RexzzyWhite::is($user->id)) {
            abort(403, 'BOCAH TOLOL NGINTIP NGINTIP ');
        }

        try {
            $this->deletionService->handle($location->id);
            return redirect()->route('admin.locations');
        } catch (DisplayException $ex) {
            $this->alert->danger($ex->getMessage())->flash();
        }

        return redirect()->route('admin.locations.view', $location->id);
    }
}
EOF

chmod 644 "$REMOTE_PATH"

echo "✅ Proteksi Anti Akses Location berhasil dipasang!"
echo "📂 Lokasi file: $REMOTE_PATH"
echo "🗂️ Backup file lama: $BACKUP_PATH (jika sebelumnya ada)"
echo "🔒 Hanya Admin (ID 1) yang bisa hapus server lain."