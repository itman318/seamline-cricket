import 'package:flutter/material.dart' hide Badge;
import '../app.dart';
import '../art.dart';
import '../models.dart';
import '../widgets.dart';
import 'leagues.dart';
import 'search.dart';

class HomeScreen extends StatefulWidget {
  final ValueChanged<int> goTab;
  const HomeScreen(this.goTab, {super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int at = 0;
  @override
  Widget build(BuildContext context) {
    final a = App.of(context), p = Pal.of(context);
    final notes = [
      if (a.sample) tr(context, 'Sample scores. Matches and players are invented.', 'Farzi scores: matches aur khilari asli nahi'),
      if (a.info.notice.isNotEmpty) a.info.notice,
    ];
    return Column(children: [
      SafeArea(bottom: false, child: Padding(padding: const EdgeInsets.fromLTRB(edge, 8, 8, 0), child: Row(children: [
        const Logo(size: 26), const SizedBox(width: 11), Expanded(child: Semantics(header: true, child: Text(a.info.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: st(21, 500, p.tx, ls: -.3)))), searchTool(context),
      ]))),
      Tabs([tr(context, 'Live', 'Live'), tr(context, 'Upcoming', 'Agle'), tr(context, 'Results', 'Nataij')], at, (i) => setState(() => at = i)),
      Expanded(child: ListView(key: ValueKey(at), padding: const EdgeInsets.only(top: 4, bottom: navSpace), children: [
        for (final n in notes) Padding(padding: const EdgeInsets.fromLTRB(edge, 9, edge, 3), child: Text(n, style: st(13.5, 400, p.mu, h: 1.3))),
        if (at == 0) ..._live(context) else MatchList(key: ValueKey(at), when: at == 1 ? 'next' : 'done'),
      ])),
    ]);
  }

  List<Widget> _live(BuildContext context) => [
        MatchList(key: const ValueKey('live'), when: 'live', emptyEn: 'No match is live right now', emptyUr: 'Abhi koi match live nahi', lead: (c, m) => Feature(m)),
        Heading(tr(context, 'Leagues', 'Leagues'), action: tr(context, 'See all', 'Saari leagues'), onAction: () => widget.goTab(2)),
        const LeagueRail(),
        Heading(tr(context, 'Coming up', 'Agle matches'), action: tr(context, 'See all', 'Saare'), onAction: () => setState(() => at = 1)),
        const MatchList(key: ValueKey('soon'), when: 'next', take: 3),
      ];
}

Widget searchTool(BuildContext context) => Tool(Icons.search_rounded, tr(context, 'Search', 'Dhoondein'), () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen())));

/// The biggest live match, beside the ball it is played with.
class Feature extends StatelessWidget {
  final Match m;
  const Feature(this.m, {super.key});
  @override
  Widget build(BuildContext context) {
    final h = Board.room(context, m, title: true), ball = h * 1.18;
    return Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 10), child: Semantics(button: true, child: Material(color: stage, borderRadius: BorderRadius.circular(20), clipBehavior: Clip.antiAlias, child: Theme(data: themeOf(Pal.night), child: SizedBox(height: h, child: Stack(children: [
      Positioned.fill(child: BallGround(kind: ballFor(m), size: ball, right: -ball * .44, top: -ball * .08)),
      Positioned.fill(child: Board(m, title: true)),
      Positioned.fill(child: Material(type: MaterialType.transparency, child: InkWell(onTap: () => openMatch(context, m)))),
    ]))))));
  }
}

class LeagueRail extends StatelessWidget {
  const LeagueRail({super.key});
  @override
  Widget build(BuildContext context) => SizedBox(height: 62 + 24 * bigText(context), child: Fresh<List<League>>(load: (s) => s.leagues(), builder: (c, d, bad, again) {
        final l = (d ?? const <League>[]).where((x) => x.category == 'league').toList();
        return ListView.builder(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), itemCount: l.length, itemBuilder: (c, i) => SizedBox(width: 78, child: Semantics(button: true, label: l[i].name, excludeSemantics: true, child: InkWell(borderRadius: BorderRadius.circular(14), onTap: () => openLeague(c, l[i]), child: Column(children: [
          const SizedBox(height: 4), LeagueMark(l[i], size: 48), const SizedBox(height: 7),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: FittedBox(fit: BoxFit.scaleDown, child: Text(brief(l[i]), maxLines: 1, style: st(14, 400, Pal.of(c).tx)))),
        ])))));
      }));
}

String brief(League l) => const {'100': 'Hundred', '100W': 'Hundred W', 'T20': 'Blast', 'SS': 'Super Smash'}[l.short] ?? l.short;
