#!/bin/bash
# Rexzzy Captcha - verifikasi captcha + anti flood untuk panel Pterodactyl.
# Pemakaian (root):  bash captcha.sh [install|uninstall]     (default: install)
# Dipanggil otomatis oleh Rexzzy Guard (pr17) saat tombol CAPTCHA di menu Anti DDoS diaktifkan / dinonaktifkan.
# Variabel opsional: RX_PUBLIC_DIR=/var/www/pterodactyl/public
ACTION="${1:-install}"
MARK="REXZZY_CAPTCHA_V1"

DIR="${RX_PUBLIC_DIR:-/var/www/pterodactyl/public}"
if [ ! -d "$DIR" ]; then
  DIR=$(find /var/www -type d -name "public" 2>/dev/null | grep "pterodactyl" | head -n 1 || true)
fi

[ -z "${DIR:-}" ] && { echo "❌ Folder public panel tidak ditemukan"; exit 1; }
cd "$DIR" 2>/dev/null || exit 1
OWN="$(stat -c '%U:%G' "$DIR" 2>/dev/null || echo 'www-data:www-data')"

# tulis file secara atomik (tidak mengikuti symlink), cek syntax PHP sebelum dipakai
put() {
  local f="$1" t="$1.rx$$.tmp"
  cat > "$t" || { rm -f "$t"; return 1; }
  if [[ "$f" == *.php ]] && command -v php >/dev/null 2>&1; then
    if ! php -l "$t" >/dev/null 2>&1; then
      echo "❌ Syntax PHP tidak valid: $f (tidak dipasang)"
      rm -f "$t"
      return 1
    fi
  fi
  chmod 644 "$t"
  chown "$OWN" "$t" 2>/dev/null || true
  mv -f "$t" "$f"
}

IS_WRAP=0
if [ -f index.php ] && { grep -q "$MARK" index.php || grep -q "banIpIptables" index.php; }; then
  IS_WRAP=1
fi

if [ "$ACTION" = "uninstall" ]; then
  if [ "$IS_WRAP" -eq 1 ]; then
    if [ ! -f index.php.bak ]; then
      echo "❌ index.php.bak tidak ada, index.php asli tidak bisa dipulihkan"
      exit 1
    fi
    T="index.php.rx$$.tmp"
    cp index.php.bak "$T" && chown "$OWN" "$T" 2>/dev/null; mv -f "$T" index.php || exit 1
    rm -f index.php.bak challenge.php 429.php rx_lib.php
    echo "✅ Captcha dinonaktifkan, index.php asli dipulihkan"
  else
    echo "✅ Captcha tidak terpasang, tidak ada yang diubah"
  fi
  exit 0
fi

if [ ! -f index.php ]; then
  echo "❌ index.php not found in $DIR"
  exit 1
fi

if [ "$IS_WRAP" -eq 1 ]; then
  if [ ! -f index.php.bak ]; then
    echo "❌ index.php.bak (index asli panel) hilang, tidak aman melanjutkan"
    exit 1
  fi
  echo "✅ Captcha sudah terpasang, file diperbarui"
else
  # index.php terbaru dari panel (juga setelah update panel) selalu dibackup ulang
  cp -a index.php index.php.bak
  echo "✅ Backup created: $DIR/index.php.bak"
fi

put 429.php <<'HTML_EOF'
<!-- REXZZY_CAPTCHA_V1 -->
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>429 - Too Many Requests</title>

<link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.5.2/css/all.min.css">

<style>
*{
    margin:0;
    padding:0;
    box-sizing:border-box;
    font-family:Arial,sans-serif;
}

body{
    background:#000;
    height:100vh;
    display:flex;
    justify-content:center;
    align-items:center;
    text-align:center;
    color:#fff;
}

.box{
    width:90%;
    max-width:320px;
}

h1{
    font-size:20px;
    font-weight:700;
    margin-bottom:25px;
}

