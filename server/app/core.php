<?php
declare(strict_types=1);
const VERSION = '1.0.0';
define('ROOT', dirname(__DIR__));
date_default_timezone_set('UTC');
ini_set('display_errors', '0');
ini_set('log_errors', '1');
ini_set('error_log', ROOT . '/storage/error.log');

function cfg(): ?array { static $c = false; if ($c === false) $c = is_file(ROOT . '/storage/config.php') ? require ROOT . '/storage/config.php' : null; return $c; }
function e($s): string { return htmlspecialchars((string)$s, ENT_QUOTES, 'UTF-8'); }

function connect(array $c): PDO {
    $db = new PDO("mysql:host={$c['host']};dbname={$c['name']};charset=utf8mb4", $c['user'], $c['pass'], [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION, PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC, PDO::ATTR_EMULATE_PREPARES => false, PDO::ATTR_TIMEOUT => 8]);
    $db->exec("SET time_zone = '+00:00'");
    return $db;
}
function db(): PDO { static $d = null; if (!$d) { $d = connect(cfg()['db']); migrate($d); } return $d; }
function q(string $sql, array $a = []): PDOStatement { $s = db()->prepare($sql); $s->execute($a); return $s; }

/** Every schema change is one numbered step, so an update never needs hand-run SQL. */
function migrate(PDO $d): void {
    $steps = [
        1 => [
            "CREATE TABLE IF NOT EXISTS settings (k VARCHAR(60) PRIMARY KEY, v MEDIUMTEXT NOT NULL) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
            "CREATE TABLE IF NOT EXISTS admins (id INT AUTO_INCREMENT PRIMARY KEY, email VARCHAR(190) NOT NULL UNIQUE, pass VARCHAR(255) NOT NULL, epoch INT NOT NULL DEFAULT 1) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
            "CREATE TABLE IF NOT EXISTS tries (id INT AUTO_INCREMENT PRIMARY KEY, ip VARCHAR(64) NOT NULL, at INT NOT NULL, KEY ip_at (ip, at)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
            "CREATE TABLE IF NOT EXISTS leagues (id VARCHAR(32) PRIMARY KEY, name VARCHAR(190) NOT NULL, season VARCHAR(20) NOT NULL DEFAULT '', short VARCHAR(12) NOT NULL DEFAULT '', cat VARCHAR(20) NOT NULL, grp VARCHAR(12) NOT NULL DEFAULT 'men', country VARCHAR(60) NOT NULL DEFAULT '', sort INT NOT NULL DEFAULT 500, enabled TINYINT NOT NULL DEFAULT 1, edited TINYINT NOT NULL DEFAULT 0, KEY cat (cat)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
            "CREATE TABLE IF NOT EXISTS matches (id VARCHAR(32) PRIMARY KEY, league_id VARCHAR(32) NOT NULL, status VARCHAR(12) NOT NULL, start_at DATETIME NOT NULL, home VARCHAR(120) NOT NULL, away VARCHAR(120) NOT NULL, row_json MEDIUMTEXT NOT NULL, full_json LONGTEXT NOT NULL, featured TINYINT NOT NULL DEFAULT 0, hidden TINYINT NOT NULL DEFAULT 0, note VARCHAR(190) NOT NULL DEFAULT '', updated INT NOT NULL, KEY st (status, start_at), KEY lg (league_id, start_at), KEY h (home), KEY a (away)) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
            "CREATE TABLE IF NOT EXISTS standings (league_id VARCHAR(32) PRIMARY KEY, data MEDIUMTEXT NOT NULL, updated INT NOT NULL) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
            "CREATE TABLE IF NOT EXISTS usage_days (day DATE PRIMARY KEY, n INT NOT NULL DEFAULT 0, bad INT NOT NULL DEFAULT 0) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4",
        ],
    ];
    $have = 0;
    try { $have = (int)$d->query("SELECT v FROM settings WHERE k='schema'")->fetchColumn(); } catch (PDOException $x) { }
    if ($have >= max(array_keys($steps))) return;
    foreach ($steps as $n => $sqls) if ($n > $have) {
        foreach ($sqls as $s) $d->exec($s);
        $d->prepare("INSERT INTO settings (k,v) VALUES ('schema',?) ON DUPLICATE KEY UPDATE v=VALUES(v)")->execute([(string)$n]);
    }
}

const DEFAULTS = ['app_name' => 'Seamline', 'mode' => 'sample', 'api_key' => '', 'poll' => '15', 'daily_limit' => '8000', 'data_tz' => 'UTC', 'notice' => '',
    'last_live' => '0', 'last_fixtures' => '0', 'last_ok' => '0', 'last_error' => '', 'min_build' => '0',
    'season' => "President’s Trophy, 2026-09-12, 2026-10-28\nQuaid-e-Azam Trophy, 2026-11-01, 2026-12-17\nNational T20 Cup, 2027-02-05, 2027-03-06"];
/** Lines of "name, start, end" => list; a line that does not fit is left out. */
function season(string $t): array {
    $o = [];
    foreach (preg_split('~\R~', $t) as $l) if (preg_match('~^\s*(.+?)\s*,\s*(\d{4}-\d\d-\d\d)\s*,\s*(\d{4}-\d\d-\d\d)\s*$~u', $l, $m) && strtotime($m[2]) && strtotime($m[3]) && $m[2] <= $m[3]) $o[] = ['n' => $m[1], 'from' => $m[2], 'to' => $m[3]];
    return array_slice($o, 0, 8);
}
function setting(string $k, bool $fresh = false): string {
    static $all = null;
    if ($all === null || $fresh) { $all = []; foreach (q('SELECT k,v FROM settings') as $r) $all[$r['k']] = $r['v']; }
    return $all[$k] ?? DEFAULTS[$k] ?? '';
}
function save(string $k, string $v): void { q('INSERT INTO settings (k,v) VALUES (?,?) ON DUPLICATE KEY UPDATE v=VALUES(v)', [$k, $v]); setting($k, true); }

function json_out($data, int $code = 200, int $cache = 5): never {
    http_response_code($code);
    header('Content-Type: application/json; charset=utf-8');
    header('Access-Control-Allow-Origin: *');
    header('X-Content-Type-Options: nosniff');
    $body = json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_INVALID_UTF8_SUBSTITUTE);
    if ($code === 200) {
        $tag = '"' . md5($body) . '"';
        header("Cache-Control: public, max-age=$cache");
        header("ETag: $tag");
        if (trim($_SERVER['HTTP_IF_NONE_MATCH'] ?? '') === $tag) { http_response_code(304); exit; }
    } else header('Cache-Control: no-store');
    if (strlen($body) > 1400 && str_contains($_SERVER['HTTP_ACCEPT_ENCODING'] ?? '', 'gzip') && !ini_get('zlib.output_compression')) { header('Content-Encoding: gzip'); header('Vary: Accept-Encoding'); $body = gzencode($body, 5); }
    echo $body; exit;
}
