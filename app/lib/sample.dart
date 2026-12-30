import 'models.dart';
import 'source.dart';

/// Invented matches, so the whole app can be tried with no server. Every player is made up.
class SampleSource implements Source {
  final DateTime Function() clock;
  SampleSource({DateTime Function()? clock}) : clock = clock ?? DateTime.now;

  static const _pools = {
    'Pakistan': 'A. Rehman,H. Qureshi,T. Mirza,F. Baloch,S. Khokhar,U. Chaudhry,B. Gondal,N. Iqbal,Z. Nadeem,W. Zaman,K. Afzaal',
    'Australia': 'T. Walsh,L. Harper,M. Denton,C. Boyd,S. Pryor,J. Carter,R. Mayhew,D. Kerr,N. Voss,B. Lawton,P. Quill',
    'England': 'O. Fenwick,J. Harcourt,T. Ashby,W. Marlow,S. Pell,R. Thorne,G. Holt,L. Cray,E. Dunmore,H. Sayer,C. Rudge',
    'India': 'R. Malhotra,V. Deshmukh,A. Kulkarni,S. Bhatia,K. Nambiar,D. Solanki,P. Sethi,M. Chauhan,Y. Rawat,T. Ghosh,J. Pillai',
  };
  static const _other = 'A. Dale,M. Usman,S. Perera,K. Rao,J. Bright,T. Moyo,R. Karim,L. Stone,H. Aziz,D. Nel,F. Latif,C. Webb,B. Tariq,N. Joshi,G. Khan,E. Frost,Y. Saleem,P. Marsh,O. Jamal,W. Tucker,I. Haq,V. Menon,Z. Anwar,Q. Raza';
  static const leaguesList = [
    League('729', 'Pakistan Super League', 'PSL', 'league', country: 'Pakistan', next: 2), League('730', 'Indian Premier League', 'IPL', 'league', country: 'India', next: 1),
    League('731', 'Big Bash League', 'BBL', 'league', country: 'Australia', live: 1), League('732', 'Bangladesh Premier League', 'BPL', 'league', country: 'Bangladesh', live: 1),
    League('810', 'SA20', 'SA20', 'league', country: 'South Africa', next: 1), League('812', 'The Hundred', '100', 'league', country: 'England'), League('813', 'Caribbean Premier League', 'CPL', 'league', country: 'West Indies'),
    League('811', 'International League T20', 'ILT20', 'league', country: 'United Arab Emirates', next: 1), League('814', 'Major League Cricket', 'MLC', 'league', country: 'United States'), League('815', 'Lanka Premier League', 'LPL', 'league', country: 'Sri Lanka'),
    League('816', 'T20 Blast', 'T20', 'league', country: 'England'), League('817', 'Super Smash', 'SS', 'league', country: 'New Zealand'), League('818', 'Nepal Premier League', 'NPL', 'league', country: 'Nepal'),
    League('819', 'Women’s Premier League', 'WPL', 'league', country: 'India', group: 'women'), League('820', 'Women’s Big Bash League', 'WBBL', 'league', country: 'Australia', group: 'women'), League('821', 'Abu Dhabi T10', 'T10', 'league', country: 'United Arab Emirates'),
    League('14846', 'Quaid-e-Azam Trophy', 'QEA', 'pakistan', country: 'Pakistan', live: 1, next: 1), League('15589', 'National T20 Cup', 'NT20', 'pakistan', country: 'Pakistan', next: 1), League('15590', 'President’s Trophy', 'PT', 'pakistan', country: 'Pakistan'),
  ];

  static int _hash(String s) => s.codeUnits.fold(17, (a, c) => (a * 31 + c) & 0x3fffffff);
  static List<String> names(String team) {
    final p = _pools[team];
    if (p != null) return p.split(',');
    final o = _other.split(','), k = _hash(team) % o.length;
    return [for (var i = 0; i < 11; i++) o[(k + i * 5) % o.length]];
  }