button{
    width:100%;
    padding:14px;
    border:none;
    border-radius:35px;
    background:linear-gradient(135deg,#2563eb,#3b82f6);
    color:#fff;
    font-size:17px;
    font-weight:600;
    cursor:pointer;
    transition:.2s;
    box-shadow:0 0 20px rgba(59,130,246,.35);
}

button i{
    margin-right:8px;
}

button:active{
    transform:scale(.98);
}
</style>
</head>
<body>

<div class="box">
    <h1>Too Many Requests</h1>

    <button onclick="location.reload()">
        <i class="fa-solid fa-rotate-right"></i>
        Refresh page
    </button>
</div>

</body>
</html>

HTML_EOF
put rx_lib.php <<'PHP_EOF'
<?php
// REXZZY_CAPTCHA_V1 - fungsi bersama index.php & challenge.php
error_reporting(0);

if (!defined('RX_GUARD_CFG')) {
    define('RX_GUARD_CFG', '/var/lib/rexzzy-guard/config.json');
}

function rx_in_cidr($ip, $cidr)
{
    $parts = explode('/', $cidr);
    $a = @inet_pton($ip);
    $b = @inet_pton($parts[0]);
    if ($a === false || $b === false || strlen($a) !== strlen($b)) {
        return false;
    }
    $bits = (int) $parts[1];
    $bytes = intdiv($bits, 8);
    $rem = $bits % 8;
    if ($bytes > 0 && substr($a, 0, $bytes) !== substr($b, 0, $bytes)) {
        return false;
    }
    if ($rem > 0) {
        $mask = (0xFF << (8 - $rem)) & 0xFF;
        if ((ord($a[$bytes]) & $mask) !== (ord($b[$bytes]) & $mask)) {
            return false;
        }
    }
    return true;
}

// IP asli pengunjung. Header CF-Connecting-IP HANYA dipercaya jika request datang dari server Cloudflare,
// supaya penyerang tidak bisa memalsukan IP white list lewat header.
function rx_client_ip()
{
    static $ip = null;
    if ($ip !== null) {
        return $ip;
    }
    $remote = $_SERVER['REMOTE_ADDR'] ?? '0.0.0.0';
    $ip = $remote;
    if (!empty($_SERVER['HTTP_CF_CONNECTING_IP'])) {
        $cf = [
            '173.245.48.0/20', '103.21.244.0/22', '103.22.200.0/22', '103.31.4.0/22', '141.101.64.0/18',
            '108.162.192.0/18', '190.93.240.0/20', '188.114.96.0/20', '197.234.240.0/22', '198.41.128.0/17',
            '162.158.0.0/15', '104.16.0.0/13', '104.24.0.0/14', '172.64.0.0/13', '131.0.72.0/22',
            '2400:cb00::/32', '2606:4700::/32', '2803:f800::/32', '2405:b500::/32', '2405:8100::/32',
            '2a06:98c0::/29', '2c0f:f248::/32',
        ];
        foreach ($cf as $range) {
            if (rx_in_cidr($remote, $range)) {
                $cand = trim(explode(',', $_SERVER['HTTP_CF_CONNECTING_IP'])[0]);
                if (filter_var($cand, FILTER_VALIDATE_IP)) {
                    $ip = $cand;
                }
                break;
            }
        }
    }
    return $ip;
}

// White IP = whitelist menu Anti DDoS + IP node + IP bawaan. White IP TETAP diverifikasi captcha,
// tetapi tidak pernah kena rate limit / blokir / 429.
function rx_whitelist()
{
    static $wl = null;
    if ($wl !== null) {
        return $wl;
    }
    $wl = ['168.144.129.131', '114.10.134.224', '68.183.228.145', '127.0.0.1', '::1'];
    $raw = @file_get_contents(RX_GUARD_CFG);
    $cfg = $raw ? json_decode($raw, true) : null;
    if (is_array($cfg)) {
        foreach (['whitelist', 'node_ips'] as $k) {
            if (isset($cfg[$k]) && is_array($cfg[$k])) {
                foreach ($cfg[$k] as $item) {
                    if (is_string($item) && filter_var($item, FILTER_VALIDATE_IP)) {
                        $wl[] = $item;
                    }
                }
            }
        }
    }
    if (!empty($_SERVER['SERVER_ADDR'])) {
        $wl[] = $_SERVER['SERVER_ADDR'];
    }
    $wl = array_values(array_unique($wl));
    return $wl;
}

function rx_is_whitelisted($ip)
{
    return in_array($ip, rx_whitelist(), true);
}
PHP_EOF
put challenge.php <<'PHP_EOF'
<?php
// REXZZY_CAPTCHA_V1
error_reporting(0);
require_once __DIR__ . '/rx_lib.php';

$ip = rx_client_ip();
$challengeFile = sys_get_temp_dir() . "/challenge_" . md5($ip);
$verifiedFile = sys_get_temp_dir() . "/verified_" . md5($ip);
$jsChallengeFile = sys_get_temp_dir() . "/jschallenge_" . md5($ip);

if (file_exists($verifiedFile) && (time() - filemtime($verifiedFile)) < 900) {
    if (isset($_GET['check']) && $_GET['check'] == 1) {
        header('Content-Type: application/json');
        echo json_encode(['verified' => true]);
        exit;
    }
    if (strpos($_SERVER['REQUEST_URI'], 'challenge.php') === false && strpos($_SERVER['REQUEST_URI'], '_challenge_verifikasi') === false) {
        return;
    }
}

if (!file_exists($jsChallengeFile)) {
    $jsChallenge = [
        'challenge' => bin2hex(random_bytes(16)),
        'answer' => null,
        'expires' => time() + 120
    ];
    file_put_contents($jsChallengeFile, json_encode($jsChallenge));
} else {
    $jsChallenge = json_decode(file_get_contents($jsChallengeFile), true);
    if ($jsChallenge['expires'] < time()) {
        $jsChallenge = [
            'challenge' => bin2hex(random_bytes(16)),
            'answer' => null,
            'expires' => time() + 120
        ];
        file_put_contents($jsChallengeFile, json_encode($jsChallenge));
    }
}

if (!file_exists($challengeFile)) {
    $challenge = [
        'token' => bin2hex(random_bytes(32)),
        'expires' => time() + 120,
        'verified' => false
    ];
    file_put_contents($challengeFile, json_encode($challenge));
} else {
    $challenge = json_decode(file_get_contents($challengeFile), true);
    if ($challenge['expires'] < time()) {
        $challenge = [
            'token' => bin2hex(random_bytes(32)),
            'expires' => time() + 120,
            'verified' => false
        ];
        file_put_contents($challengeFile, json_encode($challenge));
    }
}

if ($_SERVER['REQUEST_METHOD'] === 'GET' && isset($_GET['token']) && isset($_GET['js_answer'])) {

    $jsValid = false;

    if ($_GET['js_answer'] === $jsChallenge['challenge']) {
        $jsValid = true;
    }

    if ($_GET['token'] === $challenge['token'] && $jsValid) {

        $challenge['verified'] = true;
        file_put_contents($challengeFile, json_encode($challenge));
        file_put_contents($verifiedFile, time());

        header('Content-Type: application/json');

        echo json_encode([
            'success' => true,
            'message' => 'Verification successful'
        ]);

        exit;
    }

    header('Content-Type: application/json');

    echo json_encode([
        'success' => false,
        'error' => 'Invalid verification'
    ]);

    exit;
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $input = json_decode(file_get_contents('php://input'), true);
    
    $jsValid = false;
    if (isset($input['js_answer']) && $input['js_answer'] === $jsChallenge['challenge']) {
        $jsValid = true;
    }
    
    if ($input['token'] === $challenge['token'] && $jsValid) {
        $challenge['verified'] = true;
        file_put_contents($challengeFile, json_encode($challenge));
        file_put_contents($verifiedFile, time());
        
        echo json_encode([
            'success' => true,
            'message' => 'Verification successful'
        ]);
        exit;
    }
    
    echo json_encode([
        'success' => false,
        'error' => 'Invalid verification'
    ]);
    exit;
}

header('Content-Type: text/html; charset=utf-8');
?>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Just a moment...</title>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
<style>
:root {
    --bg: #04060a;
    --card: rgba(13, 19, 33, 0.72);
    --border: rgba(255, 255, 255, 0.08);
    --text: #f1f5f9;
    --muted: #8b98ad;
    --accent: #60a5fa;
    --accent-2: #3b82f6;
    --accent-3: #2563eb;
    --violet: #818cf8;
}

* {
    margin: 0;
    padding: 0;
    box-sizing: border-box;
    font-family: 'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif;
    -webkit-font-smoothing: antialiased;
}

html, body {
    height: 100%;
}

body {
    min-height: 100vh;
    min-height: 100dvh; /* pas di tengah layar HP */
    display: flex;
    justify-content: center;
    align-items: center;
    padding: 20px;
    background: var(--bg);
    position: relative;
    overflow: hidden;
}

/* Ambient background */
body::before,
body::after {
    content: "";
    position: fixed;
    border-radius: 50%;
    filter: blur(120px);
    z-index: 0;
    pointer-events: none;
}

body::before {
    width: 520px;
    height: 520px;
    top: -160px;
    left: -120px;
    background: radial-gradient(circle, rgba(59, 130, 246, 0.35), transparent 70%);
    animation: float1 14s ease-in-out infinite alternate;
}

body::after {
    width: 480px;
    height: 480px;
    bottom: -180px;
    right: -120px;
    background: radial-gradient(circle, rgba(129, 140, 248, 0.28), transparent 70%);
    animation: float2 16s ease-in-out infinite alternate;
}

@keyframes float1 {
    to { transform: translate(60px, 50px) scale(1.12); }
}

@keyframes float2 {
    to { transform: translate(-50px, -60px) scale(1.1); }
}

.grid-bg {
    position: fixed;
    inset: 0;
    z-index: 0;
    background-image:
        linear-gradient(rgba(255, 255, 255, 0.025) 1px, transparent 1px),
        linear-gradient(90deg, rgba(255, 255, 255, 0.025) 1px, transparent 1px);
    background-size: 52px 52px;
    -webkit-mask-image: radial-gradient(ellipse at center, #000 20%, transparent 72%);
    mask-image: radial-gradient(ellipse at center, #000 20%, transparent 72%);
    pointer-events: none;
}

.wrapper {
    position: relative;
    z-index: 1;
    width: 100%;
    max-width: 420px;
    margin: auto; /* jaga tetap di tengah */
    animation: rise 0.8s cubic-bezier(0.16, 1, 0.3, 1) both;
}

@keyframes rise {
    from { opacity: 0; transform: translateY(24px) scale(0.98); }
    to { opacity: 1; transform: translateY(0) scale(1); }
}

/* Card with gradient border */
.recaptcha-box {
    position: relative;
    width: 100%;
    padding: 22px;
    border-radius: 26px;
    background: var(--card);
    -webkit-backdrop-filter: blur(24px) saturate(140%);
    backdrop-filter: blur(24px) saturate(140%);
    border: 1px solid var(--border);
    box-shadow:
        0 30px 80px rgba(0, 0, 0, 0.6),
        0 0 0 1px rgba(255, 255, 255, 0.02),
        inset 0 1px 0 rgba(255, 255, 255, 0.07);
    overflow: hidden;
}

.recaptcha-box::before {
    content: "";
    position: absolute;
    inset: 0;
    border-radius: inherit;
    padding: 1px;
    background: linear-gradient(140deg, rgba(96, 165, 250, 0.55), rgba(255, 255, 255, 0.03) 35%, rgba(255, 255, 255, 0.03) 65%, rgba(129, 140, 248, 0.45));
    -webkit-mask: linear-gradient(#000 0 0) content-box, linear-gradient(#000 0 0);
    -webkit-mask-composite: xor;
    mask-composite: exclude;
    pointer-events: none;
}

.recaptcha-box::after {
    content: "";
    position: absolute;
    top: 0;
    left: -60%;
    width: 50%;
    height: 100%;
    background: linear-gradient(100deg, transparent, rgba(255, 255, 255, 0.045), transparent);
    transform: skewX(-18deg);
    animation: sheen 7s ease-in-out infinite;
    pointer-events: none;
}

@keyframes sheen {
    0%, 60% { left: -60%; }
    100% { left: 140%; }
}

.header {
    display: flex;
    align-items: center;
    gap: 8px;
    margin-bottom: 18px;
    padding-bottom: 16px;
    border-bottom: 1px solid rgba(255, 255, 255, 0.06);
}

.status-dot {
    width: 7px;
    height: 7px;
    border-radius: 50%;
    background: #22c55e;
    box-shadow: 0 0 10px rgba(34, 197, 94, 0.8);
    animation: pulse 2s ease-in-out infinite;
}

@keyframes pulse {
    50% { opacity: 0.4; transform: scale(0.8); }
}

.header span {
    font-size: 11px;
    font-weight: 500;
    letter-spacing: 0.14em;
    text-transform: uppercase;
    color: var(--muted);
}

.top {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 14px;
}

.left {
    display: flex;
    align-items: center;
    gap: 16px;
}

.checkbox {
    width: 42px;
    height: 42px;
    flex-shrink: 0;
    border-radius: 13px;
    border: 1.5px solid rgba(255, 255, 255, 0.16);
    background: linear-gradient(145deg, rgba(255, 255, 255, 0.07), rgba(255, 255, 255, 0.015));
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    transition: all 0.35s cubic-bezier(0.16, 1, 0.3, 1);
    position: relative;
    overflow: hidden;
    box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.08), 0 4px 14px rgba(0, 0, 0, 0.35);
}

.checkbox:hover {
    transform: translateY(-2px) scale(1.05);
    border-color: var(--accent);
    box-shadow: 0 0 0 4px rgba(96, 165, 250, 0.12), 0 10px 28px rgba(96, 165, 250, 0.3), inset 0 1px 0 rgba(255, 255, 255, 0.12);
}

.checkbox:active {
    transform: scale(0.96);
}

.checkbox.loading {
    border-color: var(--accent);
    box-shadow: 0 0 0 4px rgba(96, 165, 250, 0.1), 0 0 34px rgba(59, 130, 246, 0.4), inset 0 0 20px rgba(59, 130, 246, 0.1);
}

.checkbox.checked {
    background: linear-gradient(135deg, var(--accent-3), var(--accent-2) 55%, var(--accent));
    border-color: var(--accent);
    box-shadow: 0 0 0 4px rgba(59, 130, 246, 0.15), 0 8px 32px rgba(59, 130, 246, 0.55), inset 0 1px 0 rgba(255, 255, 255, 0.3);
}

.checkbox svg {
    width: 20px;
    height: 20px;
    stroke: white;
    stroke-width: 3;
    fill: none;
    stroke-linecap: round;
    stroke-linejoin: round;
    opacity: 0;
    transform: scale(0.5);
    transition: 0.35s cubic-bezier(0.34, 1.56, 0.64, 1);
    position: absolute;
}

.checkbox.checked svg {
    opacity: 1;
    transform: scale(1);
}

.spinner {
    position: absolute;
    width: 24px;
    height: 24px;
    border-radius: 50%;
    border: 2.5px solid rgba(255, 255, 255, 0.1);
    border-top: 2.5px solid var(--accent);
    border-right: 2.5px solid var(--accent-3);
    opacity: 0;
    animation: spin 0.8s linear infinite;
    box-shadow: 0 0 16px rgba(96, 165, 250, 0.45);
}

.checkbox.loading .spinner {
    opacity: 1;
}

.checkbox.loading svg {
    opacity: 0;
}

@keyframes spin {
    100% { transform: rotate(360deg); }
}

.text-wrap {
    display: flex;
    flex-direction: column;
}

.main-text {
    color: var(--text);
    font-size: 17px;
    font-weight: 600;
    letter-spacing: -0.01em;
}

.sub-text {
    margin-top: 3px;
    font-size: 12px;
    color: var(--muted);
    letter-spacing: 0.01em;
}

.right {
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 6px;
}

.logo-box {
    width: 46px;
    height: 46px;
    border-radius: 15px;
    display: flex;
    justify-content: center;
    align-items: center;
    background: linear-gradient(145deg, rgba(96, 165, 250, 0.16), rgba(129, 140, 248, 0.06));
    border: 1px solid rgba(96, 165, 250, 0.22);
    box-shadow: 0 0 24px rgba(59, 130, 246, 0.18), inset 0 1px 0 rgba(255, 255, 255, 0.08);
}

.logo-box svg {
    filter: drop-shadow(0 0 6px rgba(96, 165, 250, 0.5));
}

.small {
    font-size: 9.5px;
    font-weight: 600;
    letter-spacing: 0.08em;
    text-transform: uppercase;
    color: var(--muted);
}

.error-message {
    margin-top: 18px;
    padding: 12px 14px;
    border-radius: 12px;
    background: rgba(220, 38, 38, 0.12);
    border: 1px solid rgba(220, 38, 38, 0.3);
    color: #f87171;
    font-size: 12.5px;
    font-weight: 500;
    text-align: center;
    display: none;
    animation: fadeIn 0.35s ease both;
}

@keyframes fadeIn {
    from { opacity: 0; transform: translateY(-6px); }
    to { opacity: 1; transform: translateY(0); }
}

.footer {
    margin-top: 18px;
    text-align: center;
    font-size: 11px;
    color: rgba(139, 152, 173, 0.65);
    letter-spacing: 0.02em;
}

@media (max-width: 440px) {
    .recaptcha-box { padding: 18px; border-radius: 22px; }
    .main-text { font-size: 16px; }
}

@media (prefers-reduced-motion: reduce) {
    * { animation: none !important; transition: none !important; }
}
</style>
</head>
<body>
<div class="grid-bg"></div>
<div class="wrapper">
<div class="recaptcha-box">
    <div class="header">
        <div class="status-dot"></div>
        <span>Secure connection</span>
    </div>
    <div class="top">
        <div class="left">
            <div class="checkbox" id="check">
                <div class="spinner"></div>
                <svg viewBox="0 0 24 24"><path d="M5 13l4 4L19 7"/></svg>
            </div>
            <div class="text-wrap">
                <div class="main-text">I'm not a robot</div>
                <div class="sub-text">Security verification required</div>
            </div>
        </div>
        <div class="right">
            <div class="logo-box"><svg viewBox="0 0 24 24" width="28" height="28" fill="none" stroke="#60a5fa" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3l8 3v6c0 4.5-3.2 8.2-8 9-4.8-.8-8-4.5-8-9V6z"/><path d="M9 12l2 2 4-4"/></svg></div>
            <div class="small">Rexzzy Protect</div>
        </div>
    </div>
    <div class="error-message" id="errorMsg"></div>
</div>
</div>
<script>
const check = document.getElementById("check");
const errorMsg = document.getElementById("errorMsg");
let loading = false;
const token = "<?php echo $challenge['token']; ?>";
const jsChallenge = "<?php echo $jsChallenge['challenge']; ?>";

function solveJSChallenge() {
    return jsChallenge;
}

async function checkBrowser() {
    const checks = {
        cookiesEnabled: navigator.cookieEnabled,
        userAgent: navigator.userAgent,
        language: navigator.language,
        platform: navigator.platform,
        hardwareConcurrency: navigator.hardwareConcurrency || 0,
        deviceMemory: navigator.deviceMemory || 0,
        maxTouchPoints: navigator.maxTouchPoints || 0,
        doNotTrack: navigator.doNotTrack,
        productSub: navigator.productSub,
        vendor: navigator.vendor
    };
    
    if (navigator.webdriver === true || navigator.userAgent.includes('Headless')) {
        checks.isHeadless = true;
    }

    try {
        const canvas = document.createElement('canvas');
        canvas.width = 200;
        canvas.height = 50;
        const ctx = canvas.getContext('2d');
        ctx.fillStyle = '#000';
        ctx.fillRect(0, 0, canvas.width, canvas.height);
        ctx.fillStyle = '#fff';
        ctx.font = '14px Arial';
        ctx.fillText('test', 10, 25);
        ctx.fillStyle = '#f00';
        ctx.fillRect(50, 20, 30, 20);
        checks.canvasFingerprint = canvas.toDataURL();
    } catch(e) {}

    try {
        const canvas = document.createElement('canvas');
        const gl = canvas.getContext('webgl') || canvas.getContext('experimental-webgl');
        if (gl) {
            const debugInfo = gl.getExtension('WEBGL_debug_renderer_info');
            if (debugInfo) {
                checks.webglVendor = gl.getParameter(debugInfo.UNMASKED_VENDOR_WEBGL);
                checks.webglRenderer = gl.getParameter(debugInfo.UNMASKED_RENDERER_WEBGL);
            }
        }
    } catch(e) {}

    try {
        const audioCtx = new (window.AudioContext || window.webkitAudioContext)();
        const analyser = audioCtx.createAnalyser();
        const oscillator = audioCtx.createOscillator();
        oscillator.connect(analyser);
        oscillator.start();
        const dataArray = new Uint8Array(analyser.frequencyBinCount);
        analyser.getByteFrequencyData(dataArray);
        checks.audioFingerprint = dataArray.slice(0, 10).join(',');
        oscillator.stop();
        audioCtx.close();
    } catch(e) {}

    try {
        if (navigator.getBattery) {
            const battery = await navigator.getBattery();
            checks.batteryLevel = battery.level;
            checks.batteryCharging = battery.charging;
        }
    } catch(e) {}

    checks.timezone = Intl.DateTimeFormat().resolvedOptions().timeZone;
    checks.screenResolution = `${screen.width}x${screen.height}`;
    checks.screenColorDepth = screen.colorDepth;
    checks.screenPixelDepth = screen.pixelDepth;

    checks.languages = navigator.languages;

    try {
        const tlsTest = await fetch('https://www.cloudflare.com/cdn-cgi/trace', { method: 'GET', cache: 'no-store' });
        const text = await tlsTest.text();
        const match = text.match(/tls=([^\n]+)/);
        if (match) checks.tlsVersion = match[1];
        const cipherMatch = text.match(/cipher=([^\n]+)/);
        if (cipherMatch) checks.cipherSuite = cipherMatch[1];
    } catch(e) {}
    
    return checks;
}

check.addEventListener("click", async () => {
    if (loading || check.classList.contains("checked")) return;
    
    loading = true;
    check.classList.add("loading");
    errorMsg.style.display = "none";
    
    const browserChecks = await checkBrowser();
    const jsAnswer = solveJSChallenge();
    
    let isValid = true;
    let reason = '';
    
    if (browserChecks.isHeadless === true) {
        isValid = false;
        reason = 'Headless browser detected';
    } else if (!browserChecks.cookiesEnabled) {
        isValid = false;
        reason = 'Cookies disabled';
    } else if (browserChecks.hardwareConcurrency === 0) {
        isValid = false;
        reason = 'Invalid hardware concurrency';
    }
    
    if (!isValid) {
        setTimeout(() => {
            check.classList.remove("loading");
            loading = false;
            errorMsg.style.display = "block";
            errorMsg.innerHTML = "❌ Verification failed: " + reason;
            setTimeout(() => errorMsg.style.display = "none", 3000);
        }, 500);
        return;
    }
    
    try {
        const response = await fetch(window.location.href, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ token: token, js_answer: jsAnswer, browser_data: browserChecks })
        });
        const result = await response.json();
        
        if (result.success) {
            setTimeout(() => {
                check.classList.remove("loading");
                check.classList.add("checked");
                loading = false;
                errorMsg.style.display = "block";
                errorMsg.style.background = "rgba(34,197,94,.15)";
                errorMsg.style.borderColor = "rgba(34,197,94,.3)";
                errorMsg.style.color = "#22c55e";
                errorMsg.innerHTML = "✓ Verification successful! Redirecting...";
                setTimeout(() => window.location.href = "/", 1500);
            }, 500);
        } else {
            throw new Error(result.error || "Verification failed");
        }
    } catch(err) {
        setTimeout(() => {
            check.classList.remove("loading");
            loading = false;
            errorMsg.style.display = "block";
            errorMsg.innerHTML = "❌ Verification failed: " + err.message;
            setTimeout(() => errorMsg.style.display = "none", 3000);
        }, 500);
    }
});
</script>
</body>
</html>
<?php
exit;
PHP_EOF
put index.php <<'PHP_EOF'
<?php
// REXZZY_CAPTCHA_V1
error_reporting(0);
require_once __DIR__ . '/rx_lib.php';

