<?php
declare(strict_types=1);
function url(string $p = '/'): string { return BASE . $p; }
function go(string $p): never { header('Location: ' . url($p), true, 303); exit; }
function flash(string $m, bool $ok = true): void { $_SESSION['flash'] = [$m, $ok]; }
function tok(): string { return $_SESSION['t'] ??= bin2hex(random_bytes(16)); }
function field(): string { return '<input type="hidden" name="_t" value="' . tok() . '">'; }
function post(string $k, int $max = 500): string { return is_string($_POST[$k] ?? null) ? mb_substr(trim($_POST[$k]), 0, $max) : ''; }
function start(): void {
    $https = ($_SERVER['HTTPS'] ?? '') === 'on' || ($_SERVER['HTTP_X_FORWARDED_PROTO'] ?? '') === 'https';
    session_name('seam'); session_set_cookie_params(['lifetime' => 0, 'path' => BASE . '/', 'secure' => $https, 'httponly' => true, 'samesite' => 'Lax']); ini_set('session.use_strict_mode', '1'); session_start();
    header("Content-Security-Policy: default-src 'none'; style-src 'self'; img-src 'self' data:; font-src 'self'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'"); header('Referrer-Policy: same-origin'); header('X-Frame-Options: DENY'); header('Cache-Control: no-store');
    if ($_SERVER['REQUEST_METHOD'] === 'POST' && !hash_equals(tok(), post('_t', 64))) { http_response_code(419); page('Dobara koshish karein', '<p>Yeh page purana ho gaya tha. Wapas ja kar dobara karein.</p><a class="btn" href="' . e(url('/')) . '">Wapas</a>', false); }
}
const TABS = ['/' => 'Halat', '/matches' => 'Matches', '/leagues' => 'Leagues', '/settings' => 'Settings'];
function page(string $title, string $body, bool $nav = true): never {
    $f = $_SESSION['flash'] ?? null; unset($_SESSION['flash']); $cur = $GLOBALS['cur'] ?? '';
    echo '<!doctype html><html lang="ur-Latn"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="robots" content="noindex"><title>', e($title), ' | Seamline</title><link rel="stylesheet" href="', e(url('/assets/admin.css?v=' . VERSION)), '"></head><body>';
    echo '<header><a class="brand" href="', e(url('/')), '"><i class="ball"></i>Seamline</a>', $nav ? '<form method="post" action="' . e(url('/logout')) . '">' . field() . '<button class="link">Logout</button></form>' : '', '</header>';
    if ($nav) { echo '<nav>'; foreach (TABS as $u => $n) echo '<a href="', e(url($u)), '"', $cur === $u ? ' aria-current="page"' : '', '>', $n, '</a>'; echo '</nav>'; }
    echo '<main>'; if ($f) echo '<p class="flash ', $f[1] ? 'ok' : 'bad', '" role="status">', e($f[0]), '</p>'; echo '<h1>', e($title), '</h1>', $body, '</main></body></html>'; exit;
}
function me(): ?array { static $m = false; if ($m === false) { $m = null; if (!empty($_SESSION['uid'])) { $r = q('SELECT * FROM admins WHERE id=?', [$_SESSION['uid']])->fetch(); if ($r && (int)$r['epoch'] === ($_SESSION['ep'] ?? 0)) $m = $r; } } return $m; }
function ago(int $t): string { if (!$t) return 'abhi nahi'; $d = max(0, time() - $t); return $d < 60 ? "$d second pehle" : ($d < 3600 ? intdiv($d, 60) . ' minute pehle' : ($d < 86400 ? intdiv($d, 3600) . ' ghante pehle' : intdiv($d, 86400) . ' din pehle')); }
function pk(string $utc): string { return (new DateTimeImmutable($utc . ' UTC'))->setTimezone(new DateTimeZone('Asia/Karachi'))->format('D j M, g:i A'); }

