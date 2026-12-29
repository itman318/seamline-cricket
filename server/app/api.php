<?php
declare(strict_types=1);
function api(string $path): never {
    header('X-Robots-Tag: noindex');
    if (!cfg()) json_out(['error' => 'not_installed'], 503);
    if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') json_out([]);
    if ($_SERVER['REQUEST_METHOD'] !== 'GET' && $_SERVER['REQUEST_METHOD'] !== 'HEAD') json_out(['error' => 'method'], 405);
    // cPanel cron is the main runner; if it is missing, readers keep the data moving
    if (time() - (int)setting('last_live') > live_gap() + 20) { sync_due(); setting('mode', true); }
    $p = explode('/', trim($path, '/')); $get = fn(string $k, int $max = 80): string => is_string($_GET[$k] ?? null) ? mb_substr(trim($_GET[$k]), 0, $max) : '';
    $lim = max(1, min(100, (int)($get('limit') ?: 60)));
    $base = 'SELECT m.row_json, m.featured, m.note, l.short, l.name lname, l.cat, l.grp, l.country, l.sort FROM matches m JOIN leagues l ON l.id=m.league_id WHERE m.hidden=0 AND l.enabled=1';
    $rows = fn(string $sql, array $a = []): array => array_map(function ($r) { $m = json_decode($r['row_json'], true); return dress($m, $r); }, q($sql, $a)->fetchAll());
    switch ($p[0] ?? '') {
        case 'config': json_out(['name' => setting('app_name'), 'poll' => max(5, (int)setting('poll')), 'sample' => setting('mode') === 'sample', 'notice' => setting('notice'), 'min_build' => (int)setting('min_build'), 'season' => season(setting('season')), 'fresh' => (int)setting('last_ok'), 'now' => time()]);
        case 'matches':
            $a = []; $w = ''; $order = "FIELD(m.status,'live','break','next','done','off'), l.sort, m.start_at";
            switch ($get('when')) {
                case 'next': $w .= " AND m.status='next' AND m.start_at > UTC_TIMESTAMP() - INTERVAL 6 HOUR"; $order = 'm.start_at, l.sort'; break;
                case 'done': $w .= " AND m.status IN ('done','off')"; $order = 'm.start_at DESC, l.sort'; break;
                case 'all': break;
                case 'ids': $ids = array_slice(array_filter(explode(',', $get('ids', 1200)), fn($x) => preg_match('~^[\w-]{1,32}$~', $x)), 0, 40); if (!$ids) json_out(['matches' => []]); $w .= ' AND m.id IN (' . implode(',', array_fill(0, count($ids), '?')) . ')'; $a = array_values($ids); break;
                default: $w .= " AND m.status IN ('live','break')";
            }
            if (in_array($get('cat'), ['international', 'pakistan', 'league', 'other'], true)) { $w .= ' AND l.cat=?'; $a[] = $get('cat'); }
            if ($get('league') !== '') { $w .= ' AND m.league_id=?'; $a[] = $get('league'); }
            if ($get('grp') !== '') { $w .= ' AND l.grp=?'; $a[] = $get('grp'); }
            if ($get('team') !== '') { $t = addcslashes($get('team'), '\\%_'); $w .= ' AND (m.home LIKE ? OR m.away LIKE ?)'; array_push($a, "$t%", "$t%"); }
            if ($get('q') !== '') { $t = '%' . addcslashes($get('q'), '\\%_') . '%'; $w .= ' AND (m.home LIKE ? OR m.away LIKE ? OR l.name LIKE ?)'; array_push($a, $t, $t, $t); }
            json_out(['matches' => $rows("$base$w ORDER BY m.featured DESC, $order LIMIT $lim", $a)]);
        case 'match':
            $r = q(str_replace('m.row_json', 'm.full_json row_json', $base) . ' AND m.id=?', [$p[1] ?? ''])->fetch(); if (!$r) json_out(['error' => 'not_found'], 404);
            json_out(['match' => dress(json_decode($r['row_json'], true), $r)]);
        case 'leagues':
            json_out(['leagues' => array_map(fn($r) => ['id' => $r['id'], 'n' => $r['name'], 's' => $r['short'], 'cat' => $r['cat'], 'grp' => $r['grp'], 'c' => $r['country'], 'season' => $r['season'], 'live' => (int)$r['live'], 'next' => (int)$r['nxt']],
                q("SELECT l.*, COALESCE(SUM(m.status IN ('live','break')),0) live, COALESCE(SUM(m.status='next'),0) nxt FROM leagues l LEFT JOIN matches m ON m.league_id=l.id AND m.hidden=0 WHERE l.enabled=1 GROUP BY l.id ORDER BY l.sort, l.name LIMIT 400")->fetchAll())], 200, 30);
        case 'standings':
            $r = q('SELECT s.data, s.updated FROM standings s JOIN leagues l ON l.id=s.league_id WHERE l.enabled=1 AND s.league_id=?', [$p[1] ?? ''])->fetch();
            json_out(['rows' => $r ? json_decode($r['data'], true) : [], 'updated' => (int)($r['updated'] ?? 0)], 200, 60);
        case 'health': json_out(['ok' => true, 'age' => time() - (int)setting('last_ok'), 'version' => VERSION], 200, 0);
    }
    json_out(['error' => 'not_found'], 404);
}
function dress(array $m, array $r): array {
    $m['lgn'] = $r['lname']; $m['lgs'] = $r['short']; $m['cat'] = $r['cat']; $m['grp'] = $r['grp']; if ($r['note'] !== '') $m['info'] = $r['note']; $m['top'] = (bool)$r['featured'];
    return $m;
}