$tmp = sys_get_temp_dir();
$ip = rx_client_ip();
$ua = trim($_SERVER['HTTP_USER_AGENT'] ?? '');
$uri = $_SERVER['REQUEST_URI'] ?? '';
$path = parse_url($uri, PHP_URL_PATH) ?? '/';
$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

function rx_boot()
{
    if (file_exists(__DIR__ . '/index.php.bak')) {
        require __DIR__ . '/index.php.bak';
    } else {
        echo "Panel is running normally.";
    }
    exit;
}

function rx_429($retry = 60)
{
    http_response_code(429);
    header('Retry-After: ' . (int) $retry);
    header('Cache-Control: no-store');
    $f = __DIR__ . '/429.php';
    if (is_file($f)) {
        readfile($f);
    } else {
        echo 'Too Many Requests';
    }
    exit;
}

// Blokir lunak 1 jam (tanpa root) + catatan log. White IP tidak pernah diblokir.
function rx_ban($ip, $reason)
{
    global $tmp;
    if (rx_is_whitelisted($ip)) {
        return;
    }
    $f = $tmp . '/rxban_' . md5($ip);
    if (is_file($f) && (int) @file_get_contents($f) > time()) {
        return;
    }
    @file_put_contents($f, time() + 3600);
    $log = dirname(__DIR__) . '/storage/logs/rexzzy-captcha-ban.log';
    @file_put_contents($log, date('Y-m-d H:i:s') . " | IP: $ip | Reason: $reason\n", FILE_APPEND);
}

