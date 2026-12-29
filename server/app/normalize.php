<?php
declare(strict_types=1);
/** Turns one event of the data provider into the shape the app reads. Tolerant on purpose: a missing part leaves that part out, never breaks the match. */
function num($v): ?int { return is_numeric($v) ? (int)$v : null; }
function parse_score(?string $s): ?array {
    if ($s === null || !preg_match('~(\d+)(?:\s*/\s*(\d+))?(\s*d)?~', $s, $m)) return null;
    return ['r' => (int)$m[1], 'w' => isset($m[2]) && $m[2] !== '' ? (int)$m[2] : null, 'd' => !empty($m[3])];
}
function balls_of(?string $o): int { if ($o === null || !preg_match('~(\d+)(?:\.(\d))?~', $o, $m)) return 0; return (int)$m[1] * 6 + (int)($m[2] ?? 0); }
function overs_of(int $b): string { return intdiv($b, 6) . ($b % 6 ? '.' . $b % 6 : ''); }

function parse_ball(array $c): array {
    $post = trim((string)($c['post'] ?? '')); $txt = $post; $bowler = $batter = '';
    if (preg_match('~^(.+?)\s+to\s+(.+?)(?:\s*[,:]\s*(.*))?$~u', $post, $m)) { $bowler = trim($m[1]); $batter = trim($m[2]); $txt = trim($m[3] ?? ''); }
    $rf = trim((string)($c['runs'] ?? '')); $l = strtolower($txt);
    $runs = preg_match('~\d+~', $rf, $m) ? (int)$m[0] : (preg_match('~(\d+)\s*run~', $l, $m) ? (int)$m[1] : 0);
    $k = 'run';
    if (preg_match('~^w(icket)?$|^out$|\d*w$~i', $rf) && !preg_match('~wd|wide~i', $rf) || preg_match('~\bout\b|\bwicket\b|\bbowled\b|\bcaught\b|\blbw\b|\bstumped\b|run out~', $l) && !str_contains($l, 'not out')) $k = 'wicket';
    elseif (preg_match('~wd|\bwides?\b~i', "$rf $l")) { $k = 'wide'; $runs = max(1, $runs); }
    elseif (preg_match('~\bnb\b|no[- ]ball~i', "$rf $l")) { $k = 'noball'; $runs = max(1, $runs); }
    elseif (preg_match('~\blb\b|leg[- ]?byes?~i', "$rf $l")) $k = 'legbye';
    elseif (preg_match('~\bbyes?\b~i', "$rf $l")) $k = 'bye';
    elseif (!$runs && preg_match('~\bsix\b~', $l)) $runs = 6;
    elseif (!$runs && preg_match('~\bfour\b~', $l)) $runs = 4;
    return ['o' => (string)($c['overs'] ?? ''), 'r' => $runs, 'k' => $k, 'bw' => $bowler, 'bt' => $batter];
}
function limited(string $type): int { $t = strtolower($type); foreach (['t10' => 10, 'hundred' => 20, 't20' => 20, 'twenty20' => 20, 'odi' => 50, 'list a' => 50, 'one-day' => 50, 'one day' => 50] as $k => $n) if (str_contains($t, $k)) return $n; return 0; }

