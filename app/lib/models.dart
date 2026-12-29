import 'dart:math' as math;

int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
String _s(dynamic v) => v == null ? '' : '$v';
List<Map<String, dynamic>> _l(dynamic v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : const [];

/// "17.2" counted in balls.
int ballsOf(String o) {
  final p = o.split('.');
  return (int.tryParse(p[0]) ?? 0) * 6 + (p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0);
}

String oversOf(int b) => b % 6 == 0 ? '${b ~/ 6}' : '${b ~/ 6}.${b % 6}';

class Ball {
  final String o, k, bowler, batter;
  final int r;
  const Ball(this.o, this.r, this.k, this.bowler, this.batter);
  factory Ball.from(Map<String, dynamic> j) => Ball(_s(j['o']), _i(j['r']), _s(j['k']).isEmpty ? 'run' : _s(j['k']), _s(j['bw']), _s(j['bt']));
  bool get legal => k != 'wide' && k != 'noball';
  int get over => int.tryParse(o.split('.').first) ?? 0;

  /// What the chip shows.
  String get chip => switch (k) {
        'wicket' => 'W',
        'wide' => r > 1 ? '${r}wd' : 'wd',
        'noball' => r > 1 ? '${r}nb' : 'nb',
        'bye' => '${r}b',
        'legbye' => '${r}lb',
        _ => '$r',
      };
}

class Bat {
  final String name, how;
  final bool batting;
  final int r, b, f, s;
  const Bat(this.name, this.how, this.batting, this.r, this.b, this.f, this.s);
  factory Bat.from(Map<String, dynamic> j) => Bat(_s(j['n']), _s(j['how']), j['in'] == true, _i(j['r']), _i(j['b']), _i(j['f']), _i(j['s']));
  String get sr => b == 0 ? '0.0' : (r / b * 100).toStringAsFixed(1);
}

class Bowl {
  final String name, o;
  final int m, r, w;
  const Bowl(this.name, this.o, this.m, this.r, this.w);
  factory Bowl.from(Map<String, dynamic> j) => Bowl(_s(j['n']), _s(j['o']), _i(j['m']), _i(j['r']), _i(j['w']));
  String get econ => ballsOf(o) == 0 ? '0.0' : (r / ballsOf(o) * 6).toStringAsFixed(1);
}

class Fall {
  final String over, score, text;
  const Fall(this.over, this.score, this.text);
  factory Fall.from(Map<String, dynamic> j) => Fall(_s(j['o']), _s(j['s']), _s(j['t']));
}

class Innings {
  final bool home;
  final int n, r;
  final int? w;
  final String? o;
  final bool declared;
  final List<Bat> bat;
  final List<Bowl> bowl;
  final int extras;
  final String extrasText;
  final List<Fall> falls;
  final List<Ball> balls;
  const Innings({required this.home, this.n = 1, required this.r, this.w, this.o, this.declared = false, this.bat = const [], this.bowl = const [], this.extras = 0, this.extrasText = '', this.falls = const [], this.balls = const []});
  factory Innings.from(Map<String, dynamic> j) {
    final x = j['ext'] is Map ? (j['ext'] as Map).cast<String, dynamic>() : const <String, dynamic>{};
    final full = _l(j['balls']);
    return Innings(
      home: j['side'] == 'home', n: math.max(1, _i(j['n'])), r: _i(j['r']), w: j['w'] == null ? null : _i(j['w']), o: j['o'] == null ? null : _s(j['o']), declared: j['dec'] == true,
      bat: _l(j['bat']).map(Bat.from).toList(), bowl: _l(j['bowl']).map(Bowl.from).toList(), extras: _i(x['n']), extrasText: _s(x['t']), falls: _l(j['fow']).map(Fall.from).toList(),
      balls: (full.isNotEmpty ? full : _l(j['last'])).map(Ball.from).toList(),
    );
  }
  String get score => w == null || w! >= 10 ? '$r' : '$r/$w${declared ? 'd' : ''}';
  int get legalBalls => ballsOf(o ?? '0');

  /// True when every ball since 0.1 is here, so running totals can be trusted.
  bool get complete => balls.isNotEmpty && balls.first.o == '0.1' && balls.fold(0, (a, b) => a + b.r) == r;
}

class Side {
  final String id, name, country, group;
  const Side(this.id, this.name, this.country, [this.group = 'men']);
  factory Side.from(Map<String, dynamic> j) => Side(_s(j['id']), _s(j['n']), _s(j['c']), _s(j['g']).isEmpty ? 'men' : _s(j['g']));
  String get short => shortOf(name);
}

const _shorts = {
  'Pakistan': 'PAK', 'India': 'IND', 'Australia': 'AUS', 'England': 'ENG', 'New Zealand': 'NZ', 'South Africa': 'SA', 'Sri Lanka': 'SL', 'Bangladesh': 'BAN', 'Afghanistan': 'AFG', 'West Indies': 'WI', 'Ireland': 'IRE', 'Zimbabwe': 'ZIM', 'Netherlands': 'NED', 'United Arab Emirates': 'UAE', 'United States': 'USA', //
  'Lahore Whites': 'LHW', 'Lahore Blues': 'LHB', 'Karachi Whites': 'KHW', 'Karachi Blues': 'KHB', 'Peshawar': 'PSH', 'Islamabad': 'ISB', 'Faisalabad': 'FSD', 'Sialkot': 'SKT', 'Rawalpindi': 'RWP',
};
String shortOf(String name) {
  final hit = _shorts[name];
  if (hit != null) return hit;
  final w = name.split(RegExp(r'[^A-Za-z0-9]+')).where((e) => e.isNotEmpty).toList();
  if (w.isEmpty) return '?';
  if (w.length == 1) return w[0].substring(0, math.min(3, w[0].length)).toUpperCase();
  return w.take(3).map((e) => e[0]).join().toUpperCase();
}

class Match {
  final String id, leagueId, league, leagueShort, category, round, type, status, statusText, info, venue, toss, potm;
  final int limit;
  final DateTime start;
  final Side home, away;
  final List<Innings> innings;
  final List<String> homeXi, awayXi;
  final bool top;
  const Match({required this.id, required this.leagueId, required this.league, this.leagueShort = '', this.category = 'other', this.round = '', this.type = '', required this.status, this.statusText = '', this.info = '', this.venue = '', this.toss = '', this.potm = '', this.limit = 0, required this.start, required this.home, required this.away, this.innings = const [], this.homeXi = const [], this.awayXi = const [], this.top = false});
  factory Match.from(Map<String, dynamic> j) {
    final xi = j['xi'] is Map ? j['xi'] as Map : const {};
    List<String> names(dynamic v) => v is List ? v.map((e) => '$e').toList() : const [];
    return Match(
      id: _s(j['id']), leagueId: _s(j['lg']), league: _s(j['lgn']), leagueShort: _s(j['lgs']), category: _s(j['cat']), round: _s(j['round']), type: _s(j['type']), limit: _i(j['lim']), status: _s(j['st']), statusText: _s(j['say']), info: _s(j['info']),
      venue: _s(j['venue']), toss: _s(j['toss']), potm: _s(j['potm']), start: DateTime.tryParse(_s(j['at'])) ?? DateTime.utc(2000), home: Side.from((j['home'] as Map).cast()), away: Side.from((j['away'] as Map).cast()),
      innings: _l(j['inn']).map(Innings.from).toList(), homeXi: names(xi['home']), awayXi: names(xi['away']), top: j['top'] == true,
    );
  }
  bool get live => status == 'live' || status == 'break';
  bool get done => status == 'done' || status == 'off';
  Innings? get now => innings.isEmpty ? null : innings.last;
  Side sideOf(Innings i) => i.home ? home : away;
  Side bowlingTo(Innings i) => i.home ? away : home;
  Iterable<Innings> of(bool isHome) => innings.where((i) => i.home == isHome);

  /// Limited overs second innings: the target, else null.
  int? get target => limit > 0 && innings.length == 2 ? innings.first.r + 1 : null;
  int? get need => target == null ? null : math.max(0, target! - innings.last.r);
  int? get ballsLeft => target == null ? null : math.max(0, limit * 6 - innings.last.legalBalls);
  double? get currentRate => now == null || now!.legalBalls == 0 ? null : now!.r / now!.legalBalls * 6;
  double? get requiredRate => need == null || ballsLeft! == 0 || need == 0 ? null : need! / ballsLeft! * 6;
  int? get projected => limit > 0 && innings.length == 1 && currentRate != null && now!.legalBalls >= 12 ? (now!.r + currentRate! * (limit * 6 - now!.legalBalls) / 6).round() : null;
  String get title => round.isEmpty ? league : round;
}

class League {
  final String id, name, short, category, group, country, season;
  final int live, next;
  const League(this.id, this.name, this.short, this.category, {this.group = 'men', this.country = '', this.season = '', this.live = 0, this.next = 0});
  factory League.from(Map<String, dynamic> j) => League(_s(j['id']), _s(j['n']), _s(j['s']), _s(j['cat']), group: _s(j['grp']), country: _s(j['c']), season: _s(j['season']), live: _i(j['live']), next: _i(j['next']));
}

class Standing {
  final int place;
  final String team, played, won, lost, drawn, nrr, points, group;
  const Standing(this.place, this.team, this.played, this.won, this.lost, this.drawn, this.points, {this.nrr = '', this.group = ''});
  factory Standing.from(Map<String, dynamic> j) => Standing(_i(j['p']), _s(j['t']), _s(j['m']), _s(j['w']), _s(j['l']), _s(j['d']), _s(j['pts']), nrr: _s(j['nrr']), group: _s(j['g']));
}

class SeasonItem {
  final String name;
  final DateTime from, to;
  const SeasonItem(this.name, this.from, this.to);
}

class AppInfo {
  final String name, notice;
  final int poll, minBuild;
  final bool sample;
  final List<SeasonItem> season;
  const AppInfo({this.name = 'Seamline', this.notice = '', this.poll = 15, this.minBuild = 0, this.sample = true, this.season = const []});
  factory AppInfo.from(Map<String, dynamic> j) => AppInfo(
        name: _s(j['name']).isEmpty ? 'Seamline' : _s(j['name']), notice: _s(j['notice']), poll: _i(j['poll']).clamp(5, 300), minBuild: _i(j['min_build']), sample: j['sample'] == true,
        season: [for (final e in _l(j['season'])) if (DateTime.tryParse(_s(e['from'])) != null && DateTime.tryParse(_s(e['to'])) != null) SeasonItem(_s(e['n']), DateTime.parse(_s(e['from'])), DateTime.parse(_s(e['to'])))],
      );
}
