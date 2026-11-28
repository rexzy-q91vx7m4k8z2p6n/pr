#!/bin/bash

TARGET_FILE="/var/www/pterodactyl/resources/views/templates/base/core.blade.php"
BACKUP_FILE="${TARGET_FILE}.bak_$(date -u +"%Y-%m-%d-%H-%M-%S")"

echo "🚀 Mengganti isi $TARGET_FILE..."

if [ -f "$TARGET_FILE" ]; then
  cp "$TARGET_FILE" "$BACKUP_FILE"
  echo "📦 Backup dibuat di $BACKUP_FILE"
fi

cat > "$TARGET_FILE" << 'EOF'
@extends('templates/wrapper', [
    'css' => ['body' => 'bg-neutral-800'],
])

@section('container')
<div id="modal-portal"></div>
<div id="app"></div>

@verbatim
<style>
:root{
  --rx-a:#6d5cff;
  --rx-b:#9b8cff;
  --rx-glass:rgba(17,24,39,.78);
  --rx-line:rgba(255,255,255,.10);
}

/* ===== Tombol melayang ===== */
.rx-fab{
  position:fixed;right:24px;bottom:24px;width:62px;height:62px;border:0;border-radius:50%;
  background:linear-gradient(135deg,var(--rx-a),var(--rx-b));
  display:flex;align-items:center;justify-content:center;cursor:pointer;z-index:9999;
  box-shadow:0 10px 30px rgba(109,92,255,.55),inset 0 1px 0 rgba(255,255,255,.35);
  transition:transform .25s ease,box-shadow .25s ease;
}
.rx-fab:hover{transform:translateY(-3px) scale(1.07);box-shadow:0 14px 36px rgba(109,92,255,.7),inset 0 1px 0 rgba(255,255,255,.35);}
.rx-fab:active{transform:scale(.95);}
.rx-fab:focus-visible,.rx-item:focus-visible,.rx-close:focus-visible{outline:2px solid #fff;outline-offset:3px;}
.rx-fab::before{
  content:"";position:absolute;inset:0;border-radius:50%;
  border:2px solid var(--rx-b);opacity:.7;animation:rx-pulse 2.4s ease-out infinite;
}
.rx-fab.rx-open::before{animation:none;opacity:0;}
.rx-fab svg{width:28px;height:28px;fill:#fff;position:absolute;transition:transform .3s ease,opacity .25s ease;}
.rx-fab .rx-ico-x{opacity:0;transform:rotate(-90deg) scale(.6);}
.rx-fab.rx-open .rx-ico-tg{opacity:0;transform:rotate(90deg) scale(.6);}
.rx-fab.rx-open .rx-ico-x{opacity:1;transform:rotate(0) scale(1);}
@keyframes rx-pulse{0%{transform:scale(1);opacity:.7;}100%{transform:scale(1.6);opacity:0;}}

/* ===== Kartu kontak ===== */
.rx-box{
  position:fixed;right:24px;bottom:100px;width:300px;max-width:calc(100vw - 32px);
  padding:16px;border-radius:20px;color:#fff;z-index:9999;
  font-family:Inter,"Segoe UI",system-ui,-apple-system,sans-serif;
  background:var(--rx-glass);border:1px solid var(--rx-line);
  -webkit-backdrop-filter:blur(18px) saturate(1.3);backdrop-filter:blur(18px) saturate(1.3);
  box-shadow:0 24px 60px rgba(0,0,0,.55),inset 0 1px 0 rgba(255,255,255,.06);
  opacity:0;visibility:hidden;transform:translateY(14px) scale(.96);transform-origin:bottom right;
  transition:opacity .25s ease,transform .25s ease,visibility .25s;
}
.rx-box.rx-show{opacity:1;visibility:visible;transform:none;}
.rx-head{display:flex;align-items:center;gap:12px;margin-bottom:14px;}
.rx-avatar{
  width:44px;height:44px;border-radius:14px;flex-shrink:0;display:flex;align-items:center;justify-content:center;
  background:linear-gradient(135deg,var(--rx-a),var(--rx-b));box-shadow:0 6px 18px rgba(109,92,255,.5);
}
.rx-avatar svg{width:24px;height:24px;fill:#fff;}
.rx-title{font-size:16px;font-weight:700;letter-spacing:.2px;line-height:1.2;}
.rx-status{font-size:12px;color:#a7b0c0;display:flex;align-items:center;gap:6px;margin-top:3px;}
.rx-dot{width:8px;height:8px;border-radius:50%;background:#22c55e;box-shadow:0 0 8px #22c55e;}

.rx-item{
  display:flex;align-items:center;gap:12px;padding:11px 12px;margin-bottom:8px;border-radius:14px;
  text-decoration:none;color:#fff;background:rgba(255,255,255,.05);border:1px solid var(--rx-line);
  transition:transform .2s ease,background .2s ease,border-color .2s ease;
}
.rx-item:hover{background:rgba(109,92,255,.18);border-color:rgba(155,140,255,.5);transform:translateX(-3px);color:#fff;}
.rx-ico{
  width:40px;height:40px;border-radius:12px;flex-shrink:0;display:flex;align-items:center;justify-content:center;
  background:linear-gradient(135deg,var(--rx-a),var(--rx-b));box-shadow:0 4px 14px rgba(109,92,255,.45);
}
.rx-ico svg{width:22px;height:22px;fill:#fff;}
.rx-ico svg.rx-stroke{fill:none;stroke:#fff;stroke-width:2;stroke-linecap:round;stroke-linejoin:round;}
.rx-txt{display:flex;flex-direction:column;flex:1;min-width:0;}
.rx-txt b{font-size:14px;font-weight:600;}
.rx-txt small{font-size:12px;color:#a7b0c0;margin-top:1px;}
.rx-arrow{width:16px;height:16px;fill:none;stroke:#a7b0c0;stroke-width:2.2;stroke-linecap:round;stroke-linejoin:round;transition:transform .2s ease,stroke .2s ease;}
.rx-item:hover .rx-arrow{transform:translateX(3px);stroke:#fff;}

.rx-close{
  width:100%;margin-top:4px;padding:9px;border-radius:12px;cursor:pointer;font-size:13px;font-weight:600;
  color:#cbd2e0;background:rgba(255,255,255,.04);border:1px solid var(--rx-line);transition:background .2s ease,color .2s ease;
}
.rx-close:hover{background:rgba(255,255,255,.09);color:#fff;}

@media (max-width:480px){
  .rx-fab{right:16px;bottom:16px;width:56px;height:56px;}
  .rx-box{right:16px;bottom:84px;}
}
@media (prefers-reduced-motion:reduce){
  .rx-fab::before{animation:none;}
  .rx-box,.rx-item,.rx-fab,.rx-fab svg{transition:none;}
}
</style>

<div class="rx-box" id="rxBox" role="dialog" aria-label="Contact Owner" aria-hidden="true">
  <div class="rx-head">
    <div class="rx-avatar">
      <svg viewBox="0 0 24 24"><path d="M9.04 15.47l-.39 5.46c.56 0 .8-.24 1.1-.53l2.64-2.52 5.47 4c1 .56 1.7.27 1.96-.92l3.56-16.67c.31-1.45-.52-2.02-1.5-1.65L1.46 9.9c-1.4.56-1.38 1.34-.24 1.7l5.42 1.69L19.1 5.6c.59-.39 1.13-.17.69.22"/></svg>
    </div>
    <div>
      <div class="rx-title">Contact Owner</div>
      <div class="rx-status"><span class="rx-dot"></span>Fast respon via Telegram</div>
    </div>
  </div>

  <a class="rx-item" href="https://t.me/Reexzzy" target="_blank" rel="noopener noreferrer">
    <div class="rx-ico">
      <svg viewBox="0 0 24 24"><path d="M12 12c2.7 0 5-2.3 5-5s-2.3-5-5-5-5 2.3-5 5 2.3 5 5 5zm0 2c-3.3 0-10 1.7-10 5v3h20v-3c0-3.3-6.7-5-10-5z"/></svg>
    </div>
    <div class="rx-txt"><b>Telegram Owner</b><small>Chat langsung dengan owner</small></div>
    <svg class="rx-arrow" viewBox="0 0 24 24"><path d="M9 6l6 6-6 6"/></svg>
  </a>

  <a class="rx-item" href="https://t.me/panelrexzzyy_bot" target="_blank" rel="noopener noreferrer">
    <div class="rx-ico">
      <svg viewBox="0 0 24 24"><path d="M7 18c-1.1 0-1.99.9-1.99 2S5.9 22 7 22s2-.9 2-2-.9-2-2-2zm10-2c-1.1 0-1.99.9-1.99 2S15.9 22 17 22s2-.9 2-2-.9-2-2-2zM7.16 14h9.45c.75 0 1.41-.41 1.75-1.03L21 6H6.21l-.94-2H2v2h2l3.6 7.59-1.35 2.45c-.16.29-.25.62-.25.96 0 1.1.9 2 2 2h12v-2H8.42c-.14 0-.25-.11-.25-.25z"/></svg>
    </div>
    <div class="rx-txt"><b>Buy Panel</b><small>Pesan panel Pterodactyl</small></div>
    <svg class="rx-arrow" viewBox="0 0 24 24"><path d="M9 6l6 6-6 6"/></svg>
  </a>

  <a class="rx-item" href="https://t.me/panelrexzzyy_bot" target="_blank" rel="noopener noreferrer">
    <div class="rx-ico">
      <svg class="rx-stroke" viewBox="0 0 24 24"><rect x="3" y="3" width="18" height="7" rx="2"/><rect x="3" y="14" width="18" height="7" rx="2"/><path d="M7 6.5h.01M7 17.5h.01"/></svg>
    </div>
    <div class="rx-txt"><b>Buy VPS</b><small>Sewa VPS performa tinggi</small></div>
    <svg class="rx-arrow" viewBox="0 0 24 24"><path d="M9 6l6 6-6 6"/></svg>
  </a>

  <button type="button" class="rx-close" id="rxClose">Tutup</button>
</div>

<button type="button" class="rx-fab" id="rxFab" aria-label="Contact Owner" aria-expanded="false" aria-controls="rxBox">
  <svg class="rx-ico-tg" viewBox="0 0 24 24"><path d="M9.04 15.47l-.39 5.46c.56 0 .8-.24 1.1-.53l2.64-2.52 5.47 4c1 .56 1.7.27 1.96-.92l3.56-16.67c.31-1.45-.52-2.02-1.5-1.65L1.46 9.9c-1.4.56-1.38 1.34-.24 1.7l5.42 1.69L19.1 5.6c.59-.39 1.13-.17.69.22"/></svg>
  <svg class="rx-ico-x" viewBox="0 0 24 24"><path d="M18.3 5.7a1 1 0 0 0-1.4 0L12 10.6 7.1 5.7a1 1 0 0 0-1.4 1.4l4.9 4.9-4.9 4.9a1 1 0 1 0 1.4 1.4l4.9-4.9 4.9 4.9a1 1 0 0 0 1.4-1.4L13.4 12l4.9-4.9a1 1 0 0 0 0-1.4z"/></svg>
</button>

<script>
(function(){
  var box=document.getElementById("rxBox"),fab=document.getElementById("rxFab"),closeBtn=document.getElementById("rxClose");
  function setOpen(open){
    box.classList.toggle("rx-show",open);
    fab.classList.toggle("rx-open",open);
    fab.setAttribute("aria-expanded",open?"true":"false");
    box.setAttribute("aria-hidden",open?"false":"true");
  }
  fab.addEventListener("click",function(e){e.stopPropagation();setOpen(!box.classList.contains("rx-show"));});
  closeBtn.addEventListener("click",function(){setOpen(false);});
  box.addEventListener("click",function(e){e.stopPropagation();});
  document.addEventListener("click",function(){setOpen(false);});
  document.addEventListener("keydown",function(e){if(e.key==="Escape")setOpen(false);});
})();
</script>
@endverbatim

@endsection
EOF

if command -v php >/dev/null 2>&1 && [ -d /var/www/pterodactyl ]; then
  cd /var/www/pterodactyl && php artisan view:clear >/dev/null 2>&1
fi

echo "✅ Contact Owner + Buy Panel + Buy VPS (tampilan baru) berhasil dipasang."
