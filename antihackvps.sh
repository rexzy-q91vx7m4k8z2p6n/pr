#!/bin/bash
# Versi aman: blackhole route metadata (persisten via systemd, bukan rc.local) tanpa mematikan cloud-init.
# Tanpa exit (aman dijalankan lewat paste/source).

echo "🛡️ Memblokir akses metadata cloud (169.254.169.254)..."

ip route add blackhole 169.254.169.254 2>/dev/null || echo "ℹ️ route sudah ada / tidak bisa ditambah"

if command -v systemctl >/dev/null 2>&1 && [ -d /etc/systemd/system ]; then
  IPBIN=$(command -v ip)
  cat > /etc/systemd/system/protect-blackhole.service <<EOF
[Unit]
Description=Blackhole cloud metadata route
After=network.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/sh -c '$IPBIN route add blackhole 169.254.169.254 2>/dev/null || true'

[Install]
WantedBy=multi-user.target
EOF
  systemctl daemon-reload >/dev/null 2>&1
  systemctl enable protect-blackhole.service >/dev/null 2>&1 && echo "✅ Persisten setelah reboot (systemd)"
else
  echo "⚠️ systemd tidak ada: tambahkan manual 'ip route add blackhole 169.254.169.254' saat boot"
fi

# Bersihkan jejak password di log cloud-init (opsional, aman)
sed -i '/[Pp]assword/d' /var/log/cloud-init.log /var/log/cloud-init-output.log 2>/dev/null

echo "ℹ️ datasource_list cloud-init TIDAK diubah (mengubahnya bisa merusak jaringan/SSH key setelah reboot)."
echo "✅ Selesai"