// Bersihkan file sementara lama (1 dari 300 request)
if (mt_rand(1, 300) === 1) {
    foreach ((array) glob($tmp . '/{challenge,verified,jschallenge,packet,concurrent,daily,rate,rxban}_*', GLOB_BRACE) as $old) {
        if (is_file($old) && filemtime($old) < time() - 172800) {
            @unlink($old);
        }
    }
}

$whitelistUa = [
    'Wings', 'Go-http-client', 'Docker', 'kube-probe', 'cadvisor', 'prometheus', 'grafana',
    'consul', 'nomad', 'vault', 'traefik', 'nginx-ingress', 'istio', 'envoy', 'linkerd'
];
$whitelistPaths = ['/health', '/healthz', '/ready', '/live', '/metrics', '/ping', '/status'];

$isWl = rx_is_whitelisted($ip);
$isApi = strpos($path, '/api/') === 0;
$isWhitelistedPath = in_array($path, $whitelistPaths, true) || strpos($path, '/.well-known/') === 0;
// UA mudah dipalsukan: UA layanan (Wings, Docker, dll) hanya dipercaya jika datang dari white IP / IP node
$isTrustedUa = false;
if ($isWl) {
    foreach ($whitelistUa as $w) {
        if (stripos($ua, $w) !== false) {
            $isTrustedUa = true;
            break;
        }
    }
}

