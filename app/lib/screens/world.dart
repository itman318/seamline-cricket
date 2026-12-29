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
    return Glow(color: const Color(0xFF18A06A), at: const Alignment(-.8, -1), child: SafeArea(bottom: false, child: Column(children: [
      TopTitle('International', actions: [RoundButton(Icons.search_rounded, tr(context, 'Search', 'Dhoondein'), () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen())))]),
      Chips([tr(context, 'Men', 'Men'), tr(context, 'Women', 'Women'), 'A teams', 'Under-19'], g, (i) => setState(() => g = i)),
      const SizedBox(height: 14),
      Expanded(child: ListView(padding: const EdgeInsets.only(bottom: navSpace), children: [
        GridView.count(crossAxisCount: 4, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 10), mainAxisSpacing: 6, crossAxisSpacing: 2, childAspectRatio: MediaQuery.sizeOf(context).width / 4 / (96 + 26 * (scale - 1)), children: [
          for (final c in list) Semantics(button: true, label: c, excludeSemantics: true, child: InkWell(borderRadius: BorderRadius.circular(18), onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => TeamScreen(c, groups[g]))), child: Column(children: [
            Stack(clipBehavior: Clip.none, children: [Badge(c, c, size: 57), if (a.teams.contains(c)) Positioned(right: -3, top: -3, child: Container(width: 22, height: 22, decoration: BoxDecoration(color: cherry, shape: BoxShape.circle, border: Border.all(color: p.bg, width: 2)), child: const Icon(Icons.check_rounded, size: 14, color: Colors.white)))]),
            const SizedBox(height: 6), Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: FittedBox(fit: BoxFit.scaleDown, child: Text(nice(c), maxLines: 1, style: st(13.5, 600, p.tx)))),
          ]))),
        ]),
        Center(child: TextButton(onPressed: () => setState(() => all = !all), child: Text(all ? tr(context, 'Show fewer', 'Kam dikhayein') : tr(context, 'All ${_first.length + rest.length} countries', 'Saare ${_first.length + rest.length} mulk'), style: st(15.5, 700, goldInk(p))))),
        Heading(tr(context, 'Live now', 'Abhi live')), MatchList(key: ValueKey('l$g'), cat: 'international', group: groups[g], emptyEn: 'No international is live', emptyUr: 'Abhi koi international live nahi'),
        Heading(tr(context, 'Coming up', 'Agle matches')), MatchList(key: ValueKey('n$g'), when: 'next', cat: 'international', group: groups[g], take: 12),
      ])),
    ])));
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
    final p = Pal.of(context), a = App.of(context), c = widget.country;
    return Scaffold(body: Glow(color: const Color(0xFF18A06A), child: SafeArea(bottom: false, child: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
      Padding(padding: const EdgeInsets.fromLTRB(14, 10, 16, 0), child: Row(children: [RoundButton(Icons.arrow_back_rounded, tr(context, 'Back', 'Wapas'), () => Navigator.of(context).pop()), const Spacer(), FollowButton(a.teams.contains(c), () => a.toggle('teams', c))])),
      const SizedBox(height: 6), Center(child: Badge(c, c, size: 92)), const SizedBox(height: 12), Text(c, textAlign: TextAlign.center, style: st(27, 800, p.tx)), const SizedBox(height: 16),
      Chips(['Live', tr(context, 'Upcoming', 'Agle'), tr(context, 'Results', 'Nataij')], at, (i) => setState(() => at = i)), const SizedBox(height: 14),
      MatchList(key: ValueKey(at), when: const ['live', 'next', 'done'][at], cat: 'international', team: c, group: widget.group),
    ]))));
  }
}
