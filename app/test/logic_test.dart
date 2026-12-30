import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:seamline/alerts.dart';
import 'package:seamline/app.dart';
import 'package:seamline/commentary.dart';
import 'package:seamline/models.dart';
import 'package:seamline/sample.dart';
import 'package:seamline/screens/graphs.dart';
import 'package:seamline/source.dart';
import 'package:shared_preferences/shared_preferences.dart';

final noon = DateTime.utc(2026, 12, 29, 12);
ApiSource api(int Function(Uri) code) => ApiSource('scores.example.com/live/', client: MockClient((r) async {
      final p = r.url.path.replaceFirst('/live/api/', ''), f = p.startsWith('match/') ? (p.endsWith('9005') ? 'fc' : 'match') : p.split('/').first;
      return http.Response.bytes(utf8.encode(File('test/fixtures/$f.json').readAsStringSync()), code(r.url));
    }));

void main() {
  test('sample innings add up at every hour of a day', () {
    var seen = 0, live = 0;
    for (var h = 0; h < 48; h++) {
      for (final m in SampleSource(clock: () => noon.add(Duration(minutes: 31 * h))).all()) {
        if (m.live) live++;
        for (final i in m.innings) {
          seen++;
          expect(i.bat.fold(0, (a, b) => a + b.r) + i.extras, i.r, reason: '${m.id} batting');
          expect(i.bowl.fold(0, (a, b) => a + b.r), i.r, reason: '${m.id} bowling');
          expect(i.falls.length, i.w, reason: '${m.id} wickets');
          expect(i.bat.where((b) => b.batting).length, i.w! >= 10 ? 1 : 2, reason: '${m.id} at the crease');
          expect(i.r, lessThan(700));
          if (m.limit > 0) { expect(i.complete, isTrue); expect(i.legalBalls, lessThanOrEqualTo(m.limit * 6)); }
        }
        if (m.done && m.limit > 0) expect(m.info, isNot(contains('need')));
      }
    }
    expect(seen, greaterThan(400));
    expect(live, greaterThan(100));
  });

  test('commentary is one line a ball, right totals, both languages, no invented shots', () {
    for (final m in SampleSource(clock: () => noon).all().where((m) => m.innings.isNotEmpty)) {
      for (final i in m.innings.where((i) => i.balls.isNotEmpty)) {
        for (final l in Lang.values) {
          final c = commentary(m, i, l), lines = c.whereType<Line>().toList();
          expect(lines.length, i.balls.length);
          for (final x in lines) {
            expect(x.text, isNot(matches(RegExp(r'null|  |cover|midwicket|pull|drive|short ball|yorker', caseSensitive: false))));
            expect(x.head, isNotEmpty);
          }
          if (i.complete) {
            final o = c.whereType<OverEnd>().firstOrNull;
            if (o != null) expect(o.score, matches(RegExp(r'^\d+/\d+$')));
            expect(c.whereType<OverEnd>().length, i.legalBalls ~/ 6);
          }
        }
      }
    }
  });

  test('commentary words for a small chase', () {
    final m = Match(id: '1', leagueId: '1', league: 'L', status: 'live', limit: 1, start: noon, home: const Side('1', 'Pakistan', 'Pakistan'), away: const Side('2', 'Australia', 'Australia'), innings: const [
      Innings(home: false, r: 11, w: 0, o: '1'),
      Innings(home: true, r: 11, w: 1, o: '0.4', bat: [Bat('A. Rehman', 'b J. Carter', false, 4, 2, 1, 0), Bat('H. Qureshi', 'not out', true, 6, 2, 0, 1)], balls: [Ball('0.1', 4, 'run', 'J. Carter', 'A. Rehman'), Ball('0.2', 0, 'wicket', 'J. Carter', 'A. Rehman'), Ball('0.3', 1, 'wide', 'J. Carter', 'H. Qureshi'), Ball('0.3', 6, 'run', 'J. Carter', 'H. Qureshi'), Ball('0.4', 0, 'run', 'J. Carter', 'H. Qureshi')]),
    ]);
    final ur = commentary(m, m.innings.last, Lang.ur).cast<Line>(), en = commentary(m, m.innings.last, Lang.en).cast<Line>();
    expect(ur[4].text, 'Rehman ne Carter ko chaar maare, 4 par.');
    expect(ur[3].text, 'Rehman 4 (2) out, b J. Carter.');
    expect(ur[1].head, 'CHHAKKA!');
    expect(ur[0].extra, 'Ab 2 gendon par 1 runs chahiyein.');
    expect(en[1].text, 'Qureshi hits Carter for six and moves to 6.');
    expect(m.need, 1);
    expect(situation(m, Lang.en), '1 needed from 2 balls');
    expect(last('Babar'), 'Babar');
  });

  test('reads what the PHP server sends', () async {
    final s = api((_) => 200), all = await s.matches(when: 'all'), m = (await s.match('9001'))!, fc = (await s.match('9005'))!;
    expect(all.length, greaterThan(20));
    expect(all.every((m) => m.home.name.isNotEmpty && m.start.isUtc), isTrue);
    expect(m.innings.last.complete, isTrue);
    expect(commentary(m, m.innings.last, Lang.ur).whereType<Line>().length, m.innings.last.balls.length);
    expect(fc.innings.length, 3);
    expect(fc.innings.last.complete, isFalse);
    expect(commentary(fc, fc.innings.last, Lang.en).whereType<Line>().first.text, isNot(contains('moves to')));
    expect((await s.leagues()).first.short, 'PSL');
    expect((await s.standings('14846')).length, 8);
    expect((await s.info()).sample, isTrue);
    expect(api((_) => 500).leagues(), throwsA(isA<NoAnswer>()));
    expect(await api((_) => 404).match('x'), isNull);
  });

  test('server address', () {
    expect(ApiSource.parse('scores.example.com')!.toString(), 'https://scores.example.com');
    expect(ApiSource.parse('http://x.pk/score/')!.path, '/score');
    for (final bad in ['', 'abc', 'ftp://x.pk', 'javascript:alert(1)', 'https://u:p@x.pk', 'https://x.pk/?a=1']) expect(ApiSource.parse(bad), isNull, reason: bad);
  });

  test('worm and points', () {
    final m = SampleSource(clock: () => noon).all().firstWhere((m) => m.id == '9200'), w = Worm.of(m, m.innings.first);
    expect(w.at.last.$2, m.innings.first.r);
    expect(w.perOver.fold(0, (a, b) => a + b), m.innings.first.r);
    expect(w.wicketsPerOver.fold(0, (a, b) => a + b), m.innings.first.w);
    expect(shortOf('Quetta Gladiators Club'), 'QGC');
  });

  test('alerts: first sight is quiet, then wicket and result once each', () async {
    SharedPreferences.setMockInitialValues({});
    final app = AppState(await SharedPreferences.getInstance(), source: SampleSource()), a = Alerts(app);
    Match at(int w, String st) => Match(id: '7', leagueId: '1', league: 'L', status: st, limit: 20, info: st == 'done' ? 'Pakistan won' : '', start: noon, home: const Side('1', 'Pakistan', 'Pakistan'), away: const Side('2', 'India', 'India'), innings: [Innings(home: true, r: 50, w: w, o: '6')]);
    expect(a.news(at(1, 'live')), isEmpty);
    expect(a.news(at(1, 'live')), isEmpty);
    expect(a.news(at(2, 'live')).single.$1, 'Wicket! Pakistan 50/2');
    expect(a.news(at(2, 'done')).single.$2, 'Pakistan won');
    expect(a.news(at(2, 'done')), isEmpty);
    expect(app.wants(at(1, 'live')), isFalse);
    app.toggle('teams', 'Pakistan');
    expect(app.wants(at(1, 'live')), isTrue);
  });
}