$skipVerifikasi = $isApi || $isTrustedUa || $isWhitelistedPath || $path === '/favicon.ico' || $path === '/challenge.php';

// IP yang sedang diblokir (bukan white IP)
if (!$skipVerifikasi && !$isWl) {
    $banFile = $tmp . '/rxban_' . md5($ip);
    if (is_file($banFile) && (int) @file_get_contents($banFile) > time()) {
        rx_429((int) @file_get_contents($banFile) - time());
    }
}

// Verifikasi captcha: berlaku untuk semua pengunjung, TERMASUK white IP
if (!$skipVerifikasi) {
    $verifiedFile = $tmp . '/verified_' . md5($ip);
    $isVerified = file_exists($verifiedFile) && (time() - filemtime($verifiedFile)) < 900;
    if (!$isVerified) {
        require __DIR__ . '/challenge.php';
        exit;
    }
}

// API / layanan dan white IP: lolos tanpa rate limit, tanpa blokir, tanpa 429
if ($skipVerifikasi || $isWl) {
    rx_boot();
}

// ================= Anti flood (hanya untuk IP non-white yang sudah terverifikasi) =================
$packetCountFile = $tmp . '/packet_' . md5($ip);
$maxPackets = 500;
$packetWindow = 10;
$packetData = is_file($packetCountFile) ? json_decode((string) @file_get_contents($packetCountFile), true) : null;
if (!is_array($packetData) || time() - $packetData['time'] > $packetWindow) {
    $packetData = ['count' => 1, 'time' => time()];
} else {
    $packetData['count']++;
}
file_put_contents($packetCountFile, json_encode($packetData));

