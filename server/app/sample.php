<?php
declare(strict_types=1);
/** Invented matches in the data provider's own shape, so the whole path can be tried without a key. Every player is made up. */
final class Sample {
    private int $s;
    const POOL = ['Pakistan' => 'A. Rehman,H. Qureshi,T. Mirza,F. Baloch,S. Khokhar,U. Chaudhry,B. Gondal,N. Iqbal,Z. Nadeem,W. Zaman,K. Afzaal', 'Australia' => 'T. Walsh,L. Harper,M. Denton,C. Boyd,S. Pryor,J. Carter,R. Mayhew,D. Kerr,N. Voss,B. Lawton,P. Quill',
        'England' => 'O. Fenwick,J. Harcourt,T. Ashby,W. Marlow,S. Pell,R. Thorne,G. Holt,L. Cray,E. Dunmore,H. Sayer,C. Rudge', 'India' => 'R. Malhotra,V. Deshmukh,A. Kulkarni,S. Bhatia,K. Nambiar,D. Solanki,P. Sethi,M. Chauhan,Y. Rawat,T. Ghosh,J. Pillai'];
    const OTHER = 'A. Dale,M. Usman,S. Perera,K. Rao,J. Bright,T. Moyo,R. Karim,L. Stone,H. Aziz,D. Nel,F. Latif,C. Webb,B. Tariq,N. Joshi,G. Khan,E. Frost,Y. Saleem,P. Marsh,O. Jamal,W. Tucker,I. Haq,V. Menon,Z. Anwar,Q. Raza';
    function __construct(int $seed) { $this->s = $seed & 0x7fffffff ?: 7; }
    private function rnd(): float { $this->s = (int)(($this->s * 1103515245 + 12345) & 0x7fffffff); return $this->s / 0x7fffffff; }
    static function names(string $team): array {
        if (isset(self::POOL[$team])) return explode(',', self::POOL[$team]);
        $o = explode(',', self::OTHER); $k = crc32($team) % count($o); $r = []; for ($i = 0; $i < 11; $i++) $r[] = $o[($k + $i * 5) % count($o)]; return $r;
    }
    /** ball list for one innings; stops at $target if given */
    function innings(array $bat, array $bowl, int $overs, ?int $target = null): array {
        $balls = []; $st = 0; $ns = 1; $next = 2; $w = 0; $tot = 0; $bw = array_slice($bowl, 5); $long = !in_array($overs, [10, 20, 50], true); $t = $long ? [.68, .90, .94, .99] : ($overs === 50 ? [.53, .84, .90, .975] : [.38, .74, .82, .95]);
        for ($o = 0; $o < $overs; $o++) {
            $b = $bw[$o % count($bw)]; $legal = 0;
            while ($legal < 6) {
                $x = $this->rnd(); $late = !$long && $o >= $overs * .75 ? .05 : 0; $wk = $overs > 20 ? .022 : .045; $k = 'run'; $r = 0; $how = '';
                if ($x < $wk + $late / 3) { $k = 'wicket'; $y = $this->rnd(); $f = $bowl[(int)($this->rnd() * 10)]; $how = $y < .55 ? "c $f b $b" : ($y < .75 ? "b $b" : ($y < .9 ? "lbw b $b" : "run out ($f)")); }
                elseif ($x < $wk + .035) { $k = 'wide'; $r = 1; }
                elseif ($x < $t[0] - $late) $r = 0; elseif ($x < $t[1] - $late) $r = 1; elseif ($x < $t[2] - $late) $r = 2; elseif ($x < $t[3] - $late / 2) $r = 4; else $r = 6;
                if ($k !== 'wide') $legal++;
                $balls[] = ['over' => $o, 'ball' => max(1, $legal), 'k' => $k, 'r' => $r, 'bt' => $bat[$st], 'bw' => $b, 'how' => $how]; $tot += $r;
                if ($k === 'wicket') { $w++; if ($w >= 10) return $balls; $st = $next++; }
                elseif ($k === 'run' && $r % 2) [$st, $ns] = [$ns, $st];
                if ($target !== null && $tot >= $target) return $balls;
            }
            [$st, $ns] = [$ns, $st];
        }
        return $balls;
    }
    static function text(array $b): array {
        $t = match (true) { $b['k'] === 'wicket' => 'OUT', $b['k'] === 'wide' => 'wide', $b['r'] === 0 => 'no run', $b['r'] === 1 => '1 run', $b['r'] === 4 => 'FOUR', $b['r'] === 6 => 'SIX', default => $b['r'] . ' runs' };
        return ['post' => "{$b['bw']} to {$b['bt']}, $t", 'runs' => $b['k'] === 'wicket' ? 'W' : ($b['k'] === 'wide' ? 'wd' : (string)$b['r'])];
    }
    static function card(array $balls, array $bat): array {
        $B = $W = []; $tot = $w = $ex = $leg = 0; $fow = []; $com = []; $over = []; $B[$bat[0]] = $B[$bat[1]] = ['r' => 0, 'b' => 0, 'f' => 0, 's' => 0, 'how' => 'not out'];
        foreach ($balls as $b) {
            $B[$b['bt']] ??= ['r' => 0, 'b' => 0, 'f' => 0, 's' => 0, 'how' => 'not out']; $W[$b['bw']] ??= ['b' => 0, 'r' => 0, 'w' => 0, 'm' => 0];
            $tot += $b['r'];
            if ($b['k'] === 'wide') { $ex++; $W[$b['bw']]['r']++; } else { $leg++; $W[$b['bw']]['b']++; $W[$b['bw']]['r'] += $b['r']; $p = &$B[$b['bt']]; $p['b']++; $p['r'] += $b['r']; if ($b['r'] === 4) $p['f']++; if ($b['r'] === 6) $p['s']++;
                if ($b['k'] === 'wicket') { $w++; $p['how'] = $b['how']; if (!str_starts_with($b['how'], 'run')) $W[$b['bw']]['w']++; $fow[] = ['fall' => "{$b['over']}.{$b['ball']} ov", 'balwer' => $b['bw'], 'batsman' => "{$b['bt']} {$p['r']}", 'score' => "$tot/$w"]; } unset($p); if ($b['k'] === 'wicket' && $w < 10) $B[$bat[$w + 1]] ??= ['r' => 0, 'b' => 0, 'f' => 0, 's' => 0, 'how' => 'not out']; }
            $com[] = ['balls' => (string)$b['ball'], 'overs' => "{$b['over']}.{$b['ball']}", 'ended' => 'No'] + self::text($b);
        }
        $rows = [];
        foreach ($B as $n => $p) $rows[] = ['player' => $n, 'type' => 'Batsman', 'status' => $p['how'], 'R' => (string)$p['r'], 'B' => (string)$p['b'], '4s' => (string)$p['f'], '6s' => (string)$p['s'], 'SR' => $p['b'] ? number_format($p['r'] / $p['b'] * 100, 2) : '0.00', 'O' => null, 'M' => null, 'W' => null, 'ER' => null];
        foreach ($W as $n => $p) $rows[] = ['player' => $n, 'type' => 'Bowler', 'status' => '', 'R' => (string)$p['r'], 'B' => null, '4s' => null, '6s' => null, 'SR' => null, 'O' => overs_of($p['b']), 'M' => (string)$p['m'], 'W' => (string)$p['w'], 'ER' => $p['b'] ? number_format($p['r'] / $p['b'] * 6, 2) : '0'];
        return ['score' => "$tot/$w", 'runs' => $tot, 'w' => $w, 'balls' => $leg, 'rows' => $rows, 'fow' => $fow, 'com' => array_reverse($com), 'extra' => ['nr' => "$ex.00", 'text' => "(w $ex)", 'total' => "$tot ( " . overs_of($leg) . ' )']];
    }
    /** One limited-overs match as it stands at $now. $from is its first ball. */
    static function limited(string $id, array $lg, string $h, string $a, string $type, int $overs, int $from, int $now, string $venue): array {
        $g = new self(crc32("$id-$from")); $hn = self::names($h); $an = self::names($a); $pace = $overs >= 50 ? 34 : 38;
        $one = $g->innings($an, $hn, $overs); $c1 = self::card($one, $an); $two = $g->innings($hn, $an, $overs, $c1['runs'] + 1);
        $el = max(0, intdiv($now - $from, $pace)); $gap = 25; $n1 = min(count($one), $el); $n2 = max(0, min(count($two), $el - count($one) - $gap));
        $c1 = self::card(array_slice($one, 0, $n1), $an); $c2 = self::card(array_slice($two, 0, $n2), $hn); $need = $c1['runs'] + 1 - $c2['runs']; $left = $overs * 6 - $c2['balls'];
        $upcoming = $now < $from; $done = $n2 >= count($two) && $n1 >= count($one) && $el > count($one) + $gap; $brk = $n1 >= count($one) && $n2 === 0;
        $info = $upcoming ? '' : ($done ? ($need <= 0 ? "$h won by " . (10 - $c2['w']) . ' wickets' : ($need === 1 ? 'Match tied' : "$a won by " . ($need - 1) . ' runs')) : ($n2 ? "$h need $need runs in $left balls" : ($brk ? "$h need " . ($c1['runs'] + 1) . ' runs to win' : "$a chose to bat")));
        $ev = self::shell($id, $lg, $h, $a, $type, $from, $venue) + ['event_status' => $upcoming ? '' : ($done ? 'Finished' : ($brk ? 'Innings Break' : 'In Progress')), 'event_status_info' => $info, 'event_live' => $upcoming || $done ? '0' : '1',
            'event_home_final_result' => $n2 ? $c2['score'] : '', 'event_away_final_result' => $n1 ? $c1['score'] : '', 'event_toss' => $upcoming ? '' : "$a, elected to bat first", 'event_man_of_match' => $done ? ($need <= 0 ? $hn[0] : $an[0]) : '',
            'scorecard' => [], 'comments' => [], 'wickets' => [], 'extra' => []];
        $ev['lineups'] = $upcoming ? [] : ['home_team' => ['starting_lineups' => array_map(fn($p) => ['player' => $p], $hn)], 'away_team' => ['starting_lineups' => array_map(fn($p) => ['player' => $p], $an)]];
        foreach ([[$n1, $c1, $a], [$n2, $c2, $h]] as [$n, $c, $t]) if ($n) { $k = "$t 1 INN"; $ev['scorecard'][$k] = $c['rows']; $ev['wickets'][$k] = $c['fow']; $ev['extra'][$k] = $c['extra']; $ev['comments'][$k] = $c['com']; }
        return $ev;
    }
    static function shell(string $id, array $lg, string $h, string $a, string $type, int $from, string $venue): array {
        return ['event_key' => $id, 'event_date_start' => gmdate('Y-m-d', $from), 'event_date_stop' => gmdate('Y-m-d', $from), 'event_time' => gmdate('H:i', $from), 'event_home_team' => $h, 'home_team_key' => (string)(crc32($h) % 90000), 'event_away_team' => $a, 'away_team_key' => (string)(crc32($a) % 90000),
            'event_service_home' => '', 'event_service_away' => '', 'league_key' => $lg[0], 'league_name' => $lg[1], 'league_round' => $lg[2] ?? '', 'league_season' => '2026/27', 'event_type' => $type, 'event_stadium' => $venue];
    }
    static function firstClass(string $id, array $lg, string $h, string $a, int $from, string $venue): array {
        $g = new self(crc32($id)); $hn = self::names($h); $an = self::names($a);
        $c1 = self::card($g->innings($hn, $an, 96), $hn); $c2 = self::card($g->innings($an, $hn, 88), $an); $c3 = self::card($g->innings($hn, $an, 38), $hn); $lead = $c1['runs'] + $c3['runs'] - $c2['runs'];
        $ev = self::shell($id, $lg, $h, $a, 'First-class', $from, $venue) + ['event_status' => 'Stumps', 'event_status_info' => 'Day 3 - ' . ($lead >= 0 ? "$h lead by $lead runs" : "$h trail by " . -$lead . ' runs'), 'event_live' => '1', 'event_home_final_result' => (string)$c1['runs'], 'event_away_final_result' => (string)$c2['runs'], 'event_service_home' => $c3['score'], 'event_toss' => "$h, elected to bat first", 'event_man_of_match' => '', 'lineups' => []];
        $ev['event_service_away'] = '';
        foreach ([["$h 1 INN", $c1], ["$a 1 INN", $c2], ["$h 2 INN", $c3]] as [$k, $c]) { $ev['scorecard'][$k] = $c['rows']; $ev['wickets'][$k] = $c['fow']; $ev['extra'][$k] = $c['extra']; }
        $ev['comments'] = ['Live' => array_slice($c3['com'], 0, 60)];
        return $ev;
    }
    /** Everything for a moment in time. Live matches restart on a cycle, so there is always something on. */
    static function events(int $now): array {
        $day = intdiv($now, 86400) * 86400; $cyc = fn(int $len, int $off) => $now - (($now + $off) % $len);
        $E = []; $psl = ['729', 'Pakistan Super League']; $ipl = ['730', 'Indian Premier League']; $bbl = ['731', 'Big Bash League']; $bpl = ['732', 'Bangladesh Premier League'];
        $E[] = self::limited('9001', ['801', 'Australia tour of Pakistan', '2nd T20I'], 'Pakistan', 'Australia', 'T20', 20, $cyc(11400, 2600), $now, 'Lahore');
        $E[] = self::limited('9002', ['802', 'India tour of England', '3rd ODI'], 'England', 'India', 'ODI', 50, $cyc(22800, 15000), $now, 'Leeds');
        $E[] = self::limited('9003', $bbl, 'Sydney', 'Perth', 'T20', 20, $cyc(11400, 7600), $now, 'Sydney');
        $E[] = self::limited('9004', $bpl, 'Dhaka', 'Sylhet', 'T20', 20, $cyc(11400, 5200), $now, 'Dhaka');
        $E[] = self::firstClass('9005', ['14846', 'Quaid-e-Azam Trophy Gold'], 'Lahore Whites', 'Karachi Blues', $day - 2 * 86400 + 5 * 3600, 'Lahore');
        $next = [[$psl, 'Lahore', 'Karachi', 'T20'], [$ipl, 'Mumbai', 'Chennai', 'T20'], [['810', 'SA20'], 'Durban', 'Cape Town', 'T20'], [['803', 'Sri Lanka tour of New Zealand', '1st Test'], 'New Zealand', 'Sri Lanka', 'Test'], [['15589', 'National T20 Cup'], 'Islamabad', 'Faisalabad', 'T20'], [['14846', 'Quaid-e-Azam Trophy Gold'], 'Peshawar', 'Sialkot', 'First-class'],
            [['804', 'Bangladesh tour of West Indies', '1st T20I'], 'West Indies', 'Bangladesh', 'T20'], [['805', 'South Africa Women tour of Pakistan', '1st ODI'], 'Pakistan Women', 'South Africa Women', 'ODI'], [['806', 'Afghanistan v Ireland Series', '2nd ODI'], 'Afghanistan', 'Ireland', 'ODI'], [['811', 'International League T20'], 'Dubai', 'Sharjah', 'T20'], [$psl, 'Peshawar', 'Multan', 'T20'], [['807', 'Zimbabwe tour of Namibia', '1st T20I'], 'Namibia', 'Zimbabwe', 'T20']];
        foreach ($next as $i => [$l, $h, $a, $t]) $E[] = self::shell((string)(9100 + $i), $l, $h, $a, $t, $now - $now % 1800 + 5400 + $i * 14400, $h) + ['event_status' => '', 'event_status_info' => '', 'event_live' => '0'];
        $past = [[$psl, 'Karachi', 'Quetta', 'T20', 20], [['801', 'Australia tour of Pakistan', '1st T20I'], 'Pakistan', 'Australia', 'T20', 20], [$ipl, 'Delhi', 'Kolkata', 'T20', 20], [['15589', 'National T20 Cup'], 'Peshawar', 'Multan', 'T20', 20], [['802', 'India tour of England', '2nd ODI'], 'England', 'India', 'ODI', 50], [$bbl, 'Hobart', 'Brisbane', 'T20', 20], [['808', 'Nepal Tri-Series', '4th T20I'], 'Nepal', 'Scotland', 'T20', 20]];
        foreach ($past as $i => [$l, $h, $a, $t, $o]) $E[] = self::limited((string)(9200 + $i), $l, $h, $a, $t, $o, $day - ($i + 1) * 50400, $now, $h);
        return $E;
    }
    static function standings(string $lg): array {
        $T = ['14846' => ['Lahore Whites,5,3,0,2,78', 'Karachi Blues,5,3,1,1,71', 'Peshawar,5,2,1,2,60', 'Sialkot,5,2,2,1,55', 'Islamabad,5,2,2,1,52', 'Multan,5,1,2,2,38', 'Faisalabad,5,0,2,3,24', 'Abbottabad,5,0,3,2,19'], '729' => ['Lahore,6,5,1,0,10', 'Karachi,6,4,2,0,8', 'Peshawar,6,3,3,0,6', 'Multan,6,3,3,0,6', 'Quetta,6,2,4,0,4', 'Islamabad,6,1,5,0,2'], '731' => ['Perth,7,5,2,0,10', 'Sydney,7,4,3,0,8', 'Hobart,7,3,4,0,6', 'Brisbane,7,2,5,0,4']][$lg] ?? [];
        return array_map(function ($r, $i) { [$t, $p, $w, $l, $d, $pt] = explode(',', $r); return ['standing_place' => (string)($i + 1), 'standing_team' => $t, 'standing_MP' => $p, 'standing_W' => $w, 'standing_L' => $l, 'standing_NR' => $d, 'standing_NRR' => '', 'standing_Pts' => $pt]; }, $T, array_keys($T));
    }
}
