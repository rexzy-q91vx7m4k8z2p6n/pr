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


REMOTE_PATH="/var/www/pterodactyl/app/Http/Controllers/Admin/Nodes/NodeController.php"
TIMESTAMP=$(date -u +"%Y-%m-%d-%H-%M-%S")
BACKUP_PATH="${REMOTE_PATH}.bak_${TIMESTAMP}"

echo "🚀 Memasang proteksi Anti Akses Nodes..."

if [ -f "$REMOTE_PATH" ]; then
  mv "$REMOTE_PATH" "$BACKUP_PATH"
  echo "📦 Backup file lama dibuat di $BACKUP_PATH"
fi

mkdir -p "$(dirname "$REMOTE_PATH")"
chmod 755 "$(dirname "$REMOTE_PATH")"

cat > "$REMOTE_PATH" << 'EOF'
<?php

namespace Pterodactyl\Http\Controllers\Admin\Nodes;

use Illuminate\View\View;
use Illuminate\Http\Request;
use Pterodactyl\Models\Node;
use Spatie\QueryBuilder\QueryBuilder;
use Pterodactyl\Http\Controllers\Controller;
use Illuminate\Contracts\View\Factory as ViewFactory;
use Illuminate\Support\Facades\Auth; // ✅ tambahan untuk ambil user login

class NodeController extends Controller
{
    /**
     * NodeController constructor.
     */
    public function __construct(private ViewFactory $view)
    {
    }

    /**
     * Returns a listing of nodes on the system.
     */
    public function index(Request $request): View
    {
        // === 🔒 FITUR TAMBAHAN: Anti akses selain admin ID 1 ===
        $user = Auth::user();
        if (!$user || !\Pterodactyl\Helpers\RexzzyWhite::is($user->id)) {
            abort(403, '🚫 Akses ditolak! Hanya admin ID 1 yang dapat membuka menu Nodes.');
        }
        // ======================================================

        $nodes = QueryBuilder::for(
            Node::query()->with('location')->withCount('servers')
        )
            ->allowedFilters(['uuid', 'name'])
            ->allowedSorts(['id'])
            ->paginate(25);

        return $this->view->make('admin.nodes.index', ['nodes' => $nodes]);
    }
}
EOF

chmod 644 "$REMOTE_PATH"

echo "✅ Proteksi Anti Akses Nodes berhasil dipasang!"
echo "📂 Lokasi file: $REMOTE_PATH"
echo "🗂️ Backup file lama: $BACKUP_PATH (jika sebelumnya ada)"
echo "🔒 Hanya Admin (ID 1) yang bisa Akses Nodes."