  static List<(Ball, String)> _play(int seed, List<String> bat, List<String> bowl, int overs, [int? target]) {
    var s = seed & 0x7fffffff;
    double rnd() { s = (s * 1103515 + 12345) & 0x7fffffff; return ((s >> 7) % 100003) / 100003; }
    final long = !const [10, 20, 50].contains(overs);
    final t = long ? const [.68, .90, .94, .99] : (overs == 50 ? const [.53, .84, .90, .975] : const [.38, .74, .82, .95]);
    final out = <(Ball, String)>[], bw = bowl.sublist(5);
    var st = 0, ns = 1, next = 2, w = 0, tot = 0;
    for (var o = 0; o < overs; o++) {
      final b = bw[o % bw.length], late = !long && o >= overs * .75 ? .05 : .0;
      var legal = 0;
      while (legal < 6) {
        final x = rnd(), wk = overs > 20 ? .022 : .045;
        var k = 'run', r = 0, how = '';
        if (x < wk + late / 3) {
          k = 'wicket';
          final y = rnd(), f = bowl[(rnd() * 10).floor()];
          how = y < .55 ? (f == b ? 'c & b $b' : 'c $f b $b') : (y < .75 ? 'b $b' : (y < .9 ? 'lbw b $b' : 'run out ($f)'));
        } else if (x < wk + .035) { k = 'wide'; r = 1; }
        else if (x < t[0] - late) r = 0;
        else if (x < t[1] - late) r = 1;
        else if (x < t[2] - late) r = 2;
        else if (x < t[3] - late / 2) r = 4;
        else r = 6;
        if (k != 'wide') legal++;
        out.add((Ball('$o.${legal == 0 ? 1 : legal}', r, k, b, bat[st]), how));
        tot += r;
        if (k == 'wicket') { if (++w >= 10) return out; st = next++; }
        else if (k == 'run' && r.isOdd) (st, ns) = (ns, st);
        if (target != null && tot >= target) return out;
      }
      (st, ns) = (ns, st);
    }
    return out;
  }

  static Innings card(List<(Ball, String)> all, List<String> bat, bool home, {int n = 1, bool keep = true}) {
    final B = <String, List<int>>{bat[0]: [0, 0, 0, 0], bat[1]: [0, 0, 0, 0]}, W = <String, List<int>>{}, how = <String, String>{}, falls = <Fall>[];
    var tot = 0, w = 0, ex = 0, legal = 0;
    for (final (b, h) in all) {
      final p = B.putIfAbsent(b.batter, () => [0, 0, 0, 0]), q = W.putIfAbsent(b.bowler, () => [0, 0, 0]);
      tot += b.r;
      q[1] += b.r;
      if (b.k == 'wide') { ex += b.r; continue; }
      legal++; q[0]++; p[0] += b.r; p[1]++;
      if (b.r == 4) p[2]++;
      if (b.r == 6) p[3]++;
      if (b.k == 'wicket') { w++; how[b.batter] = h; if (!h.startsWith('run')) q[2]++; falls.add(Fall(b.o, '$tot/$w', '${b.batter} ${p[0]}')); if (w < 10) B.putIfAbsent(bat[w + 1], () => [0, 0, 0, 0]); }
    }
    return Innings(home: home, n: n, r: tot, w: w, o: oversOf(legal), bat: [for (final e in B.entries) Bat(e.key, how[e.key] ?? 'not out', !how.containsKey(e.key), e.value[0], e.value[1], e.value[2], e.value[3])],
        bowl: [for (final e in W.entries) Bowl(e.key, oversOf(e.value[0]), 0, e.value[1], e.value[2])], extras: ex, extrasText: 'w $ex', falls: falls, balls: keep ? [for (final (b, _) in all) b] : const []);
  }

  static Side _side(String n) {
    final c = n.replaceAll(' Women', '');
    const nat = {'Pakistan', 'Australia', 'England', 'India', 'New Zealand', 'Sri Lanka', 'West Indies', 'Bangladesh', 'South Africa', 'Afghanistan', 'Ireland', 'Namibia', 'Zimbabwe', 'Nepal', 'Scotland'};
    return Side('${_hash(n) % 90000}', n, nat.contains(c) ? c : '', n.endsWith('Women') ? 'women' : 'men');
  }

