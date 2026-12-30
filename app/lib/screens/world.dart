import 'package:flutter/material.dart' hide Badge;
import '../app.dart';
import '../art.dart';
import '../flags.dart';
import '../widgets.dart';
import 'leagues.dart';
import 'home.dart';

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
      PageTop('International', tools: [searchTool(context)]),
      Tabs([tr(context, 'Men', 'Men'), tr(context, 'Women', 'Women'), 'A teams', 'Under-19'], g, (i) => setState(() => g = i)),
      Expanded(child: ListView(padding: const EdgeInsets.only(top: 18, bottom: navSpace), children: [
        GridView.count(crossAxisCount: 4, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 10), mainAxisSpacing: 8, crossAxisSpacing: 2, childAspectRatio: (MediaQuery.sizeOf(context).width - 26) / 4 / (84 + 24 * (scale - 1)), children: [
          for (final c in list) Semantics(button: true, label: c, excludeSemantics: true, child: InkWell(borderRadius: BorderRadius.circular(14), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => TeamScreen(c, groups[g]))), child: Column(children: [
            const SizedBox(height: 3),
            Stack(clipBehavior: Clip.none, children: [Badge(c, c, size: 46), if (a.teams.contains(c)) Positioned(right: -5, top: -4, child: Container(width: 20, height: 20, decoration: BoxDecoration(color: p.tx, shape: BoxShape.circle, border: Border.all(color: p.bg, width: 2)), child: Icon(Icons.check_rounded, size: 12, color: p.bg)))]),
            const SizedBox(height: 8), Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: FittedBox(fit: BoxFit.scaleDown, child: Text(nice(c), maxLines: 1, style: st(14, 400, p.tx)))),
          ]))),
        ]),
        Center(child: TextButton(onPressed: () => setState(() => all = !all), child: Text(all ? tr(context, 'Show fewer', 'Kam dikhayein') : tr(context, 'All ${_first.length + rest.length} countries', 'Saare ${_first.length + rest.length} mulk'), style: st(15, 400, p.mu)))),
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
    final a = App.of(context), c = widget.country;
    return Scaffold(body: Column(children: [
      NameTop(follow: FollowButton(a.teams.contains(c), () => a.toggle('teams', c)), name: Row(children: [Badge(c, c, size: 48), const SizedBox(width: 16), Expanded(child: Text(twoLines(c), maxLines: 2, overflow: TextOverflow.ellipsis, style: st(28, 400, Pal.night.tx, h: 1.12)))])),
      Tabs(['Live', tr(context, 'Upcoming', 'Agle'), tr(context, 'Results', 'Nataij')], at, (i) => setState(() => at = i)),
      Expanded(child: ListView(padding: EdgeInsets.only(top: 4, bottom: 28 + MediaQuery.paddingOf(context).bottom), children: [
        MatchList(key: ValueKey(at), when: const ['live', 'next', 'done'][at], cat: 'international', team: c, group: widget.group),
      ])),
    ]));
  }
}
