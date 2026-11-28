#!/bin/bash
# install-all.sh (versi GitHub, dipanggil bot Telegram /installprotectall)
# Mengunduh & menjalankan 32 protect dari:
#   https://raw.githubusercontent.com/rexzy-q91vx7m4k8z2p6n/pr/main/<file>
# Daftar: antihackvps, pr1-pr34 (tanpa pr13, pr14, pr22, pr32), tele  = 32 script.
# Tambahan: captcha.sh hanya diunduh (tidak dipasang), diaktifkan lewat tombol CAPTCHA pr17.
# Penanda progres untuk bot:  "⬇️  Download: x" , "✅ Sukses: x" , "❌ Gagal ...: x"
#
# Opsional: SKIP="pr5 tele" bash install-all.sh | TG_TOKEN=... TG_CHAT_ID=... (notifikasi pr23)

BASE_URL="https://raw.githubusercontent.com/rexzy-q91vx7m4k8z2p6n/pr/main"
SKIP="${SKIP:-pr13 pr14 pr22 pr32}"

# pr25 -> pr17 (layout pr17 terakhir), pr27 -> pr18, pr2 -> pr26, pr16 -> pr4 (versi baru terakhir)
ORDER="antihackvps pr1 pr2 pr26 pr3 pr16 pr4 pr5 pr6 pr7 pr8 pr9 pr10 pr11 pr12 pr13 pr14 pr25 pr17 pr15 pr27 pr18 pr19 pr20 pr21 pr22 pr23 pr24 pr28 pr29 pr30 pr31 pr33 pr34 pr32 tele"

if [ "$EUID" -ne 0 ]; then
  echo "❌ Gagal: harus dijalankan sebagai root"
  exit 1
fi
command -v curl >/dev/null 2>&1 || { echo "❌ Gagal: curl belum terpasang"; exit 1; }

WORK="$(mktemp -d /tmp/rx-protect.XXXXXX)"
trap 'rm -rf "$WORK"' EXIT

# hitung total
TOTAL=0
for s in $ORDER; do
  case " $SKIP " in *" $s "*) continue ;; esac
  TOTAL=$((TOTAL+1))
done
echo "📦 Total script: $TOTAL"

# captcha.sh: hanya DIUNDUH (tidak dijalankan / tidak dipasang, tidak dihitung sebagai step).
# Disimpan di /usr/local/share/rexzzy-guard/captcha.sh dan juga di folder kerja (untuk pr17),
# lalu dipasang/dilepas lewat tombol CAPTCHA di /admin/anti-ddos (pr17).
CAP_DIR="/usr/local/share/rexzzy-guard"
CAP_CODE="$(curl -s -o "$WORK/captcha.sh" -w '%{http_code}' --retry 3 --retry-delay 2 --connect-timeout 15 --max-time 60 "$BASE_URL/captcha.sh")"
if [ "$CAP_CODE" = "200" ] && [ -s "$WORK/captcha.sh" ] && head -c 2 "$WORK/captcha.sh" | grep -q '^#!' && bash -n "$WORK/captcha.sh" 2>/dev/null; then
  mkdir -p "$CAP_DIR" && chown root:root "$CAP_DIR" && chmod 755 "$CAP_DIR"
  install -m 755 -o root -g root "$WORK/captcha.sh" "$CAP_DIR/captcha.sh"
  echo "📥 captcha.sh diunduh ke $CAP_DIR (belum dipasang, aktifkan lewat tombol CAPTCHA di panel)"
else
  rm -f "$WORK/captcha.sh"
  echo "ℹ️ captcha.sh tidak bisa diunduh / tidak valid (HTTP $CAP_CODE), tombol CAPTCHA pr17 belum bisa dipakai"
fi

N=0
for s in $ORDER; do
  case " $SKIP " in *" $s "*) continue ;; esac
  N=$((N+1))
  F="$s.sh"

  echo ""
  echo "⬇️  Download: $F  [$N/$TOTAL]"

  CODE="$(curl -s -o "$WORK/$F" -w '%{http_code}' --retry 3 --retry-delay 2 --connect-timeout 15 --max-time 120 "$BASE_URL/$F")"
  if [ "$CODE" = "404" ]; then
    echo "❌ File tidak ditemukan di repo: $F"
    continue
  elif [ "$CODE" != "200" ]; then
    echo "❌ Gagal download: $F"
    continue
  elif [ ! -s "$WORK/$F" ]; then
    echo "❌ File kosong: $F"
    continue
  fi

  echo "⚙️  Install: $F"
  ( cd "$WORK" && bash "$WORK/$F" ) > "$WORK/$s.log" 2>&1 < /dev/null
  RC=$?

  if [ $RC -eq 0 ] && ! grep -q "❌" "$WORK/$s.log"; then
    echo "✅ Sukses: $F"
  else
    echo "❌ Gagal install: $F"
    # tampilkan baris error terakhir (❌ diganti agar tidak terhitung ganda oleh bot)
    grep -E "❌|ERROR|GAGAL|Error" "$WORK/$s.log" | tail -n 2 | sed 's/❌/✖/g; s/^/   ↳ /'
  fi
done

echo ""
echo "🏁 Selesai: $TOTAL script diproses"
exit 0