  static Match _limited(String id, String lid, String lg, String sh, String cat, String round, String h, String a, String type, int overs, DateTime from, DateTime now, String venue) {
    final seed = _hash('$id${from.millisecondsSinceEpoch ~/ 60000}'), hn = names(h), an = names(a), pace = overs >= 50 ? 34 : 38;
    final one = _play(seed, an, hn, overs), first = one.fold(0, (x, b) => x + b.$1.r), two = _play(seed + 99, hn, an, overs, first + 1);
    final el = now.difference(from).inSeconds ~/ pace, n1 = el.clamp(0, one.length), n2 = (el - one.length - 25).clamp(0, two.length);
    final c1 = card(one.sublist(0, n1), an, false), c2 = card(two.sublist(0, n2), hn, true), need = first + 1 - c2.r;
    final done = el > one.length + 25 && n2 == two.length, brk = n1 == one.length && n2 == 0, soon = now.isBefore(from);
    final info = soon ? '' : done ? (need <= 0 ? '$h won by ${10 - c2.w!} wickets' : (need == 1 ? 'Match tied' : '$a won by ${need - 1} runs')) : (n2 > 0 ? '$h need $need runs' : (brk ? '$h need ${first + 1} runs to win' : '$a chose to bat'));
    return Match(id: id, leagueId: lid, league: lg, leagueShort: sh, category: cat, round: round, type: type, limit: overs, status: soon ? 'next' : (done ? 'done' : (brk ? 'break' : 'live')), statusText: done ? 'Finished' : (brk ? 'Innings break' : 'In progress'), info: info,
        venue: venue, toss: soon ? '' : '$a, elected to bat first', potm: done ? (need <= 0 ? hn[0] : an[0]) : '', start: from.toUtc(), home: _side(h), away: _side(a), innings: [if (n1 > 0) c1, if (n2 > 0) c2], homeXi: hn, awayXi: an, top: id == '9001');
  }

  List<Match> all() {
    final now = clock().toUtc(), secs = now.millisecondsSinceEpoch ~/ 1000, day = DateTime.utc(now.year, now.month, now.day);
    DateTime cyc(int len, int off) => DateTime.fromMillisecondsSinceEpoch((secs - (secs + off) % len) * 1000, isUtc: true);
    Match next(int i, String lid, String lg, String sh, String cat, String round, String h, String a, String type) =>
        Match(id: '${9100 + i}', leagueId: lid, league: lg, leagueShort: sh, category: cat, round: round, type: type, limit: type == 'T20' ? 20 : (type == 'ODI' ? 50 : 0), status: 'next', start: DateTime.fromMillisecondsSinceEpoch((secs - secs % 1800 + 5400 + i * 14400) * 1000, isUtc: true), home: _side(h), away: _side(a), venue: h.replaceAll(' Women', ''));
    Match past(int i, String lid, String lg, String sh, String cat, String round, String h, String a, String type, int o) => _limited('${9200 + i}', lid, lg, sh, cat, round, h, a, type, o, day.subtract(Duration(seconds: (i + 1) * 50400)), now, h);
    final hn = names('Lahore Whites'), an = names('Karachi Blues'), q1 = _play(411, hn, an, 96), q2 = _play(577, an, hn, 88), q3 = _play(902, hn, an, 38);
    final f1 = card(q1, hn, true, keep: false), f2 = card(q2, an, false, keep: false), f3 = card(q3, hn, true, n: 2), lead = f1.r + f3.r - f2.r;
    return [
      _limited('9001', '801', 'Australia tour of Pakistan', 'INT', 'international', '2nd T20I', 'Pakistan', 'Australia', 'T20', 20, cyc(11400, 2600), now, 'Lahore'),
      _limited('9002', '802', 'India tour of England', 'INT', 'international', '3rd ODI', 'England', 'India', 'ODI', 50, cyc(22800, 15000), now, 'Leeds'),
      _limited('9003', '731', 'Big Bash League', 'BBL', 'league', '', 'Sydney', 'Perth', 'T20', 20, cyc(11400, 7600), now, 'Sydney'),
      _limited('9004', '732', 'Bangladesh Premier League', 'BPL', 'league', '', 'Dhaka', 'Sylhet', 'T20', 20, cyc(11400, 5200), now, 'Dhaka'),
      Match(id: '9005', leagueId: '14846', league: 'Quaid-e-Azam Trophy', leagueShort: 'QEA', category: 'pakistan', type: 'First-class', status: 'break', statusText: 'Stumps', info: 'Day 3, ${lead >= 0 ? 'Lahore Whites lead by $lead runs' : 'Lahore Whites trail by ${-lead} runs'}', venue: 'Lahore', toss: 'Lahore Whites, elected to bat first', start: day.subtract(const Duration(hours: 43)), home: _side('Lahore Whites'), away: _side('Karachi Blues'), innings: [f1, f2, f3], homeXi: hn, awayXi: an),
      next(0, '729', 'Pakistan Super League', 'PSL', 'league', '', 'Lahore', 'Karachi', 'T20'), next(1, '730', 'Indian Premier League', 'IPL', 'league', '', 'Mumbai', 'Chennai', 'T20'), next(2, '810', 'SA20', 'SA20', 'league', '', 'Durban', 'Cape Town', 'T20'),
      next(3, '803', 'Sri Lanka tour of New Zealand', 'INT', 'international', '1st Test', 'New Zealand', 'Sri Lanka', 'Test'), next(4, '15589', 'National T20 Cup', 'NT20', 'pakistan', '', 'Islamabad', 'Faisalabad', 'T20'), next(5, '14846', 'Quaid-e-Azam Trophy', 'QEA', 'pakistan', '', 'Peshawar', 'Sialkot', 'First-class'),
      next(6, '804', 'Bangladesh tour of West Indies', 'INT', 'international', '1st T20I', 'West Indies', 'Bangladesh', 'T20'), next(7, '805', 'South Africa Women tour of Pakistan', 'INT', 'international', '1st ODI', 'Pakistan Women', 'South Africa Women', 'ODI'), next(8, '806', 'Ireland tour of Afghanistan', 'INT', 'international', '2nd ODI', 'Afghanistan', 'Ireland', 'ODI'),
      next(9, '811', 'International League T20', 'ILT20', 'league', '', 'Dubai', 'Sharjah', 'T20'), next(10, '729', 'Pakistan Super League', 'PSL', 'league', '', 'Peshawar', 'Multan', 'T20'), next(11, '807', 'Zimbabwe tour of Namibia', 'INT', 'international', '1st T20I', 'Namibia', 'Zimbabwe', 'T20'),
      past(0, '729', 'Pakistan Super League', 'PSL', 'league', '', 'Karachi', 'Quetta', 'T20', 20), past(1, '801', 'Australia tour of Pakistan', 'INT', 'international', '1st T20I', 'Pakistan', 'Australia', 'T20', 20), past(2, '730', 'Indian Premier League', 'IPL', 'league', '', 'Delhi', 'Kolkata', 'T20', 20),
      past(3, '15589', 'National T20 Cup', 'NT20', 'pakistan', '', 'Peshawar', 'Multan', 'T20', 20), past(4, '802', 'India tour of England', 'INT', 'international', '2nd ODI', 'England', 'India', 'ODI', 50), past(5, '731', 'Big Bash League', 'BBL', 'league', '', 'Hobart', 'Brisbane', 'T20', 20),
    ];
  }

