<?php
declare(strict_types=1);
/** Fetches from the provider and keeps our own copy. The app only ever reads our copy, so more users never means more provider requests. */
final class ProviderError extends RuntimeException {}
function used_today(): int { return (int)q('SELECT n FROM usage_days WHERE day=UTC_DATE()')->fetchColumn(); }
function provider(string $method, array $p = []): array {
    if (setting('mode') === 'sample') {
        if ($method === 'get_standings') return ['total' => Sample::standings((string)$p['league_key'])];
        $all = Sample::events(time());
        return $method === 'get_livescore' ? array_values(array_filter($all, fn($e) => $e['event_live'] === '1')) : $all;
    }
    $key = setting('api_key'); if ($key === '') throw new ProviderError('API key abhi nahi dali gayi.');
    if (used_today() >= (int)setting('daily_limit')) throw new ProviderError('Aaj ki requests ki had poori ho gayi.');
    $c = curl_init('https://apiv2.api-cricket.com/cricket/?' . http_build_query(['method' => $method, 'APIkey' => $key] + $p));
    curl_setopt_array($c, [CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 25, CURLOPT_CONNECTTIMEOUT => 6, CURLOPT_ENCODING => '', CURLOPT_FOLLOWLOCATION => false]);
    $b = curl_exec($c); $code = (int)curl_getinfo($c, CURLINFO_RESPONSE_CODE); $err = curl_errno($c); curl_close($c);
    $j = $b === false ? null : json_decode((string)$b, true); $bad = $err || $code !== 200 || !is_array($j);
    q('INSERT INTO usage_days (day,n,bad) VALUES (UTC_DATE(),1,?) ON DUPLICATE KEY UPDATE n=n+1, bad=bad+VALUES(bad)', [$bad ? 1 : 0]);
    if ($bad) throw new ProviderError($err ? "Data server se rabta nahi hua (curl $err)." : "Data server ne ghalat jawab diya (HTTP $code)."); // never echo the address: it holds the key
    if (array_key_exists('success', $j) && !$j['success']) throw new ProviderError('Data server ne request mana kar di. API key aur plan dekhein.');
    $r = $j['result'] ?? (array_is_list($j) ? $j : []);
    return is_array($r) ? $r : [];
}
function store_events(array $events, bool $live): int {
    $tz = setting('mode') === 'sample' ? 'UTC' : setting('data_tz'); $n = 0; $seen = [];
    foreach ($events as $ev) {
        if (!is_array($ev)) continue;
        try { $m = normalize($ev, $tz); } catch (Throwable $x) { error_log('event ' . ($ev['event_key'] ?? '?') . ': ' . $x->getMessage()); continue; }
        if (!$m || $m['lg'] === '') continue;
        if (!isset($seen[$m['lg']])) {
            $seen[$m['lg']] = 1; $c = classify($m['lgn'], $m['home']['n'], $m['away']['n']);
            q('INSERT INTO leagues (id,name,season,short,cat,grp,country,sort) VALUES (?,?,?,?,?,?,?,?) ON DUPLICATE KEY UPDATE season=VALUES(season), name=IF(edited,name,VALUES(name)), cat=IF(edited,cat,VALUES(cat)), short=IF(edited,short,VALUES(short)), sort=IF(edited,sort,VALUES(sort)), grp=VALUES(grp)', [$m['lg'], mb_substr($m['lgn'], 0, 190), mb_substr($m['season'], 0, 20), $c['short'], $c['cat'], $c['grp'], $c['country'], $c['sort']]);
        }
        $row = json_encode(row_of($m), JSON_UNESCAPED_UNICODE | JSON_INVALID_UTF8_SUBSTITUTE); $full = json_encode($m, JSON_UNESCAPED_UNICODE | JSON_INVALID_UTF8_SUBSTITUTE);
        // a fixtures answer must not blank a card that the live feed already filled
        $keep = $live ? '0' : "(status IN ('live','break') AND VALUES(status)='next')";
        q("INSERT INTO matches (id,league_id,status,start_at,home,away,row_json,full_json,updated) VALUES (?,?,?,?,?,?,?,?,?) ON DUPLICATE KEY UPDATE row_json=IF($keep,row_json,VALUES(row_json)), full_json=IF($keep,full_json,VALUES(full_json)), league_id=VALUES(league_id), start_at=VALUES(start_at), home=VALUES(home), away=VALUES(away), updated=VALUES(updated), status=IF($keep,status,VALUES(status))",
            [$m['id'], $m['lg'], $m['st'], str_replace(['T', 'Z'], [' ', ''], $m['at']), mb_substr($m['home']['n'], 0, 120), mb_substr($m['away']['n'], 0, 120), $row, $full, time()]);
        $n++;
    }
    return $n;
}
function sync_live(): void {
    $ev = provider('get_livescore'); store_events($ev, true); save('last_live', (string)time()); save('last_ok', (string)time());
    // a match that left the live list has ended or paused: ask for its last state once
    $ids = array_map(fn($e) => (string)($e['event_key'] ?? ''), $ev); $gone = q("SELECT id, DATE(start_at) d FROM matches WHERE status IN ('live','break') AND updated < ? LIMIT 5", [time() - 90])->fetchAll();
    foreach ($gone as $g) if (!in_array($g['id'], $ids, true)) {
        $r = array_values(array_filter(provider('get_events', ['date_start' => gmdate('Y-m-d', strtotime($g['d']) - 86400), 'date_stop' => gmdate('Y-m-d', time() + 86400), 'event_key' => $g['id']]), fn($e) => is_array($e) && (string)($e['event_key'] ?? '') === $g['id']));
        if ($r) store_events($r, true); else q("UPDATE matches SET updated=? WHERE id=?", [time() + 900, $g['id']]);
    }
}
function sync_fixtures(): void {
    store_events(provider('get_events', ['date_start' => gmdate('Y-m-d', time() - 2 * 86400), 'date_stop' => gmdate('Y-m-d', time() + 8 * 86400)]), false);
    foreach (q("SELECT DISTINCT l.id FROM leagues l JOIN matches m ON m.league_id=l.id WHERE l.enabled=1 AND l.cat IN ('league','pakistan') AND m.start_at BETWEEN UTC_TIMESTAMP() - INTERVAL 3 DAY AND UTC_TIMESTAMP() + INTERVAL 3 DAY ORDER BY l.sort LIMIT 14")->fetchAll() as $l) {
        try { $s = provider('get_standings', ['league_key' => $l['id']]); } catch (ProviderError $x) { continue; }
        $rows = array_map(fn($r) => ['p' => (int)($r['standing_place'] ?? 0), 't' => (string)($r['standing_team'] ?? ''), 'm' => (string)($r['standing_MP'] ?? ''), 'w' => (string)($r['standing_W'] ?? ''), 'l' => (string)($r['standing_L'] ?? ''), 'd' => (string)($r['standing_NR'] ?? ''), 'nrr' => (string)($r['standing_NRR'] ?? ''), 'pts' => (string)($r['standing_Pts'] ?? ''), 'g' => (string)($r['league_round'] ?? '')], array_values(array_filter((array)($s['total'] ?? []), 'is_array')));
        if ($rows) q('INSERT INTO standings (league_id,data,updated) VALUES (?,?,?) ON DUPLICATE KEY UPDATE data=VALUES(data), updated=VALUES(updated)', [$l['id'], json_encode($rows, JSON_UNESCAPED_UNICODE), time()]);
    }
    q("DELETE FROM matches WHERE start_at < UTC_TIMESTAMP() - INTERVAL 120 DAY");
    save('last_fixtures', (string)time());
}
/** Seconds between live reads: slower when nothing is on, and stretched when the day's allowance would run out. */
function live_gap(): int {
    $g = max(5, (int)setting('poll')); if (setting('mode') === 'sample') return $g;
    $on = (int)q("SELECT COUNT(*) FROM matches WHERE status='live' OR (status='next' AND start_at < UTC_TIMESTAMP() + INTERVAL 10 MINUTE AND start_at > UTC_TIMESTAMP() - INTERVAL 12 HOUR)")->fetchColumn();
    if (!$on) $g = max($g, 120);
    $left = max(1, (int)setting('daily_limit') - used_today() - 150); return max($g, (int)ceil((86400 - time() % 86400) / $left));
}
/** Runs whatever is due. Only one runner at a time. */
function sync_due(): bool {
    $f = fopen(ROOT . '/storage/sync.lock', 'c'); if (!$f || !flock($f, LOCK_EX | LOCK_NB)) return false;
    $did = false; setting('mode', true);
    try {
        if (time() - (int)setting('last_fixtures') > (setting('mode') === 'sample' ? 300 : 3600)) { save('last_fixtures', (string)(time() - 3300)); sync_fixtures(); $did = true; }
        if (time() - (int)setting('last_live') >= live_gap()) { save('last_live', (string)time()); sync_live(); $did = true; }
        if ($did && setting('last_error') !== '') save('last_error', '');
    } catch (Throwable $x) { save('last_error', gmdate('Y-m-d H:i') . ' UTC: ' . ($x instanceof ProviderError ? $x->getMessage() : 'Andaruni ghalti, error.log dekhein.')); if (!$x instanceof ProviderError) error_log((string)$x); }
    finally { flock($f, LOCK_UN); fclose($f); }
    return $did;
}
