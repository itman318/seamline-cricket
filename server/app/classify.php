<?php
declare(strict_types=1);
/** Known leagues: pattern => [short, category, country, order]. Categories: international, pakistan, league, other */
const KNOWN = [
    '~^pakistan super league|\bpsl\b~i' => ['PSL', 'league', 'Pakistan', 10],
    '~^indian premier league~i' => ['IPL', 'league', 'India', 11],
    '~^women.?s big bash~i' => ['WBBL', 'league', 'Australia', 40],
    '~^(kfc )?big bash~i' => ['BBL', 'league', 'Australia', 12],
    '~^bangladesh premier league~i' => ['BPL', 'league', 'Bangladesh', 13],
    '~^sa20~i' => ['SA20', 'league', 'South Africa', 14],
    '~^the hundred women~i' => ['100W', 'league', 'England', 42],
    '~^the hundred~i' => ['100', 'league', 'England', 15],
    '~^caribbean premier league~i' => ['CPL', 'league', 'West Indies', 16],
    '~^international league t20~i' => ['ILT20', 'league', 'United Arab Emirates', 17],
    '~^major league cricket~i' => ['MLC', 'league', 'United States', 18],
    '~^lanka premier league~i' => ['LPL', 'league', 'Sri Lanka', 19],
    '~^(vitality|t20) blast(?!.*women)~i' => ['T20', 'league', 'England', 20],
    '~^super smash(?!.*women)~i' => ['SS', 'league', 'New Zealand', 21],
    '~^nepal premier league~i' => ['NPL', 'league', 'Nepal', 22],
    '~^women.?s premier league~i' => ['WPL', 'league', 'India', 41],
    '~^abu dhabi t10~i' => ['T10', 'league', 'United Arab Emirates', 23],
    '~^global super league~i' => ['GSL', 'league', 'Guyana', 24],
    '~^shpageeza~i' => ['SCL', 'league', 'Afghanistan', 25],
    '~quaid-e-azam trophy~i' => ['QEA', 'pakistan', 'Pakistan', 30],
    '~^national t20 (cup|gold|silver)(?!.*afghan)~i' => ['NT20', 'pakistan', 'Pakistan', 31],
    '~^president.?s (trophy|cup)~i' => ['PT', 'pakistan', 'Pakistan', 32],
    '~^(pakistan cup|national champions cup|champions (one-day|t20|pentangular)|pakistan (one-day|t20))~i' => ['PK', 'pakistan', 'Pakistan', 33],
];
const NATIONS = ['Afghanistan','Argentina','Australia','Austria','Bahrain','Bangladesh','Belgium','Bermuda','Bhutan','Botswana','Bulgaria','Cambodia','Canada','Cayman Islands','China','Croatia','Cyprus','Czech Republic','Denmark','England','Estonia','Eswatini','Fiji','Finland','France','Gambia','Germany','Ghana','Gibraltar','Greece','Guernsey','Hong Kong','Hungary','India','Indonesia','Iran','Ireland','Isle of Man','Italy','Japan','Jersey','Kenya','Kuwait','Lesotho','Luxembourg','Malawi','Malaysia','Maldives','Mali','Malta','Mexico','Mongolia','Mozambique','Myanmar','Namibia','Nepal','Netherlands','New Zealand','Nigeria','Norway','Oman','Pakistan','Panama','Papua New Guinea','Philippines','Portugal','Qatar','Romania','Rwanda','Samoa','Saudi Arabia','Scotland','Serbia','Sierra Leone','Singapore','South Africa','South Korea','Spain','Sri Lanka','Suriname','Sweden','Switzerland','Tanzania','Thailand','Turkey','Uganda','United Arab Emirates','United States','Uzbekistan','Vanuatu','West Indies','Zambia','Zimbabwe'];
const NATION_ALIASES = ['USA' => 'United States', 'U.S.A.' => 'United States', 'United States of America' => 'United States', 'UAE' => 'United Arab Emirates', 'U.A.E.' => 'United Arab Emirates', 'PNG' => 'Papua New Guinea', 'Windies' => 'West Indies', 'Holland' => 'Netherlands', 'Korea Republic' => 'South Korea', 'Czechia' => 'Czech Republic', 'Swaziland' => 'Eswatini'];

/** "Australia Women U19" => ['Australia', 'u19'] ; a club side => ['', group] */
function nation(string $team): array {
    $g = team_group($team);
    $t = trim(preg_replace('~\b(women|wmn|u-?19s?|under[- ]?19s?|emerging|academy|a|xi|lions|shaheens|men)\b(\s*\'?s\b)?~i', '', $team));
    $t = trim(preg_replace('~\s+~', ' ', $t));
    $t = NATION_ALIASES[$t] ?? $t;
    foreach (NATIONS as $n) if (strcasecmp($n, $t) === 0) return [$n, $g];
    return ['', $g];
}
function team_group(string $t): string {
    if (preg_match('~u-?19|under[- ]?19~i', $t)) return 'u19';
    if (preg_match('~\bwomen|\bwmn|women\'?s~i', $t)) return 'women';
    if (preg_match('~\b(A|Lions|Shaheens|Emerging|Academy|XI)$~', $t)) return 'a';
    return 'men';
}
/** @return array{short:string,cat:string,country:string,sort:int,grp:string} */
function classify(string $league, string $home = '', string $away = ''): array {
    $grp = team_group($league); if ($grp === 'men') { $a = team_group($home); $b = team_group($away); $grp = $a !== 'men' ? $a : $b; }
    foreach (KNOWN as $re => [$s, $c, $n, $o]) if (preg_match($re, $league)) return ['short' => $s, 'cat' => $c, 'country' => $n, 'sort' => $o, 'grp' => $grp];
    [$h] = nation($home); [$a] = nation($away);
    $intl = ($h !== '' && $a !== '') || preg_match('~\btour of\b|\bICC\b|world cup|asia cup|tri-?series|champions trophy~i', $league);
    $short = strtoupper(substr(implode('', array_map(fn($w) => $w[0] ?? '', preg_split('~[^A-Za-z0-9]+~', $league, -1, PREG_SPLIT_NO_EMPTY))), 0, 4)) ?: 'CRI';
    return ['short' => $short, 'cat' => $intl ? 'international' : 'other', 'country' => $h !== '' ? $h : '', 'sort' => $intl ? 100 : 500, 'grp' => $grp];
}
