#!/bin/bash
# Protect: pengamanan akun Admin ID 1 (allowlist IP opsional + log IP baru)
# Aman: tidak memakai exit (tidak bikin SSH logout), ada backup, cek syntax PHP, rollback otomatis, idempoten.
# Jalankan: bash pr34.sh   (panel lain: PANEL_DIR=/path/panel bash pr34.sh)

PANEL="${PANEL_DIR:-/var/www/pterodactyl}"
TS=$(date -u +"%Y-%m-%d-%H-%M-%S")
RC=0

inject() {
  # inject FILE MARKER PERL_REGEX GUARDFILE LABEL
  local F="$1" MARK="$2" RX="$3" G="$4" LABEL="$5" SOFT="$6"
  if [ ! -f "$F" ]; then echo "⏭️  $LABEL: file tidak ada ($F)"; return 0; fi
  if grep -q "$MARK" "$F"; then echo "⚠️  $LABEL: sudah terpasang"; return 0; fi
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
  echo "🚀 Protect: pengamanan akun Admin ID 1 (allowlist IP opsional + log IP baru)"
  G=$(mktemp)

  cat > "$G" <<'PHP'
        // PROTECT-ID1
        $__pu = $request->user();
        if ($__pu && (int) $__pu->id === 1) {
            $__ip = (string) $request->ip();
            $__allow = storage_path('protect-admin-ips.txt');
            if (is_file($__allow)) {
                $__list = array_values(array_filter(array_map('trim', file($__allow))));
                if (count($__list) > 0 && !in_array($__ip, $__list, true)) {
                    \Illuminate\Support\Facades\Log::warning('PROTECT blocked', ['user' => optional(request()->user())->id, 'ip' => request()->ip(), 'url' => request()->fullUrl(), 'rule' => 'PROTECT-ID1']);
                    abort(403, 'IP tidak diizinkan untuk Admin ID 1.');
                }
            }
            $__log = storage_path('logs/protect-id1-ips.log');
            $__old = is_file($__log) ? (string) file_get_contents($__log) : '';
            if (strpos($__old, $__ip . ' ') === false) {
                @file_put_contents($__log, $__ip . ' ' . date('c') . ' ' . substr((string) $request->userAgent(), 0, 120) . PHP_EOL, FILE_APPEND);
            }
        }
PHP
  inject "$PANEL/app/Http/Middleware/AdminAuthenticate.php" "PROTECT-ID1" 'public\s+function\s+handle\s*\([^)]*\)[^{]*\{' "$G" "ID 1: allowlist IP (opsional) + log IP baru"

  echo ""
  echo "ℹ️  Allowlist IP (opsional): isi $PANEL/storage/protect-admin-ips.txt (satu IP per baris)."
  echo "   File tidak ada / kosong = tidak ada pembatasan. Hapus file ini jika terkunci."
  echo "ℹ️  IP baru ID 1 dicatat di $PANEL/storage/logs/protect-id1-ips.log"

  rm -f "$G"
  clear_cache
  echo ""
  if [ "$RC" = "0" ]; then echo "✅ Selesai: Protect: pengamanan akun Admin ID 1 (allowlist IP opsional + log IP baru)"; else echo "⚠️ Selesai dengan peringatan (lihat ❌ di atas)"; fi
  return $RC
}

main "$@"
