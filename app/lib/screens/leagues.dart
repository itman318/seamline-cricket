import 'package:flutter/material.dart' hide Badge;
import '../app.dart';
import '../art.dart';
import '../models.dart';
import '../widgets.dart';
import 'home.dart';
import 'search.dart';

void openLeague(BuildContext c, League l) => Navigator.of(c).push(MaterialPageRoute(builder: (_) => LeagueScreen(l)));

class LeaguesScreen extends StatelessWidget {
  const LeaguesScreen({super.key});
  @override
  Widget build(BuildContext context) => Glow(color: const Color(0xFF3F6BE0), child: SafeArea(bottom: false, child: Column(children: [
        TopTitle('Leagues', actions: [RoundButton(Icons.search_rounded, tr(context, 'Search', 'Dhoondein'), () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen())))]),
        Expanded(child: Fresh<List<League>>(load: (s) => s.leagues(), every: 300, builder: (c, d, bad, again) {
          if (d == null) return ListView(children: [bad ? Offline(again) : const Waiting()]);
          final big = <League>[], rest = <League>[], others = <League>[];
          for (final l in d) {
            if (l.category == 'league') (const ['PSL', 'IPL', 'BBL', 'BPL'].contains(l.short) && big.length < 4 ? big : rest).add(l);
            else if (l.category == 'other') others.add(l);
          }
          final scale = MediaQuery.textScalerOf(c).scale(1).clamp(1.0, 1.3);
          return ListView(padding: const EdgeInsets.only(bottom: navSpace), children: [
            if (bad) Offline(again, small: true),
            GridView.count(crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 16), mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: MediaQuery.sizeOf(c).width / 2 / (168 + 100 * (scale - 1)), children: [for (final l in big) _Big(l)]),
            Heading(tr(c, 'More leagues', 'Aur leagues')),
            GridView.count(crossAxisCount: 4, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 12), mainAxisSpacing: 8, crossAxisSpacing: 4, childAspectRatio: MediaQuery.sizeOf(c).width / 4 / (96 + 26 * (scale - 1)), children: [for (final l in rest) LeagueDot(l)]),
            if (others.isNotEmpty) Heading(tr(c, 'Everything else', 'Baqi sab')),
            for (final l in others) ListTile(contentPadding: const EdgeInsets.symmetric(horizontal: 20), leading: LeagueBall(l.short, size: 40), title: Text(l.name, style: st(16, 600, Pal.of(c).tx)), trailing: l.live > 0 ? const LivePill() : Icon(Icons.chevron_right_rounded, color: Pal.of(c).mu), onTap: () => openLeague(c, l)),
          ]);
        })),
      ])));
}

class _Big extends StatelessWidget {
  final League l;
  const _Big(this.l);
  @override
  Widget build(BuildContext context) {
    final c = leagueColors(l.short), on = App.of(context).leagues.contains(l.id), base = Color.lerp(Pal.night.bg, c[0], .5)!, end = Color.lerp(Pal.night.bg, c[1], .75)!;
    return Material(color: Colors.transparent, child: Ink(decoration: BoxDecoration(borderRadius: BorderRadius.circular(26), border: Border.all(color: const Color(0x33FFFFFF)), gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [base, end])), child: InkWell(borderRadius: BorderRadius.circular(26), onTap: () => openLeague(context, l), child: Stack(children: [
      Positioned.fill(child: ClipRRect(borderRadius: BorderRadius.circular(26), child: const CustomPaint(painter: CornerSeam()))),
      Padding(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [LeagueBall(l.short, size: 54), const SizedBox(width: 6), Expanded(child: Align(alignment: Alignment.topRight, child: l.live > 0 ? const FittedBox(child: LivePill()) : on ? const Icon(Icons.check_circle_rounded, color: Color(0xCCFFFFFF), size: 25) : null))]),
        const Spacer(), Text(l.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: st(16.5, 800, Colors.white, h: 1.12)), const SizedBox(height: 3), Text(l.country, maxLines: 1, overflow: TextOverflow.ellipsis, style: st(13.5, 600, const Color(0xE6FFFFFF))),
      ])),
    ]))));
  }
}