function normalize(array $ev, string $tz = 'UTC'): ?array {
    $id = (string)($ev['event_key'] ?? ''); $home = trim((string)($ev['event_home_team'] ?? '')); $away = trim((string)($ev['event_away_team'] ?? ''));
    if ($id === '' || $home === '' || $away === '') return null;
    try { $z = new DateTimeZone($tz); } catch (Throwable $x) { $z = new DateTimeZone('UTC'); }
    try { $start = new DateTimeImmutable(($ev['event_date_start'] ?? 'now') . ' ' . (($ev['event_time'] ?? '') ?: '00:00'), $z); } catch (Throwable $x) { return null; }
    $start = $start->setTimezone(new DateTimeZone('UTC'));
    $st = trim((string)($ev['event_status'] ?? '')); $s = strtolower($st);
    if (preg_match('~abandon|cancel|postpon|no result~', $s)) $status = 'off';
    elseif (preg_match('~finish|ended|result|\bwon\b~', $s)) $status = 'done';
    elseif (($ev['event_live'] ?? '0') == '1') $status = preg_match('~stump|lunch|tea|break|rain|delay|drinks|dinner|suspend|bad light|interval~', $s) ? 'break' : 'live';
    else $status = 'next';
    $type = trim((string)($ev['event_type'] ?? '')); $lim = limited($type);

    // innings, in the order the scorecard gives them
    $inn = []; $byTeam = [];
    $split = fn(string $k): array => preg_match('~^(.*?)\s+(\d+)\s*INN~i', $k, $m) ? [trim($m[1]), (int)$m[2]] : [trim($k), 1];
    $side = fn(string $t): ?string => strcasecmp($t, $home) === 0 ? 'home' : (strcasecmp($t, $away) === 0 ? 'away' : null);
    $add = function (string $sd, int $n) use (&$inn, &$byTeam, $lim): int {
        if ($lim) $n = 1;
        if (!isset($byTeam[$sd][$n])) { $byTeam[$sd][$n] = count($inn); $inn[] = ['side' => $sd, 'n' => $n, 'r' => null, 'w' => null, 'o' => null, 'dec' => false, 'bat' => [], 'bowl' => [], 'ext' => null, 'fow' => [], 'balls' => []]; }
        return $byTeam[$sd][$n];
    };
    $find = function (string $key) use (&$byTeam, &$inn, $split, $side, $lim): ?int {
        [$t, $n] = $split($key); $sd = $side($t);
        if ($sd === null) return strcasecmp($t, 'live') === 0 && $inn ? count($inn) - 1 : null;
        if (empty($byTeam[$sd])) return null;
        return $byTeam[$sd][$lim ? 1 : $n] ?? end($byTeam[$sd]); // sections number innings by team or by match
    };
    foreach ((array)($ev['scorecard'] ?? []) as $key => $rows) {
        [$t, $n] = $split((string)$key); $sd = $side($t); if ($sd === null || !is_array($rows)) continue;
        $i = $add($sd, $n);
        foreach ($rows as $r) {
            if (!is_array($r)) continue; $name = trim((string)($r['player'] ?? '')); if ($name === '') continue;
            if (stripos((string)($r['type'] ?? ''), 'bowl') !== false) $inn[$i]['bowl'][] = ['n' => $name, 'o' => (string)($r['O'] ?? '0'), 'm' => (int)($r['M'] ?? 0), 'r' => (int)($r['R'] ?? 0), 'w' => (int)($r['W'] ?? 0)];
            else { $how = trim((string)($r['status'] ?? '')); $inn[$i]['bat'][] = ['n' => $name, 'how' => $how, 'in' => $how === '' || (bool)preg_match('~not out|batting~i', $how), 'r' => (int)($r['R'] ?? 0), 'b' => (int)($r['B'] ?? 0), 'f' => (int)($r['4s'] ?? 0), 's' => (int)($r['6s'] ?? 0)]; }
        }
    }
    foreach ((array)($ev['extra'] ?? []) as $key => $x) {
        if (!is_array($x)) continue; if (isset($x[0]) && is_array($x[0])) $x = $x[0];
        [$t, $n] = $split((string)$key); $sd = $side($t); $i = $find((string)$key); if ($i === null) { if ($sd === null) continue; $i = $add($sd, $n); }
        $inn[$i]['ext'] = ['n' => (int)(float)($x['nr'] ?? 0), 't' => trim((string)($x['text'] ?? ''), " ()")];
        if (preg_match('~(\d+)(?:/(\d+))?\s*(?:\(\s*([\d.]+)\s*\))?~', (string)($x['total'] ?? ''), $m)) { $inn[$i]['r'] = (int)$m[1]; if (($m[2] ?? '') !== '') $inn[$i]['w'] = (int)$m[2]; if (($m[3] ?? '') !== '') $inn[$i]['o'] = $m[3]; }
    }
    foreach ((array)($ev['wickets'] ?? []) as $key => $rows) {
        $i = $find((string)$key); if ($i === null || !is_array($rows)) continue;
        foreach ($rows as $r) if (is_array($r)) $inn[$i]['fow'][] = ['o' => trim(str_replace('ov', '', (string)($r['fall'] ?? ''))), 's' => trim((string)($r['score'] ?? '')), 't' => trim(preg_replace('~\s+~', ' ', (string)($r['batsman'] ?? '')))];
        if ($inn[$i]['w'] === null && $inn[$i]['fow']) $inn[$i]['w'] = count($inn[$i]['fow']);
    }
    // headline scores are fresher than the card while a match is on
    foreach (['home', 'away'] as $sd) {
        $fin = parse_score($ev["event_{$sd}_final_result"] ?? null); $svc = parse_score($ev["event_service_$sd"] ?? null);
        $mine = array_values($byTeam[$sd] ?? []);
        if ($svc && $lim) { $fin = $svc; $svc = null; }
        if ($fin) {
            if (!$mine) $mine[] = $add($sd, 1);
            $i = $mine[0]; if ($inn[$i]['r'] === null || $lim) { $inn[$i]['r'] = max((int)$inn[$i]['r'], $fin['r']); } if ($fin['w'] !== null && $fin['r'] >= (int)$inn[$i]['r']) $inn[$i]['w'] = $fin['w']; $inn[$i]['dec'] = $fin['d'];
        }
        if ($svc && ($fin['r'] ?? null) !== $svc['r']) { $i = count($mine) > 1 ? $mine[1] : $add($sd, 2); if ($inn[$i]['r'] === null || $svc['r'] >= $inn[$i]['r']) { $inn[$i]['r'] = $svc['r']; if ($svc['w'] !== null) $inn[$i]['w'] = $svc['w']; } }
    }
    foreach ((array)($ev['comments'] ?? []) as $key => $rows) {
        if (!is_array($rows) || !$rows) continue; $i = $find((string)$key); if ($i === null) continue;
        $rows = array_values(array_filter($rows, 'is_array')); if (!$rows) continue;
        if (balls_of((string)($rows[0]['overs'] ?? '')) > balls_of((string)(end($rows)['overs'] ?? ''))) $rows = array_reverse($rows); // oldest first
        $b = array_map('parse_ball', $rows);
        $inn[$i]['balls'] = strcasecmp((string)$key, 'live') === 0 && count($inn[$i]['balls']) > count($b) ? $inn[$i]['balls'] : $b;
    }
    foreach ($inn as &$x) {
        if ($x['r'] === null) $x['r'] = array_sum(array_column($x['bat'], 'r')) + ($x['ext']['n'] ?? 0);
        if ($x['w'] === null) $x['w'] = count(array_filter($x['bat'], fn($p) => !$p['in'] && !preg_match('~did not bat|absent~i', $p['how'])));
        if ($x['balls']) { $lb = balls_of(end($x['balls'])['o']); if ($lb > balls_of((string)$x['o'])) $x['o'] = overs_of($lb); }
        if ($x['o'] === null && $x['bowl']) $x['o'] = overs_of(array_sum(array_map(fn($p) => balls_of($p['o']), $x['bowl'])));
        $x['o'] = $x['o'] === null ? null : preg_replace('~\.0$~', '', (string)$x['o']);
    }
    unset($x);
    $line = function (string $sd) use ($ev, $lim): array {
        $n = trim((string)$ev["event_{$sd}_team"]); [$nat, $g] = nation($n);
        return ['id' => (string)($ev["{$sd}_team_key"] ?? ''), 'n' => $n, 'c' => $nat, 'g' => $g];
    };
    $xi = []; foreach (['home', 'away'] as $sd) $xi[$sd] = array_values(array_filter(array_map(fn($p) => trim((string)(is_array($p) ? ($p['player'] ?? '') : $p)), (array)($ev['lineups']["{$sd}_team"]['starting_lineups'] ?? []))));
    return ['id' => $id, 'lg' => (string)($ev['league_key'] ?? ''), 'lgn' => trim((string)($ev['league_name'] ?? '')), 'season' => trim((string)($ev['league_season'] ?? '')), 'round' => trim((string)($ev['league_round'] ?? '')),
        'type' => $type, 'lim' => $lim, 'at' => $start->format('Y-m-d\TH:i:s\Z'), 'st' => $status, 'say' => $st, 'info' => trim((string)($ev['event_status_info'] ?? '')),
        'venue' => trim((string)($ev['event_stadium'] ?? '')), 'toss' => trim((string)($ev['event_toss'] ?? '')), 'potm' => trim((string)($ev['event_man_of_match'] ?? '')),
        'home' => $line('home'), 'away' => $line('away'), 'inn' => $inn, 'xi' => $xi];
}
/** The light version for lists. */
function row_of(array $m): array {
    $m['inn'] = array_map(fn($i) => ['side' => $i['side'], 'n' => $i['n'], 'r' => $i['r'], 'w' => $i['w'], 'o' => $i['o'], 'dec' => $i['dec'],
        'last' => array_map(fn($b) => ['o' => $b['o'], 'r' => $b['r'], 'k' => $b['k']], array_slice($i['balls'], -9))], $m['inn']);
    unset($m['xi'], $m['toss'], $m['potm']);
    return $m;
}
