import 'models.dart';

enum Lang { ur, en }

/// One line of commentary, written only from what the data says: who bowled, who batted, what came of it.
/// It never describes a shot or where the ball went, because the data does not carry that.
class Line {
  final Ball ball;
  final String head, text;
  final String? extra;
  const Line(this.ball, this.head, this.text, [this.extra]);
}

class OverEnd {
  final int over, runs, wickets;
  final String score;
  final List<Ball> balls;
  final List<String> batters;
  final String bowler;
  const OverEnd(this.over, this.runs, this.wickets, this.score, this.balls, this.batters, this.bowler);
}

String last(String name) {
  final p = name.trim().split(RegExp(r'\s+'));
  return p.length > 1 && p.first.replaceAll('.', '').length <= 3 ? p.sublist(1).join(' ') : name.trim();
}

/// Newest first: [Line]s with an [OverEnd] above the last ball of every finished over.
List<Object> commentary(Match m, Innings inn, Lang lang) {
  final ur = lang == Lang.ur, full = inn.complete;
  final out = <Object>[];
  final runs = <String, int>{}, faced = <String, int>{}, conceded = <String, int>{}, taken = <String, int>{}, bowled = <String, int>{};
  final chase = full && m.target != null && identical(inn, m.innings.last) ? m.target! : null;
  var tot = 0, w = 0, legal = 0, stand = 0, standBalls = 0;
  var over = <Ball>[];
  String name(String n, String fallback) => n.isEmpty ? fallback : last(n);
  for (var i = 0; i < inn.balls.length; i++) {
    final b = inn.balls[i];
    final bt = name(b.batter, ur ? 'Batter' : 'the batter'), bw = name(b.bowler, ur ? 'Bowler' : 'the bowler');
    final before = runs[b.batter] ?? 0, totBefore = tot;
    tot += b.r;
    stand += b.r;
    if (b.legal) { legal++; standBalls++; }
    if (b.k == 'run' || b.k == 'wicket') runs[b.batter] = before + b.r;
    if (b.k != 'wide') faced[b.batter] = (faced[b.batter] ?? 0) + 1;
    if (b.k != 'bye' && b.k != 'legbye') conceded[b.bowler] = (conceded[b.bowler] ?? 0) + b.r;
    if (b.legal) bowled[b.bowler] = (bowled[b.bowler] ?? 0) + 1;
    over.add(b);
    final now = runs[b.batter] ?? 0;
    String head, text;
    switch (b.k) {
      case 'wicket':
        w++;
        final how = _how(inn, b);
        if (!RegExp('run out', caseSensitive: false).hasMatch(how)) taken[b.bowler] = (taken[b.bowler] ?? 0) + 1;
        head = 'WICKET!';
        final sc = full ? ' $now (${faced[b.batter]})' : '';
        text = ur ? '$bt$sc out${how.isEmpty ? '' : ', $how'}.' : full ? '$bt is out for $now off ${faced[b.batter]} ${faced[b.batter] == 1 ? 'ball' : 'balls'}${how.isEmpty ? '' : ', $how'}.' : '$bt is out${how.isEmpty ? '' : ', $how'}.';
      case 'wide':
        head = ur ? 'Wide' : 'Wide';
        text = ur ? '$bw ki gend wide, ${b.r == 1 ? 'aik run' : '${b.r} runs'} mila.' : 'Wide from $bw, ${b.r == 1 ? '1 run' : '${b.r} runs'} added.';
      case 'noball':
        head = 'No ball';
        text = ur ? '$bw ki no ball, ${b.r == 1 ? 'aik run' : '${b.r} runs'}.' : 'No ball from $bw, ${b.r == 1 ? '1 run' : '${b.r} runs'}.';
      case 'bye' || 'legbye':
        head = b.k == 'bye' ? (ur ? 'Bye' : 'Byes') : (ur ? 'Leg bye' : 'Leg byes');
        text = ur ? '${b.r == 1 ? 'Aik run' : '${b.r} runs'} team ke khate mein.' : '${b.r == 1 ? '1 run' : '${b.r} runs'} to the team, not to $bt.';
      default:
        final on = full ? (ur ? ', $now par' : ' and moves to $now') : '', to = full ? ' $bt moves to $now.' : '';
        switch (b.r) {
          case 0:
            head = ur ? 'Koi run nahi' : 'No run';
            text = ur ? '$bw ki gend, $bt koi run na le sake.' : '$bw to $bt, no run.';
          case 4:
            head = ur ? 'CHAUKA!' : 'FOUR!';
            text = ur ? '$bt ne $bw ko chaar maare$on.' : '$bt hits $bw for four$on.';
          case 6:
            head = ur ? 'CHHAKKA!' : 'SIX!';
            text = ur ? '$bt ne $bw ko chhe maare$on.' : '$bt hits $bw for six$on.';
          case 1:
            head = ur ? 'Aik run' : '1 run';
            text = ur ? '$bw ki gend, $bt ne aik run liya$on.' : '$bw to $bt, 1 run.$to';
          default:
            const u = {2: 'Do', 3: 'Teen', 5: 'Paanch'};
            head = ur ? '${u[b.r] ?? b.r} runs' : '${b.r} runs';
            text = ur ? '$bw ki gend, $bt ne ${(u[b.r] ?? '${b.r}').toLowerCase()} runs liye$on.' : '$bw to $bt, ${b.r} runs.$to';
        }
    }
    String? extra;
    if (full) {
      final side = m.sideOf(inn).name;
      final cent = now ~/ 50 > before ~/ 50 && b.k == 'run', team = tot ~/ 50 > totBefore ~/ 50;
      if (chase != null && tot >= chase) extra = ur ? '$side match jeet gaya!' : '$side win the match!';
      else if (cent) extra = ur ? '$bt ke ${now ~/ 50 * 50} mukammal, ${faced[b.batter]} gendon par.' : '${now ~/ 50 * 50} up for $bt, from ${faced[b.batter]} balls.';
      else if (b.k != 'wicket' && stand >= 50 && stand - b.r < 50) extra = ur ? '50 ki partnership, $standBalls gendon par.' : '50 partnership, from $standBalls balls.';
      else if (team) extra = ur ? '$side ke ${tot ~/ 50 * 50} mukammal.' : '${tot ~/ 50 * 50} up for $side.';
      else if (chase != null && m.limit * 6 - legal <= 36 && m.limit * 6 - legal > 0) extra = ur ? 'Ab ${m.limit * 6 - legal} gendon par ${chase - tot} runs chahiyein.' : '${chase - tot} needed from ${m.limit * 6 - legal} balls.';
    }
    if (b.k == 'wicket') { stand = 0; standBalls = 0; }
    out.add(Line(b, head, text, extra));
    final end = i == inn.balls.length - 1 ? b.legal && b.o.endsWith('.6') : inn.balls[i + 1].over != b.over;
    if (end) {
      final whole = over.where((x) => x.legal).length == 6;
      if (whole) {
        final at = [for (final p in inn.bat) if (p.batting && runs.containsKey(p.name) && i == inn.balls.length - 1) '${last(p.name)} ${runs[p.name]} (${faced[p.name] ?? 0})'];
        if (at.isEmpty && full) {
          final outs = {for (var k = 0; k <= i; k++) if (inn.balls[k].k == 'wicket') inn.balls[k].batter};
          for (final n in runs.keys) if (!outs.contains(n) && at.length < 2) at.add('${last(n)} ${runs[n]} (${faced[n] ?? 0})');
        }
        out.add(OverEnd(b.over + 1, over.fold(0, (a, x) => a + x.r), over.where((x) => x.k == 'wicket').length, full ? '$tot/$w' : '', over, at.take(2).toList(), full ? '${last(b.bowler)} ${taken[b.bowler] ?? 0}/${conceded[b.bowler] ?? 0}' : last(b.bowler)));
      }
      over = [];
    }
  }
  return out.reversed.toList();
}

/// The way of getting out, taken from the scorecard once it has it.
String _how(Innings inn, Ball b) {
  for (final p in inn.bat) if (p.name == b.batter && !p.batting && p.how.isNotEmpty && inn.balls.where((x) => x.k == 'wicket' && x.batter == b.batter).length == 1) return p.how;
  return '';
}

/// "PAK need 19 from 16 balls", in the chosen language; falls back to what the provider says.
String situation(Match m, Lang lang, {bool short = false}) {
  final ur = lang == Lang.ur;
  if (m.status == 'live' && m.need != null && m.need! > 0 && m.ballsLeft! > 0 && m.innings.last.legalBalls > 0) {
    return ur ? '${m.ballsLeft} gendon par ${m.need} runs chahiyein' : '${m.need} needed from ${m.ballsLeft} balls';
  }
  return m.info.isNotEmpty ? m.info : m.statusText;
}