if ($packetData['count'] > $maxPackets) {
    rx_ban($ip, "Packet rate exceeded: {$packetData['count']} packets in {$packetWindow} sec");
    rx_429(60);
}

$maxBodySize = 1024 * 1024;
$contentLength = (int) ($_SERVER['CONTENT_LENGTH'] ?? 0);
if ($contentLength > $maxBodySize) {
    rx_ban($ip, "Request too large: {$contentLength} bytes");
    http_response_code(413);
    die("🚫 Request entity too large.");
}

$concurrentFile = $tmp . '/concurrent_' . md5($ip);
$concurrentData = is_file($concurrentFile) ? json_decode((string) @file_get_contents($concurrentFile), true) : null;
if (!is_array($concurrentData) || time() - $concurrentData['start_time'] > 5) {
    $concurrentData = ['requests' => 1, 'start_time' => time()];
} else {
    $concurrentData['requests']++;
}
file_put_contents($concurrentFile, json_encode($concurrentData));

if ($concurrentData['requests'] > 50) {
    rx_ban($ip, "Concurrent requests exceeded: {$concurrentData['requests']}");
    rx_429(30);
}

if (empty($ua)) {
    http_response_code(403);
    die("🚫 Empty User-Agent blocked.");
}

$badUaKeywords = [
    'curl', 'wget', 'python', 'scrapy', 'sqlmap', 'nikto', 'masscan',
    'zgrab', 'crawler', 'scanner', 'spider', 'bot', 'axios', 'okhttp',
    'libwww', 'perl', 'ruby', 'java/'
];
foreach ($badUaKeywords as $badUa) {
    if (stripos($ua, $badUa) !== false) {
        http_response_code(403);
        die("🚫 Bad User-Agent blocked.");
    }
}

