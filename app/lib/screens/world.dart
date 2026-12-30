import 'package:flutter/material.dart' hide Badge;
import '../app.dart';
import '../art.dart';
import '../flags.dart';
import '../widgets.dart';
import 'leagues.dart';
import 'search.dart';

const _first = ['Pakistan', 'India', 'Australia', 'England', 'New Zealand', 'South Africa', 'Sri Lanka', 'Bangladesh', 'Afghanistan', 'West Indies', 'Ireland', 'Zimbabwe', 'Nepal', 'Scotland', 'Netherlands', 'United Arab Emirates'];
String nice(String c) => const {'United Arab Emirates': 'UAE', 'United States': 'USA', 'Papua New Guinea': 'PNG'}[c] ?? c;

class WorldScreen extends StatefulWidget {
  const WorldScreen({super.key});
  @override
  State<WorldScreen> createState() => _WorldScreenState();
}

class _WorldScreenState extends State<WorldScreen> {
  int g = 0;
  bool all = false;
  static const groups = ['men', 'women', 'a', 'u19'];
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), a = App.of(context), rest = flagCodes.keys.where((c) => !_first.contains(c)).toList()..sort(), list = [..._first, if (all) ...rest], scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.3);
    return Column(children: [
      Band(child: Column(children: [
        TopTitle('International', actions: [RoundButton(Icons.search_rounded, tr(context, 'Search', 'Dhoondein'), () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen())))]),
        Chips([tr(context, 'Men', 'Men'), tr(context, 'Women', 'Women'), 'A teams', 'Under-19'], g, (i) => setState(() => g = i)), const SizedBox(height: 12),
      ])),
      Expanded(child: ListView(padding: const EdgeInsets.only(top: 16, bottom: navSpace), children: [
        GridView.count(crossAxisCount: 4, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 10), mainAxisSpacing: 6, crossAxisSpacing: 2, childAspectRatio: MediaQuery.sizeOf(context).width / 4 / (94 + 26 * (scale - 1)), children: [
          for (final c in list) Semantics(button: true, label: c, excludeSemantics: true, child: InkWell(borderRadius: BorderRadius.circular(14), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => TeamScreen(c, groups[g]))), child: Column(children: [
            const SizedBox(height: 3),
            Stack(clipBehavior: Clip.none, children: [Badge(c, c, size: 56), if (a.teams.contains(c)) Positioned(right: -4, top: -4, child: Container(width: 22, height: 22, decoration: BoxDecoration(color: p.act, shape: BoxShape.circle, border: Border.all(color: p.bg, width: 2)), child: Icon(Icons.check_rounded, size: 14, color: p.onAct)))]),
            const SizedBox(height: 6), Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: FittedBox(fit: BoxFit.scaleDown, child: Text(nice(c), maxLines: 1, style: st(14, 600, p.tx)))),
          ]))),
        ]),
        Center(child: TextButton(onPressed: () => setState(() => all = !all), child: Text(all ? tr(context, 'Show fewer', 'Kam dikhayein') : tr(context, 'All ${_first.length + rest.length} countries', 'Saare ${_first.length + rest.length} mulk'), style: st(16, 700, goldInk(p))))),
        Heading(tr(context, 'Live now', 'Abhi live')), MatchList(key: ValueKey('l$g'), cat: 'international', group: groups[g], emptyEn: 'No international is live', emptyUr: 'Abhi koi international live nahi'),
        Heading(tr(context, 'Coming up', 'Agle matches')), MatchList(key: ValueKey('n$g'), when: 'next', cat: 'international', group: groups[g], take: 12),
      ])),
    ]);
  }
}

class TeamScreen extends StatefulWidget {
  final String country, group;
  const TeamScreen(this.country, this.group, {super.key});
  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  int at = 0;
  @override
  Widget build(BuildContext context) {
    final a = App.of(context), c = widget.country, k = teamColors(c, c), ink = inkOn(k[0]);
    return Scaffold(body: Column(children: [
      Band(color: k[0], seam: false, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.fromLTRB(14, 8, 14, 0), child: Row(children: [RoundButton(Icons.arrow_back_rounded, tr(context, 'Back', 'Wapas'), () => Navigator.of(context).pop()), const Spacer(), FollowButton(a.teams.contains(c), () => a.toggle('teams', c))])),
        Padding(padding: const EdgeInsets.fromLTRB(18, 14, 18, 14), child: Row(children: [Badge(c, c, size: 64, bright: true), const SizedBox(width: 15), Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(c, maxLines: 1, style: hd(56, ink, w: 900, h: 1))))])),
        Chips(['Live', tr(context, 'Upcoming', 'Agle'), tr(context, 'Results', 'Nataij')], at, (i) => setState(() => at = i)), const SizedBox(height: 14),
        Container(height: 13, color: k[1], child: CustomPaint(painter: SeamLine(inkOn(k[1]).withValues(alpha: .6)))),
      ])),
      Expanded(child: ListView(padding: EdgeInsets.only(top: 14, bottom: 28 + MediaQuery.paddingOf(context).bottom), children: [
        MatchList(key: ValueKey(at), when: const ['live', 'next', 'done'][at], cat: 'international', team: c, group: widget.group),
      ])),
    ]));
  }
}
