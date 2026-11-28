PROTECT PANEL - protect.zip
Pasang semua : bash install-all.sh        (di VPS panel, sebagai root)
Pasang satu  : bash prXX.sh
Panel lain   : PANEL_DIR=/path/panel bash prXX.sh   (untuk pr28-pr34)

SCRIPT BARU
pr28 sembunyikan server orang lain (toggle "Showing others' servers") - selain ID 1 kosong
pr29 Client API (console/backup/file/upload/dll) + SFTP: admin non-ID 1 tidak bisa akses server orang lain (owner & subuser tetap bisa)
pr30 NodeViewController + deploy token node: hanya ID 1
pr31 panel admin: kelola/lihat server hanya milik sendiri (ID 1 semua); buat server hanya untuk diri sendiri
pr32 seluruh Application API hanya ID 1
pr33 admin non-ID 1 tidak bisa ganti email/password
pr34 ID 1: allowlist IP opsional (storage/protect-admin-ips.txt) + log IP baru (storage/logs/protect-id1-ips.log)
pr35 cron 10 menit: pasang ulang protect berbasis patch setelah update panel
Semua guard yang menolak akses menulis log "PROTECT blocked" di storage/logs/laravel-*.log

DIPERBAIKI: pr6 pr14 pr17 pr18 pr19 pr21 pr22 pr23 pr24 pr26 antihackvps
pr23: token Telegram milik penulis DIHAPUS. Isi TG_TOKEN & TG_CHAT_ID milik Anda atau biarkan kosong.
antihackvps: tidak lagi mematikan cloud-init; persisten via systemd.
Tidak dipasang install-all: pr2 (pakai pr26), pr14/pr17 (pakai pr25), pr16 (duplikat pr4), pr27 (diganti pr32+pr18), tele.sh, antihackvps.sh.

CATATAN
- Semua script cek syntax PHP, backup otomatis (*.bak_*), rollback bila gagal, dan aman dijalankan ulang.
- Diuji pada panel tiruan (Pterodactyl 1.x). Pola yang tidak cocok dengan versi Anda akan ditampilkan sebagai ❌ tanpa mengubah file.
- Setelah pasang, tes: login sebagai admin non-ID 1 dan ID 1.

WHITE ADMIN (pr17 Protect Setting)
- Kelola di menu "Protect Setting" (/admin/theme, khusus ID 1): isi ID (contoh 1 atau 1,2,8) lalu klik Tambahkan.
- Daftar tersimpan di storage/app/rexzzy-whiteadmin.txt. ID 1 selalu termasuk.
- pr1 sampai pr33 (juga pr2, pr14, pr25, pr26, pr27) kini mengikuti daftar itu: ID white admin tidak terkena protect, sama seperti ID 1.
- Tiap script memasang app/Helpers/RexzzyWhite.php sendiri. Script yang sudah terpasang dulu akan diperbarui otomatis saat dijalankan ulang.
- Pengecualian: akun ID 1 tetap dilindungi (tidak bisa diubah/dihapus oleh white admin lain). pr34 (allowlist IP ID 1) tidak diubah.
- Setelah mengganti script: jalankan ulang script terkait, lalu "bash pr35.sh" agar salinan cron di /opt/protect ikut diperbarui.

PROTECT SETTING & TOOLS (pr17)
- Tema: BLUE, DARK, NOOBE (dark glass ungu), NORMAL.
- Menu Tools (/admin/tools): tampil untuk ID 1 + white admin. Aktif/nonaktif tool dan aksi pemeliharaan hanya admin ID 1.
- Pengaturan tool tersimpan di storage/app/rexzzy-tools.json.