$dailyLimitFile = $tmp . '/daily_' . md5($ip);
$dailyLimit = 500;
$dailyData = is_file($dailyLimitFile) ? json_decode((string) @file_get_contents($dailyLimitFile), true) : null;
if (!is_array($dailyData) || $dailyData['day'] !== date('Y-m-d')) {
    $dailyData = ['count' => 1, 'day' => date('Y-m-d')];
} else {
    $dailyData['count']++;
}
file_put_contents($dailyLimitFile, json_encode($dailyData));

if ($dailyData['count'] > $dailyLimit) {
    rx_ban($ip, "Daily limit exceeded: {$dailyData['count']} requests today");
    rx_429(3600);
}

$dangerousMethods = ['OPTIONS', 'CONNECT', 'TRACE', 'TRACK'];
if (in_array($method, $dangerousMethods, true)) {
    rx_ban($ip, "Dangerous method blocked: $method");
    http_response_code(405);
    die("🚫 Method {$method} is not allowed.");
}

// Kunci global: aktif sementara setelah ada IP yang kena rate limit. White IP tidak terkena.
$globalLockFile = $tmp . '/global_lock';
$lockDuration = 300;
if (file_exists($globalLockFile)) {
    $lockTime = (int) @file_get_contents($globalLockFile);
    if (time() - $lockTime < $lockDuration) {
        rx_429($lockDuration - (time() - $lockTime));
    } else {
        @unlink($globalLockFile);
    }
}