  @override
  Future<AppInfo> info() async => const AppInfo(poll: 5);
  @override
  Future<List<Match>> matches({String when = 'live', String cat = '', String league = '', String team = '', String group = '', String search = '', List<String> ids = const []}) async {
    final s = search.toLowerCase();
    var l = all().where((m) =>
        (when == 'all' || when == 'ids' || (when == 'live' ? m.live : (when == 'next' ? m.status == 'next' : m.done))) && (when != 'ids' || ids.contains(m.id)) && (cat.isEmpty || m.category == cat) && (league.isEmpty || m.leagueId == league) &&
        (team.isEmpty || m.home.name.startsWith(team) || m.away.name.startsWith(team)) && (group.isEmpty || m.home.group == group) && (s.isEmpty || '${m.home.name} ${m.away.name} ${m.league}'.toLowerCase().contains(s))).toList();
    if (when == 'next') l.sort((a, b) => a.start.compareTo(b.start));
    if (when == 'done') l.sort((a, b) => b.start.compareTo(a.start));
    return l;
  }
  @override
  Future<Match?> match(String id) async => all().where((m) => m.id == id).firstOrNull;
  @override
  Future<List<League>> leagues() async => leaguesList;
  @override
  Future<List<Standing>> standings(String id) async => switch (id) {
        '14846' => _table('Lahore Whites,5,3,0,2,78;Karachi Blues,5,3,1,1,71;Peshawar,5,2,1,2,60;Sialkot,5,2,2,1,55;Islamabad,5,2,2,1,52;Multan,5,1,2,2,38;Faisalabad,5,0,2,3,24;Abbottabad,5,0,3,2,19'),
        '729' => _table('Lahore,6,5,1,0,10;Karachi,6,4,2,0,8;Peshawar,6,3,3,0,6;Multan,6,3,3,0,6;Quetta,6,2,4,0,4;Islamabad,6,1,5,0,2'),
        '731' => _table('Perth,7,5,2,0,10;Sydney,7,4,3,0,8;Hobart,7,3,4,0,6;Brisbane,7,2,5,0,4'),
        _ => const [],
      };
  static List<Standing> _table(String s) {
    final rows = s.split(';');
    return [for (var i = 0; i < rows.length; i++) () { final c = rows[i].split(','); return Standing(i + 1, c[0], c[1], c[2], c[3], c[4], c[5]); }()];
  }
}
