import 'dart:io';
import 'package:flutter/material.dart' hide Badge;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seamline/app.dart';
import 'package:seamline/art.dart';
import 'package:seamline/flags.dart';
import 'package:seamline/main.dart';
import 'package:seamline/models.dart';
import 'package:seamline/sample.dart';
import 'package:seamline/screens/leagues.dart';
import 'package:seamline/screens/match.dart';
import 'package:seamline/screens/world.dart';
import 'package:seamline/source.dart';
import 'package:seamline/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Every screen is drawn at a phone's size, checked for overflow, and saved as a picture to look at.
class Down extends SampleSource {
  @override
  Future<List<Match>> matches({String when = 'live', String cat = '', String league = '', String team = '', String group = '', String search = '', List<String> ids = const []}) async => throw NoAnswer();
}

Future<void> fonts() async {
  Future<ByteData> f(String p) async => ByteData.sublistView(await File(p).readAsBytes());
  for (final (fam, file, ws) in [('Sofia', 'SofiaSans', [500, 600, 700, 800, 900]), ('SofiaC', 'SofiaSansCondensed', [500, 600, 700, 800]), ('SofiaX', 'SofiaSansExtraCondensed', [700, 800, 900])]) {
    final l = FontLoader(fam);
    for (final w in ws) l.addFont(f('assets/fonts/$file-$w.ttf'));
    await l.load();
  }
  final root = Platform.environment['FLUTTER_ROOT'];
  final icons = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) await (FontLoader('MaterialIcons')..addFont(f(icons.path))).load();
}

