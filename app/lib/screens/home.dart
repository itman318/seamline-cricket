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
    final p = Pal.of(context), a = App.of(context);
    const when = ['live', 'next', 'done'];
    return Glow(child: SafeArea(bottom: false, child: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(20, 10, 16, 12), child: Row(children: [
        const Logo(size: 31), const SizedBox(width: 11), Expanded(child: Text(a.info.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: st(24, 800, p.tx))),
        RoundButton(Icons.search_rounded, tr(context, 'Search', 'Dhoondein'), () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen()))),
      ])),
      Chips([tr(context, 'Live now', 'Abhi live'), tr(context, 'Upcoming', 'Agle'), tr(context, 'Results', 'Nataij')], at, (i) => setState(() => at = i)),
      const SizedBox(height: 14),
      Expanded(child: ListView(key: ValueKey(at), padding: const EdgeInsets.only(bottom: navSpace), children: [
        if (a.sample) _Banner(tr(context, 'Sample scores: matches and players are invented', 'Farzi scores: matches aur khilari asli nahi'), Icons.science_outlined),
        if (a.info.notice.isNotEmpty) _Banner(a.info.notice, Icons.campaign_outlined),
        MatchList(key: ValueKey(when[at]), when: when[at], emptyEn: 'No match is live right now', emptyUr: 'Abhi koi match live nahi', head: at != 0 ? null : (c, d) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (d.isNotEmpty) Hero2(d.first),
          Heading(tr(c, 'Leagues', 'Leagues'), action: tr(c, 'All leagues', 'Saari leagues'), onAction: () => widget.goTab(2)),
          const LeagueRail(),
          if (d.length > 1) Heading(tr(c, 'More live matches', 'Aur live matches')),
        ])),
      ])),
    ])));
  }
}

class _Banner extends StatelessWidget {
  final String text;
  final IconData icon;
  const _Banner(this.text, this.icon);
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(margin: const EdgeInsets.fromLTRB(16, 0, 16, 12), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), decoration: BoxDecoration(color: gold.withValues(alpha: p.dark ? .15 : .28), borderRadius: BorderRadius.circular(16)), child: Row(children: [Icon(icon, size: 19, color: goldInk(p)), const SizedBox(width: 10), Expanded(child: Text(text, style: st(14, 600, p.tx, h: 1.25)))]));
  }
}

/// The biggest live match, set in a floodlit ground.
class Hero2 extends StatelessWidget {
  final Match m;
  const Hero2(this.m, {super.key});
  @override
  Widget build(BuildContext context) {
    final app = App.of(context), i = m.now, over = i == null || i.balls.isEmpty ? const <Ball>[] : i.balls.where((b) => b.over == i.balls.last.over).toList();
    final say = situation(m, app.ui), first = m.innings.length > 1 ? m.innings[m.innings.length - 2] : null;
    final side = i == null ? m.home : m.sideOf(i), other = i == null ? m.away : m.bowlingTo(i);
    Widget team(Side s) => SizedBox(width: 92, child: Column(children: [Badge.side(s, size: 58), const SizedBox(height: 7), Text(s.name, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: st(15, 700, Colors.white, h: 1.1))]));
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Semantics(button: true, child: ClipRRect(borderRadius: BorderRadius.circular(28), child: Stack(children: [
      const Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: StadiumPainter(horizon: .40)))),
      const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x000B0812), Color(0x000B0812), Color(0x8C0B0812), Color(0xE60B0812), Color(0xF50B0812)], stops: [0, .36, .6, .78, 1])))),
      Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), border: Border.all(color: const Color(0x33FFFFFF))))),
      Material(type: MaterialType.transparency, child: InkWell(onTap: () => openMatch(context, m), child: Container(width: double.infinity, constraints: const BoxConstraints(minHeight: 282), padding: const EdgeInsets.fromLTRB(10, 13, 10, 16), child: Column(children: [
        Padding(padding: const EdgeInsets.symmetric(horizontal: 44), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [m.status == 'break' ? LivePill(text: m.statusText.isEmpty ? 'Break' : m.statusText, live: false) : const LivePill(), const SizedBox(width: 9), Flexible(child: Text([m.title, if (m.venue.isNotEmpty) m.venue].join(', '), maxLines: 1, overflow: TextOverflow.ellipsis, style: st(14, 700, Colors.white)))])),
        const SizedBox(height: 66),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          team(side),
          Expanded(child: Column(children: [
            FittedBox(child: Text(i?.score ?? '-', style: st(60, 900, Colors.white, f: 'SofiaX', h: 1))),
            const SizedBox(height: 4),
            Text([if (i?.o != null) '${i!.o} ov'].join(', '), maxLines: 1, textAlign: TextAlign.center, style: st(14, 600, Colors.white)),
          ])),
          team(other),
        ]),
        const SizedBox(height: 12),
        Text(say.isEmpty && first != null ? '${m.sideOf(first).name} ${first.score}' : say, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: st(18.5, 800, gold, h: 1.15)),
        if (over.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Theme(data: themeOf(Pal.night), child: Wrap(spacing: 6, runSpacing: 6, alignment: WrapAlignment.center, children: [for (final b in over) BallChip(b, size: 26), for (var k = over.where((b) => b.legal).length; k < 6; k++) Container(width: 26, height: 26, decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0x1AFFFFFF), border: Border.all(color: const Color(0x66FFFFFF))))]))),
      ])))),
    ]))));
  }
}

class LeagueRail extends StatelessWidget {
  const LeagueRail({super.key});
  @override
  Widget build(BuildContext context) => SizedBox(height: 90 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.2), child: Fresh<List<League>>(load: (s) => s.leagues(), builder: (c, d, bad, again) {
        final l = (d ?? const <League>[]).where((x) => x.category == 'league').toList();
        return ListView.builder(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 14), itemCount: l.length, itemBuilder: (c, i) => LeagueDot(l[i], width: 84));
      }));
}

class LeagueDot extends StatelessWidget {
  final League l;
  final double? width;
  const LeagueDot(this.l, {super.key, this.width});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return SizedBox(width: width, child: Semantics(button: true, label: l.name, excludeSemantics: true, child: InkWell(borderRadius: BorderRadius.circular(18), onTap: () => openLeague(context, l), child: Column(children: [
      Stack(clipBehavior: Clip.none, children: [LeagueBall(l.short, size: 58), if (l.live > 0) Positioned(right: -1, top: -1, child: Container(width: 15, height: 15, decoration: BoxDecoration(color: cherry, shape: BoxShape.circle, border: Border.all(color: p.bg, width: 2.5))))]),
      const SizedBox(height: 6), Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: FittedBox(fit: BoxFit.scaleDown, child: Text(placeOf(l), maxLines: 1, style: st(13, 600, p.tx)))),
    ]))));
  }
}

String placeOf(League l) {
  const s = {'United Arab Emirates': 'UAE', 'United States': 'USA', 'West Indies': 'Caribbean'};
  if (const ['100', '100W', 'T20', 'SS', 'GSL'].contains(l.short)) return l.name;
  if (l.short == 'T10') return 'Abu Dhabi';
  final c = s[l.country] ?? l.country;
  return c.isEmpty ? l.name : (l.group == 'women' ? '$c women' : c);
}
