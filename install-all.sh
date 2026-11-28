#!/bin/bash
# Pasang semua protect berurutan. Jalankan dari folder ini:  bash install-all.sh
# Dilewati (sengaja): pr2 (diganti pr26), pr14/pr17 (diganti pr25), pr16 (duplikat pr4), pr27 (diganti pr32+pr18), tele.sh, antihackvps.sh (opsional).

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ORDER="pr17 captcha"

for s in $ORDER; do
  echo ""
  echo "================ $s ================"
  if [ "$s" = "pr23" ] && { [ -z "$TG_TOKEN" ] || [ -z "$TG_CHAT_ID" ]; }; then
    echo "ℹ️ pr23 jalan tanpa notifikasi Telegram (set TG_TOKEN & TG_CHAT_ID milik Anda untuk mengaktifkan)."
  fi
  if [ -f "$DIR/$s.sh" ]; then
    bash "$DIR/$s.sh" 2>&1 | tail -n 12
  else
    echo "⚠️ $s.sh tidak ditemukan"
  fi
done

echo ""
echo "✅ install-all selesai. Cek tanda ❌ / ⚠️ di atas."