class LeagueScreen extends StatefulWidget {
  final League l;
  const LeagueScreen(this.l, {super.key});
  @override
  State<LeagueScreen> createState() => _LeagueScreenState();
}

class _LeagueScreenState extends State<LeagueScreen> {
  int at = 0;
  @override
  Widget build(BuildContext context) {
    final l = widget.l, p = Pal.of(context), a = App.of(context), on = a.leagues.contains(l.id);
    return Scaffold(body: Glow(color: leagueColors(l.short)[0], child: SafeArea(bottom: false, child: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
      Padding(padding: const EdgeInsets.fromLTRB(14, 10, 16, 0), child: Row(children: [RoundButton(Icons.arrow_back_rounded, tr(context, 'Back', 'Wapas'), () => Navigator.of(context).pop()), const Spacer(), FollowButton(on, () => a.toggle('leagues', l.id))])),
      const SizedBox(height: 6), Center(child: LeagueBall(l.short, size: 92)), const SizedBox(height: 12),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: Text(l.name, textAlign: TextAlign.center, style: st(25, 800, p.tx, h: 1.12))),
      if (l.country.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text([l.country, if (l.season.isNotEmpty) l.season].join(', '), textAlign: TextAlign.center, style: st(15, 600, p.mu))),
      const SizedBox(height: 16),
      Chips(['Live', tr(context, 'Upcoming', 'Agle'), tr(context, 'Results', 'Nataij'), tr(context, 'Points table', 'Points table')], at, (i) => setState(() => at = i)),
      const SizedBox(height: 14),
      if (at < 3) MatchList(key: ValueKey(at), when: const ['live', 'next', 'done'][at], league: l.id, showLeague: false)
      else StandingsPanel(l.id),
    ]))));
  }
}

class StandingsPanel extends StatelessWidget {
  final String id;
  final String? title;
  final int top;
  const StandingsPanel(this.id, {super.key, this.title, this.top = 0});
  @override
  Widget build(BuildContext context) => Fresh<List<Standing>>(load: (s) => s.standings(id), every: 300, builder: (c, d, bad, again) {
        if (d == null) return bad ? Offline(again) : const Waiting();
        if (d.isEmpty) return Note(Icons.table_rows_rounded, tr(c, 'No table yet', 'Abhi points table nahi'), tr(c, 'It appears once the first matches are played.', 'Pehle matches ke baad yahan aa jayegi.'));
        final groups = <String, List<Standing>>{};
        for (final r in d) groups.putIfAbsent(r.group, () => []).add(r);
        return Column(children: [for (final g in groups.entries) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: Panel(pad: const EdgeInsets.fromLTRB(0, 14, 0, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (title != null || g.key.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Row(children: [Icon(Icons.emoji_events_outlined, color: goldInk(Pal.of(c)), size: 22), const SizedBox(width: 9), Expanded(child: Text(title ?? g.key, style: st(18, 800, Pal.of(c).tx)))])),
          PointsTable(g.value, top: top),
        ])))]);
      });
}

class FollowButton extends StatelessWidget {
  final bool on;
  final VoidCallback onTap;
  const FollowButton(this.on, this.onTap, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return FilledButton.icon(onPressed: onTap, icon: Icon(on ? Icons.check_rounded : Icons.add_rounded, size: 20), label: Text(on ? tr(context, 'Following', 'Follow hai') : tr(context, 'Follow', 'Follow karein'), style: st(15, 700, on ? p.tx : Colors.white)), style: FilledButton.styleFrom(backgroundColor: on ? p.chip : cherry, foregroundColor: on ? p.tx : Colors.white, minimumSize: const Size(48, 44)));
  }
}
