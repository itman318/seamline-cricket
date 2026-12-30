import 'package:flutter/material.dart' hide Badge;
import '../app.dart';
import '../art.dart';
import '../commentary.dart';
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
    final a = App.of(context);
    final notes = [
      if (a.sample) _Banner(tr(context, 'Sample scores. Matches and players are invented.', 'Farzi scores: matches aur khilari asli nahi'), Icons.science_outlined),
      if (a.info.notice.isNotEmpty) _Banner(a.info.notice, Icons.campaign_outlined),
    ];
    return Column(children: [
      Band(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 8, 14, 10), child: Row(children: [
          const Logo(size: 34), const SizedBox(width: 10), Expanded(child: Builder(builder: (c) => Text(a.info.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: hd(37, Pal.of(c).tx, w: 900)))),
          RoundButton(Icons.search_rounded, tr(context, 'Search', 'Dhoondein'), () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen()))),
        ])),
        Chips([tr(context, 'Live now', 'Abhi live'), tr(context, 'Upcoming', 'Agle'), tr(context, 'Results', 'Nataij')], at, (i) => setState(() => at = i)),
        const SizedBox(height: 12),
      ])),
      Expanded(child: ListView(key: ValueKey(at), padding: const EdgeInsets.only(bottom: navSpace), children: [
        ...notes,
        if (at == 0) ..._live(context) else ...[const SizedBox(height: 14), MatchList(key: ValueKey(at), when: at == 1 ? 'next' : 'done')],
      ])),
    ]);
  }

  List<Widget> _live(BuildContext context) => [
        MatchList(key: const ValueKey('live'), when: 'live', emptyEn: 'No match is live right now', emptyUr: 'Abhi koi match live nahi', head: (c, d) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (d.isNotEmpty) Hero2(d.first),
          if (d.length > 1) Heading(tr(c, 'Also live', 'Aur live matches')),
        ])),
        Heading(tr(context, 'Leagues', 'Leagues'), action: tr(context, 'See all', 'Saari leagues'), onAction: () => widget.goTab(2)),
        const LeagueRail(),
        Heading(tr(context, 'Coming up', 'Agle matches'), action: tr(context, 'See all', 'Saare'), onAction: () => setState(() => at = 1)),
        const MatchList(key: ValueKey('soon'), when: 'next', take: 3),
      ];
}

class _Banner extends StatelessWidget {
  final String text;
  final IconData icon;
  const _Banner(this.text, this.icon);
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(color: brass.withValues(alpha: p.dark ? .16 : .34), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9), child: Row(children: [Icon(icon, size: 18, color: goldInk(p)), const SizedBox(width: 9), Expanded(child: Text(text, style: st(14, 600, p.tx, h: 1.25)))]));
  }
}

/// The biggest live match, edge to edge in the colours of its two sides.
class Hero2 extends StatelessWidget {
  final Match m;
  const Hero2(this.m, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), app = App.of(context), i = m.now, over = i == null || i.balls.isEmpty ? const <Ball>[] : i.balls.where((b) => b.over == i.balls.last.over).toList();
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.3), tag = stateTag(m);
    return Semantics(button: true, child: Material(color: p.card, child: InkWell(onTap: () => openMatch(context, m), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Versus(m, height: 192 + 60 * (scale - 1)),
      Padding(padding: const EdgeInsets.fromLTRB(18, 14, 16, 16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [if (tag != null) tag, const SizedBox(width: 9), Expanded(child: Text([m.title, if (m.venue.isNotEmpty) m.venue].join(', '), maxLines: 1, overflow: TextOverflow.ellipsis, style: st(14.5, 600, p.mu)))]),
        Padding(padding: const EdgeInsets.only(top: 7), child: Text(situation(m, app.ui), maxLines: 2, overflow: TextOverflow.ellipsis, style: st(21, 800, p.tx, h: 1.15))),
        if (m.target != null && i != null) Padding(padding: const EdgeInsets.only(top: 11), child: ChaseBar(i.r / m.target!)),
        if (over.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 14), child: Row(children: [
          Text(tr(context, 'This over', 'Yeh over'), style: st(14.5, 600, p.mu)), const SizedBox(width: 12),
          Expanded(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [for (final b in over) Padding(padding: const EdgeInsets.only(right: 6), child: BallChip(b, size: 29))]))),
        ])),
      ])),
    ]))));
  }
}

class LeagueRail extends StatelessWidget {
  const LeagueRail({super.key});
  @override
  Widget build(BuildContext context) => SizedBox(height: 92 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.15), child: Fresh<List<League>>(load: (s) => s.leagues(), builder: (c, d, bad, again) {
        final l = (d ?? const <League>[]).where((x) => x.category == 'league').toList();
        return ListView.builder(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 10), itemCount: l.length, itemBuilder: (c, i) => LeagueDot(l[i], width: 82));
      }));
}

/// A league's cap, with a red dot while one of its matches is on.
class LeagueCap extends StatelessWidget {
  final League l;
  final double size;
  const LeagueCap(this.l, {super.key, this.size = 58});
  @override
  Widget build(BuildContext context) => Stack(clipBehavior: Clip.none, children: [LeagueBall(l.short, size: size), if (l.live > 0) Positioned(right: -2, top: -2, child: Container(width: 16, height: 16, decoration: BoxDecoration(color: cherry, shape: BoxShape.circle, border: Border.all(color: Pal.of(context).bg, width: 2.5))))]);
}

class LeagueDot extends StatelessWidget {
  final League l;
  final double? width;
  const LeagueDot(this.l, {super.key, this.width});
  @override
  Widget build(BuildContext context) => SizedBox(width: width, child: Semantics(button: true, label: l.name, excludeSemantics: true, child: InkWell(borderRadius: BorderRadius.circular(14), onTap: () => openLeague(context, l), child: Column(children: [
        const SizedBox(height: 3), LeagueCap(l), const SizedBox(height: 6),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: FittedBox(fit: BoxFit.scaleDown, child: Text(placeOf(l), maxLines: 1, style: st(13.5, 600, Pal.of(context).tx)))),
      ]))));
}

String placeOf(League l) {
  const s = {'United Arab Emirates': 'UAE', 'United States': 'USA', 'West Indies': 'Caribbean'};
  if (const ['100', '100W', 'T20', 'SS', 'GSL'].contains(l.short)) return l.name;
  if (l.short == 'T10') return 'Abu Dhabi';
  final c = s[l.country] ?? l.country;
  return c.isEmpty ? l.name : (l.group == 'women' ? '$c women' : c);
}