function admin(string $path): never {
    start(); $isPost = $_SERVER['REQUEST_METHOD'] === 'POST';
    if (!cfg()) install($path);
    if ($path === '/login') login($isPost);
    if (!me()) { if ($path !== '/' && !isset(TABS[$path])) { http_response_code(404); page('Yeh page nahi mila', '<a class="btn" href="' . e(url('/')) . '">Shuru par jayein</a>', false); } go('/login'); }
    $GLOBALS['cur'] = $path;
    if ($path === '/logout' && $isPost) { $_SESSION = []; session_regenerate_id(true); go('/login'); }
    match (true) {
        $path === '/' => dash($isPost), $path === '/matches' => matches($isPost), $path === '/leagues' => leagues($isPost), $path === '/settings' => settings($isPost),
        default => (function () { http_response_code(404); page('Yeh page nahi mila', '<a class="btn" href="' . e(url('/')) . '">Halat par jayein</a>'); })(),
    };
    exit;
}
function install(string $path): never {
    $err = '';
    if ($_SERVER['REQUEST_METHOD'] === 'POST') {
        $c = ['host' => post('host') ?: 'localhost', 'name' => post('name'), 'user' => post('user'), 'pass' => is_string($_POST['dbpass'] ?? null) ? $_POST['dbpass'] : ''];
        $mail = strtolower(post('email', 190)); $pw = is_string($_POST['pass'] ?? null) ? $_POST['pass'] : '';
        if (!filter_var($mail, FILTER_VALIDATE_EMAIL)) $err = 'Email theek likhein.'; elseif (strlen($pw) < 10) $err = 'Admin password kam az kam 10 huroof ka rakhein.';
        elseif (preg_match('~[;\s]~', $c['host'] . $c['name'])) $err = 'Database ka naam aur host theek likhein.'; elseif (!is_writable(ROOT . '/storage')) $err = 'storage folder likhne ke qabil nahi. File Manager mein us ki permission 755 karein.';
        else try {
            $d = connect($c); migrate($d);
            if ((int)$d->query('SELECT COUNT(*) FROM admins')->fetchColumn() > 0) {
                // an existing database opens only for someone who already is its admin
                $s = $d->prepare('SELECT pass FROM admins WHERE email=?'); $s->execute([$mail]); if (!password_verify($pw, (string)$s->fetchColumn())) $err = 'Is database mein admin pehle se hai. Usi ka email aur password likhein.';
            } else $d->prepare('INSERT INTO admins (email,pass) VALUES (?,?)')->execute([$mail, password_hash($pw, PASSWORD_DEFAULT)]);
            if (!$err) {
                $body = "<?php\nreturn " . var_export(['db' => $c], true) . ";\n"; $h = @fopen(ROOT . '/storage/config.php', 'x'); // 'x': a second installer at the same moment loses
                if (!$h) $err = 'Install pehle hi ho chuka hai.'; else { fwrite($h, $body); fclose($h); @chmod(ROOT . '/storage/config.php', 0600); if (function_exists('opcache_invalidate')) @opcache_invalidate(ROOT . '/storage/config.php', true); flash('Install ho gaya. Ab login karein.'); go('/login'); }
            }
        } catch (PDOException $x) { error_log($x->getMessage()); $err = 'Database se rabta nahi hua. Naam, user aur password dobara dekhein.'; }
    } elseif ($path !== '/') go('/');
    $v = fn(string $k, string $d = '') => e(post($k) ?: $d);
    page('Seamline install karein', ($err ? '<p class="flash bad" role="alert">' . e($err) . '</p>' : '') . '<p>cPanel mein pehle khali MySQL database aur us ka user banayein, phir yahan likhein.</p><form method="post" class="card">' . field()
        . '<h2>Database</h2><label>Database ka naam<input name="name" required value="' . $v('name') . '"></label><label>Database user<input name="user" required value="' . $v('user') . '"></label><label>Database password<input name="dbpass" type="password"></label><label>Host<input name="host" value="' . $v('host', 'localhost') . '"></label>'
        . '<h2>Admin login</h2><label>Email<input name="email" type="email" required value="' . $v('email') . '"></label><label>Naya password<input name="pass" type="password" minlength="10" required autocomplete="new-password"><small>Kam az kam 10 huroof</small></label><button class="btn">Install karein</button></form>', false);
}
function login(bool $isPost): never {
    if (me()) go('/'); $err = '';
    if ($isPost) {
        $ip = (string)($_SERVER['REMOTE_ADDR'] ?? ''); q('DELETE FROM tries WHERE at < ?', [time() - 3600]); $mail = strtolower(post('email', 190)); $pw = is_string($_POST['pass'] ?? null) ? $_POST['pass'] : '';
        if ((int)q('SELECT COUNT(*) FROM tries WHERE (ip=? OR ip=?) AND at > ?', [$ip, 'm:' . substr(sha1($mail), 0, 40), time() - 900])->fetchColumn() >= 16) $err = 'Bohat koshishein ho gayin. 15 minute baad dobara karein.';
        else {
            $r = q('SELECT * FROM admins WHERE email=?', [$mail])->fetch(); $ok = password_verify($pw, $r['pass'] ?? '$2y$10$usesomesillystringfore7hnbRJHxXVLeakoG8K30oukPsA.ztMG');
            if ($ok && $r) { session_regenerate_id(true); $_SESSION['uid'] = $r['id']; $_SESSION['ep'] = (int)$r['epoch']; q('DELETE FROM tries WHERE ip IN (?,?)', [$ip, 'm:' . substr(sha1($mail), 0, 40)]); go('/'); }
            q('INSERT INTO tries (ip,at) VALUES (?,?),(?,?)', [$ip, time(), 'm:' . substr(sha1($mail), 0, 40), time()]); $err = 'Email ya password ghalat hai.';
        }
    }
    page('Admin login', ($err ? '<p class="flash bad" role="alert">' . e($err) . '</p>' : '') . '<form method="post" class="card">' . field() . '<label>Email<input name="email" type="email" required autocomplete="username" value="' . e(post('email')) . '"></label><label>Password<input name="pass" type="password" required autocomplete="current-password"></label><button class="btn">Login</button></form>', false);
}
function dash(bool $isPost): never {
    if ($isPost) { save('last_live', '0'); save('last_fixtures', '0'); sync_due(); setting('mode', true); $x = setting('last_error'); flash($x === '' ? 'Data taza ho gaya.' : $x, $x === ''); go('/'); }
    $n = fn(string $w) => (int)q("SELECT COUNT(*) FROM matches WHERE $w")->fetchColumn(); $s = setting('mode') === 'sample'; $u = used_today(); $lim = max(1, (int)setting('daily_limit')); $err = setting('last_error'); $old = time() - (int)setting('last_live') > max(180, live_gap() * 3);
    $b = ($err ? '<p class="flash bad">' . e($err) . '</p>' : '') . ($s ? '<p class="flash warn">App abhi farzi scores dikha rahi hai. Asli data ke liye Settings mein API key dalein.</p>' : '')
        . '<div class="stats"><div><b>' . $n("status IN ('live','break')") . '</b>Live matches</div><div><b>' . $n("status='next'") . '</b>Agle matches</div><div><b>' . e(number_format($u)) . '</b>Aaj ki requests' . ($s ? '' : ', had ' . e(number_format($lim))) . '</div></div>';
    if (!$s) $b .= '<div class="bar"><i class="w' . min(20, (int)ceil($u / $lim * 20)) . '"></i></div>';
    $b .= '<div class="card"><h2>Data</h2><p>Scores: ' . e(ago((int)setting('last_ok'))) . '<br>Schedule: ' . e(ago((int)setting('last_fixtures'))) . '</p><form method="post">' . field() . '<button class="btn">Abhi taza karein</button></form></div>';
    $b .= '<div class="card"><h2>Cron job</h2><p>' . ($old ? 'Scores ruke hue lag rahe hain. ' : '') . 'cPanel mein <b>Cron Jobs</b> kholein, <b>Once Per Minute</b> chunein aur yeh command dalein:</p><pre>php ' . e(ROOT) . '/cron.php</pre></div>'
        . '<div class="card"><h2>App ka server address</h2><p>App ki More screen mein yeh address dalein:</p><pre>' . e((($_SERVER['HTTPS'] ?? '') === 'on' || ($_SERVER['HTTP_X_FORWARDED_PROTO'] ?? '') === 'https' ? 'https' : 'http') . '://' . ($_SERVER['HTTP_HOST'] ?? '') . BASE) . '</pre></div>';
    page('Halat', $b);
}
function matches(bool $isPost): never {
    $w = in_array($_GET['when'] ?? '', ['next', 'done'], true) ? $_GET['when'] : 'live';
    if ($isPost) {
        $id = post('id', 32); $do = post('do');
        if ($do === 'top') { $on = (int)q('SELECT featured FROM matches WHERE id=?', [$id])->fetchColumn(); q('UPDATE matches SET featured=0'); if (!$on) q('UPDATE matches SET featured=1 WHERE id=?', [$id]); flash($on ? 'Match ab upar nahi rahega.' : 'Yeh match app mein sab se upar hai.'); }
        elseif ($do === 'hide') { q('UPDATE matches SET hidden=1-hidden WHERE id=?', [$id]); flash('Tabdeeli ho gayi.'); }
        elseif ($do === 'note') { q('UPDATE matches SET note=? WHERE id=?', [post('note', 190), $id]); flash('Likhai save ho gayi.'); }
        go('/matches?when=' . $w);
    }
    $sql = ['live' => "m.status IN ('live','break') ORDER BY l.sort", 'next' => "m.status='next' AND m.start_at > UTC_TIMESTAMP() - INTERVAL 1 DAY ORDER BY m.start_at", 'done' => "m.status IN ('done','off') ORDER BY m.start_at DESC"][$w];
    $b = '<div class="chips">'; foreach (['live' => 'Live', 'next' => 'Agle', 'done' => 'Khatam'] as $k => $t) $b .= '<a href="' . e(url("/matches?when=$k")) . '"' . ($k === $w ? ' aria-current="true"' : '') . ">$t</a>"; $b .= '</div>';
    $rows = q("SELECT m.*, l.name lname FROM matches m JOIN leagues l ON l.id=m.league_id WHERE $sql LIMIT 80")->fetchAll(); if (!$rows) $b .= '<p class="empty">Is waqt yahan koi match nahi.</p>';
    foreach ($rows as $r) {
        $m = json_decode($r['row_json'], true); $sc = implode(', ', array_map(fn($i) => $m[$i['side']]['n'] . ' ' . $i['r'] . ($i['w'] === null || $i['w'] >= 10 ? '' : '/' . $i['w']) . ($i['o'] ? " ({$i['o']})" : ''), $m['inn']));
        $f = '<form method="post">' . field() . '<input type="hidden" name="id" value="' . e($r['id']) . '">';
        $b .= '<div class="card' . ($r['hidden'] ? ' off' : '') . '"><small>' . e($r['lname']) . ($r['featured'] ? ' <b class="tag">Sab se upar</b>' : '') . ($r['hidden'] ? ' <b class="tag">Chhupa hua</b>' : '') . '</small><h2>' . e($r['home']) . ' v ' . e($r['away']) . '</h2><p>' . e($sc ?: pk($r['start_at'])) . ($m['info'] ? '<br>' . e($m['info']) : '') . '</p><div class="row">'
            . $f . '<button class="btn sm" name="do" value="top">' . ($r['featured'] ? 'Upar se hatayein' : 'Sab se upar') . '</button> <button class="btn sm ghost" name="do" value="hide">' . ($r['hidden'] ? 'Wapas dikhayein' : 'App se chhupayein') . '</button></form></div>'
            . $f . '<label>Apni likhai<input name="note" maxlength="190" value="' . e($r['note']) . '" placeholder="Khali ho to provider ki likhai dikhegi"></label><button class="btn sm ghost" name="do" value="note">Save</button></form></div>';
    }
    page('Matches', $b);
}
const CATS = ['international' => 'International', 'pakistan' => 'Pakistan domestic', 'league' => 'Mashoor league', 'other' => 'Baqi'];
function leagues(bool $isPost): never {
    $s = is_string($_GET['q'] ?? null) ? mb_substr(trim($_GET['q']), 0, 60) : '';
    if ($isPost) {
        $id = post('id', 32);
        if (post('do') === 'toggle') { q('UPDATE leagues SET enabled=1-enabled WHERE id=?', [$id]); flash('Tabdeeli ho gayi.'); }
        else { $n = post('name', 190); $c = post('cat', 20); if ($n === '' || !isset(CATS[$c])) flash('League ka naam khali na chhorein.', false); else { q('UPDATE leagues SET name=?, short=?, cat=?, sort=?, edited=1 WHERE id=?', [$n, post('short', 8), $c, max(0, min(9999, (int)post('sort'))), $id]); flash("$n save ho gayi."); } }
        go('/leagues' . ($s !== '' ? '?q=' . rawurlencode($s) : ''));
    }
    $like = '%' . addcslashes($s, '\\%_') . '%'; $b = '<form class="search"><input name="q" value="' . e($s) . '" placeholder="League dhoondein" aria-label="League dhoondein"><button class="btn sm">Dhoondein</button></form>';
    $rows = q('SELECT * FROM leagues WHERE name LIKE ? ORDER BY sort, name LIMIT 150', [$like])->fetchAll(); if (!$rows) $b .= '<p class="empty">Koi league nahi mili.</p>';
    foreach ($rows as $r) {
        $h = field() . '<input type="hidden" name="id" value="' . e($r['id']) . '">'; $o = ''; foreach (CATS as $k => $t) $o .= "<option value=\"$k\"" . ($k === $r['cat'] ? ' selected' : '') . ">$t</option>";
        $b .= '<details class="card' . ($r['enabled'] ? '' : ' off') . '"><summary><b class="lg">' . e($r['short']) . '</b><span>' . e($r['name']) . '<small>' . CATS[$r['cat']] . ($r['enabled'] ? '' : ', band hai') . '</small></span></summary><form method="post">' . $h . '<label>Naam<input name="name" maxlength="190" required value="' . e($r['name']) . '"></label><div class="two"><label>Chhota naam<input name="short" maxlength="8" value="' . e($r['short']) . '"></label><label>Tarteeb<input name="sort" type="number" min="0" max="9999" value="' . (int)$r['sort'] . '"></label></div><label>Hissa<select name="cat">' . $o . '</select></label><button class="btn sm">Save</button> <button class="btn sm ghost" name="do" value="toggle">' . ($r['enabled'] ? 'App se band karein' : 'App mein chalayein') . '</button></form></details>';
    }
    page('Leagues', $b);
}
function settings(bool $isPost): never {
    if ($isPost && post('do') === 'pass') {
        $m = me(); $old = (string)($_POST['old'] ?? ''); $new = (string)($_POST['new'] ?? '');
        if (!password_verify($old, $m['pass'])) flash('Purana password ghalat hai.', false); elseif (strlen($new) < 10) flash('Naya password kam az kam 10 huroof ka rakhein.', false);
        else { q('UPDATE admins SET pass=?, epoch=epoch+1 WHERE id=?', [password_hash($new, PASSWORD_DEFAULT), $m['id']]); $_SESSION['ep'] = (int)$m['epoch'] + 1; session_regenerate_id(true); flash('Password badal gaya. Baqi devices logout ho gayin.'); }
        go('/settings');
    }
    if ($isPost) {
        $tz = post('data_tz', 60); if (!in_array($tz, timezone_identifiers_list(), true)) { flash('Timezone theek likhein, maslan UTC ya Asia/Karachi.', false); go('/settings'); }
        $key = post('api_key', 200); $mode = post('mode') === 'live' ? 'live' : 'sample';
        if ($mode === 'live' && $key === '' && setting('api_key') === '') { flash('Asli data ke liye pehle API key dalein.', false); go('/settings'); }
        $sw = $mode !== setting('mode'); if ($key !== '') save('api_key', $key);
        save('app_name', post('app_name', 40) ?: 'Seamline'); save('notice', post('notice', 240)); save('poll', (string)max(5, min(300, (int)post('poll')))); save('daily_limit', (string)max(100, min(5000000, (int)post('daily_limit')))); save('data_tz', $tz); save('mode', $mode);
        $sea = post('season', 1500); if ($sea === '' || count(season($sea)) === count(array_filter(array_map('trim', preg_split('~\R~', $sea))))) save('season', $sea); else { flash('Baqi save ho gaya, lekin season ki koi line theek nahi. Aise likhein: Naam, 2027-02-05, 2027-03-06', false); go('/settings'); }
        if ($sw) { foreach (['matches', 'standings', 'leagues'] as $t) q("DELETE FROM $t"); save('last_live', '0'); save('last_fixtures', '0'); save('last_ok', '0'); save('last_error', ''); } // sample and real matches never mix
        flash($sw ? ($mode === 'live' ? 'Asli data chalu. Halat par ja kar taza karein.' : 'Farzi scores chalu.') : 'Settings save ho gayin.'); go('/settings');
    }
    $v = fn(string $k) => e(setting($k)); $k = setting('api_key'); $m = setting('mode');
    page('Settings', '<form method="post" class="card">' . field() . '<h2>Data</h2><fieldset><legend>Scores kahan se</legend><label class="pick"><input type="radio" name="mode" value="sample"' . ($m === 'sample' ? ' checked' : '') . '> Farzi scores, test ke liye</label><label class="pick"><input type="radio" name="mode" value="live"' . ($m === 'live' ? ' checked' : '') . '> Asli data, API-Cricket se</label></fieldset>'
        . '<label>API key<input name="api_key" type="password" autocomplete="off" placeholder="' . ($k !== '' ? 'Mojood hai, aakhri huroof ' . e(substr($k, -4)) : 'API-Cricket se mili hui key') . '"></label><div class="two"><label>Har kitne second baad<input name="poll" type="number" min="5" max="300" value="' . $v('poll') . '"></label><label>Rozana ki had<input name="daily_limit" type="number" min="100" value="' . $v('daily_limit') . '"></label></div><label>Data ka timezone<input name="data_tz" value="' . $v('data_tz') . '"><small>Agar matches ka waqt aage peeche ho to yeh badlein.</small></label>'
        . '<h2>App</h2><label>App ka naam<input name="app_name" maxlength="40" value="' . $v('app_name') . '"></label><label>App mein paigham<input name="notice" maxlength="240" value="' . $v('notice') . '" placeholder="Khali ho to kuch nahi dikhega"></label><label>Pakistan domestic season<textarea name="season" rows="5" maxlength="1500">' . $v('season') . '</textarea><small>Har line mein: naam, shuru, khatam. Maslan National T20 Cup, 2027-02-05, 2027-03-06</small></label><button class="btn">Save</button></form>'
        . '<form method="post" class="card">' . field() . '<h2>Password</h2><input type="hidden" name="do" value="pass"><label>Purana password<input name="old" type="password" required autocomplete="current-password"></label><label>Naya password<input name="new" type="password" minlength="10" required autocomplete="new-password"></label><button class="btn ghost">Password badlein</button></form>');
}