void main() {
  setUpAll(fonts);
  final noon = DateTime.utc(2026, 12, 29, 16, 25);
  setUp(() => clock = () => noon);

  Future<void> shot(WidgetTester t, String name, Widget home, {Size size = const Size(360, 800), Map<String, Object> prefs = const {}, Source? source, double text = 1, Future<void> Function(WidgetTester)? act}) async {
    SharedPreferences.setMockInitialValues(prefs);
    t.view.physicalSize = size * 3;
    t.view.devicePixelRatio = 3;
    t.view.padding = const FakeViewPadding(top: 84, bottom: 48);
    t.view.viewPadding = const FakeViewPadding(top: 84, bottom: 48);
    t.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final app = AppState(await SharedPreferences.getInstance(), source: source ?? SampleSource(clock: () => noon));
    await t.pumpWidget(SeamlineApp(app, home: home));
    for (var i = 0; i < 6; i++) await t.pump(const Duration(milliseconds: 80));
    if (act != null) { await act(t); for (var i = 0; i < 8; i++) await t.pump(const Duration(milliseconds: 80)); }
    await t.runAsync(() async { final c = t.element(find.byType(MaterialApp)); for (final code in flagCodes.values.take(200)) { await precacheImage(ResizeImage(AssetImage('assets/flags/$code.png'), width: 1), c).catchError((_) {}); } for (final e in find.byType(Image).evaluate().toList()) await precacheImage((e.widget as Image).image, e); });
    await t.pump();
    expect(t.takeException(), isNull);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/$name.png'));
    await t.pumpWidget(const SizedBox());
  }

  const psl = League('729', 'Pakistan Super League', 'PSL', 'league', country: 'Pakistan');
  testWidgets('home', (t) => shot(t, '01-live', const Shell()));
  testWidgets('home scrolled', (t) => shot(t, '02-live-list', const Shell(), act: (t) => t.drag(find.byType(ListView).first, const Offset(0, -420))));
  testWidgets('upcoming', (t) => shot(t, '03-upcoming', const Shell(), act: (t) => t.tap(find.text('Upcoming'))));
  testWidgets('match live', (t) => shot(t, '04-match', const MatchScreen('9001')));
  testWidgets('match scrolled', (t) => shot(t, '05-match-scrolled', const MatchScreen('9001'), act: (t) => t.drag(find.byType(TabBarView), const Offset(0, -500))));
  testWidgets('commentary', (t) => shot(t, '06-commentary', const MatchScreen('9001', tab: 1), act: (t) => t.drag(find.byType(TabBarView), const Offset(0, -330))));
  testWidgets('scorecard', (t) => shot(t, '07-scorecard-day', const MatchScreen('9001', tab: 2), prefs: {'theme': 1}, act: (t) => t.drag(find.byType(TabBarView), const Offset(0, -330))));
  testWidgets('graphs', (t) => shot(t, '08-graphs', const MatchScreen('9200', tab: 3), act: (t) => t.drag(find.byType(TabBarView), const Offset(0, -330))));
  testWidgets('graphs day', (t) => shot(t, '09-graphs-day', const MatchScreen('9200', tab: 3), prefs: {'theme': 1}, act: (t) => t.drag(find.byType(TabBarView), const Offset(0, -330))));
  testWidgets('info', (t) => shot(t, '10-info', const MatchScreen('9200', tab: 4)));
  testWidgets('first class', (t) => shot(t, '11-first-class', const MatchScreen('9005')));
  testWidgets('not started', (t) => shot(t, '12-not-started', const MatchScreen('9103')));
  testWidgets('leagues', (t) => shot(t, '13-leagues', const Shell(start: 2), prefs: {'leagues': ['729']}));
  testWidgets('league', (t) => shot(t, '14-league-table', const LeagueScreen(psl), act: (t) async { await t.drag(find.byType(SingleChildScrollView).first, const Offset(-200, 0)); await t.pump(); await t.tap(find.text('Table')); }));
  testWidgets('world', (t) => shot(t, '15-world', const Shell(start: 1), prefs: {'teams': ['Pakistan']}));
  testWidgets('team', (t) => shot(t, '16-team', const TeamScreen('Pakistan', 'men')));
  testWidgets('pakistan', (t) => shot(t, '17-pakistan', const Shell(start: 3)));
  testWidgets('more', (t) => shot(t, '18-more', const Shell(start: 4), prefs: {'teams': ['Pakistan', 'Lahore Whites']}));
  testWidgets('home light', (t) => shot(t, '19-live-light', const Shell(), prefs: {'theme': 1}));
  testWidgets('commentary light', (t) => shot(t, '21-commentary-light', const MatchScreen('9001', tab: 1), prefs: {'theme': 1}, act: (t) => t.drag(find.byType(TabBarView), const Offset(0, -330))));
  testWidgets('match light', (t) => shot(t, '22-match-light', const MatchScreen('9001'), prefs: {'theme': 1}));
  testWidgets('home rest', (t) => shot(t, '23-live-rest', const Shell(), act: (t) => t.drag(find.byType(ListView).first, const Offset(0, -1100))));
  testWidgets('results', (t) => shot(t, '24-results', const Shell(), act: (t) => t.tap(find.text('Results'))));
  testWidgets('offline', (t) => shot(t, '20-offline', const Shell(), source: Down()));
  for (final (n, w) in [('home', const Shell() as Widget), ('match', const MatchScreen('9001')), ('comm', const MatchScreen('9001', tab: 1)), ('card', const MatchScreen('9005', tab: 2)), ('graphs', const MatchScreen('9200', tab: 3)), ('leagues', const Shell(start: 2)), ('world', const Shell(start: 1)), ('pakistan', const Shell(start: 3)), ('more', const Shell(start: 4))])
    testWidgets('small phone, big text: $n', (t) => shot(t, 'small-$n', w, size: const Size(320, 640), text: 1.5));

  for (final (n, z, x) in [('', const Size(360, 800), 1.0), ('-small', const Size(320, 640), 1.5)])
    testWidgets('long names$n', (t) {
      Match m(String h, String a, String c1, String c2, List<Innings> i, {String st = 'live', String info = ''}) => Match(id: h, leagueId: '1', league: 'ICC Women’s Championship and Friends Trophy', round: 'Group B, 14th match', status: st, info: info, venue: 'Thiruvananthapuram', limit: 50, start: noon, home: Side(h, h, c1), away: Side(a, a, c2), innings: i);
      final l = [
        m('Royal Challengers Bengaluru', 'Kolkata Knight Riders', '', '', const [Innings(home: true, r: 413, w: 9, o: '50'), Innings(home: false, r: 388, w: 10, o: '49.3')], info: 'Royal Challengers Bengaluru won by 25 runs', st: 'done'),
        m('Papua New Guinea Women', 'United Arab Emirates Women', 'Papua New Guinea', 'United Arab Emirates', const [Innings(home: true, r: 302, w: 10, o: '48.4'), Innings(home: false, r: 187, w: 6, o: '33.2')]),
        m('Netherlands', 'Bangladesh Emerging Players', 'Netherlands', 'Bangladesh', const [], st: 'next'),
      ];
      return shot(t, '30-long$n', Scaffold(body: ListView(children: [for (final x in l) ...[Versus(x), const SizedBox(height: 10), MatchCard(x)]])), size: z, text: x);
    });

  testWidgets('tabs open and back returns to Live', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final app = AppState(await SharedPreferences.getInstance(), source: SampleSource(clock: () => noon));
    await t.pumpWidget(SeamlineApp(app));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('World'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('International'), findsOneWidget);
    await t.tap(find.text('New Zealand').first);
    await t.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 4));
    await t.tap(find.text('Follow'));
    await t.pump();
    expect(app.teams, {'New Zealand'});
    expect(find.byType(LeagueBall), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
}