$rateFile = $tmp . '/rate_' . md5($ip . $method);
$rateWindow = 60;
$maxRequests = 30;

if ($method === 'POST') {
    $maxRequests = 20;
} elseif ($method === 'PUT' || $method === 'DELETE') {
    $maxRequests = 60;
    $rateWindow = 120;
}

if (strpos($path, '/login') !== false || strpos($path, '/auth') !== false) {
    $maxRequests = 20;
    $rateWindow = 300;
}

$data = is_file($rateFile) ? json_decode((string) @file_get_contents($rateFile), true) : null;
if (!is_array($data) || (time() - $data['time']) > $rateWindow) {
    $data = ['count' => 0, 'time' => time()];
}
$data['count']++;
file_put_contents($rateFile, json_encode($data));

if ($data['count'] > $maxRequests) {
    rx_ban($ip, "Rate limit exceeded: {$data['count']} requests in {$rateWindow} sec");
    file_put_contents($globalLockFile, time());
    rx_429($rateWindow);
}

rx_boot();
PHP_EOF

if [ ! -f index.php ] || ! grep -q "$MARK" index.php; then
  echo "❌ Pemasangan captcha gagal (index.php tidak terpasang)"
  exit 1
fi

echo -e "\033[1;45m        CAPTCHA INSTALL DONE        \033[0m"
