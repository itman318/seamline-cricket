import 'package:flutter/material.dart' hide Badge;
import '../app.dart';
import '../art.dart';
import '../models.dart';
import '../widgets.dart';
import 'home.dart';

void openLeague(BuildContext c, League l) => Navigator.of(c).push(MaterialPageRoute(builder: (_) => LeagueScreen(l)));

/// A league's ball, with a red dot while one of its matches is on.
class LeagueMark extends StatelessWidget {
  final League l;
  final double size;
  const LeagueMark(this.l, {super.key, this.size = 36});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Stack(clipBehavior: Clip.none, children: [LeagueBall(l.short, size: size), if (l.live > 0) Positioned(right: size * .01, top: size * .01, child: Container(width: 11, height: 11, decoration: BoxDecoration(color: p.red, shape: BoxShape.circle, border: Border.all(color: p.bg, width: 2))))]);
  }
}

class LeaguesScreen extends StatelessWidget {
  const LeaguesScreen({super.key});
  @override
  Widget build(BuildContext context) => Column(children: [
        PageTop('Leagues', tools: [searchTool(context)]),
        Expanded(child: Fresh<List<League>>(load: (s) => s.leagues(), every: 300, builder: (c, d, bad, again) {
          if (d == null) return ListView(padding: const EdgeInsets.only(top: 6), children: [bad ? Offline(again) : const Waiting()]);
          final big = <League>[], rest = <League>[], others = <League>[];
          for (final l in d) {
            if (l.category == 'league') (const ['PSL', 'IPL', 'BBL', 'BPL'].contains(l.short) && big.length < 4 ? big : rest).add(l);
            else if (l.category == 'other') others.add(l);
          }
          Widget panel(List<League> l) => Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: Panel(pad: EdgeInsets.zero, child: Column(children: [for (final x in l) ...[if (x != l.first) Divider(height: 1, thickness: 1, indent: 64, color: Pal.of(c).line), _Row(x)]])));
          return ListView(padding: const EdgeInsets.only(top: 6, bottom: navSpace), children: [
            if (bad) Offline(again, small: true),
            for (var i = 0; i < big.length; i += 2) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: Row(children: [Expanded(child: _Tile(big[i])), const SizedBox(width: 10), Expanded(child: i + 1 < big.length ? _Tile(big[i + 1]) : const SizedBox())])),
            Heading(tr(c, 'More leagues', 'Aur leagues')), panel(rest),
            if (others.isNotEmpty) ...[Heading(tr(c, 'Everything else', 'Baqi sab')), panel(others)],
          ]);
        })),
      ]);
}

/// One of the four biggest leagues, with its ball rolling out of the corner.
class _Tile extends StatelessWidget {
  final League l;
  const _Tile(this.l);
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), k = bigText(context), on = App.of(context).leagues.contains(l.id);
    return SizedBox(height: 162 + 130 * (k - 1), child: Panel(pad: EdgeInsets.zero, onTap: () => openLeague(context, l), child: Stack(children: [
      Positioned(right: -30, bottom: -36, child: BallShot('red', size: 108, tint: leatherOf(l.short))),
      Padding(padding: const EdgeInsets.fromLTRB(16, 13, 12, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Expanded(child: Text(l.short, maxLines: 1, style: st(24, 400, p.tx))), if (l.live > 0) const LiveMark() else if (on) Icon(Icons.check_rounded, size: 20, color: p.mu)]), const SizedBox(height: 2),
        Text(twoLines(l.name), maxLines: 3, overflow: TextOverflow.ellipsis, style: st(14, 400, p.mu, h: 1.25)),
      ])),
    ])));
  }
}

class _Row extends StatelessWidget {
  final League l;
  const _Row(this.l);
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return InkWell(onTap: () => openLeague(context, l), child: Padding(padding: const EdgeInsets.fromLTRB(16, 11, 12, 11), child: Row(children: [
      LeagueBall(l.short, size: 34), const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: st(16, 400, p.tx, h: 1.2)), if (l.country.isNotEmpty) Text(l.country, maxLines: 1, overflow: TextOverflow.ellipsis, style: st(14, 400, p.mu, h: 1.35))])),
      if (l.live > 0) const LiveMark(), Icon(Icons.chevron_right_rounded, size: 21, color: p.mu),
    ])));
  }
}

/// The dark top of a league or a country: back, follow, its name, and a ball.
class NameTop extends StatelessWidget {
  final Widget name;
  final Widget follow;
  final Color? tint;
  const NameTop({super.key, required this.name, required this.follow, this.tint});
  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top, h = top + 184 + 70 * (bigText(context) - 1);
    return Stage(child: SizedBox(height: h, width: double.infinity, child: Stack(children: [
      Positioned.fill(child: BallGround(tint: tint, size: h * 1.1, right: -h * .46, top: h * .12, sky: top + 60)),
      Positioned(left: 8, right: 16, top: top + 6, child: Row(children: [Tool(Icons.arrow_back_rounded, tr(context, 'Back', 'Wapas'), () => Navigator.of(context).pop()), const Spacer(), follow])),
      Positioned(left: edge, right: 70, bottom: 20, child: name),
    ])));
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
    final l = widget.l, a = App.of(context), on = a.leagues.contains(l.id), p = Pal.night;
    return Scaffold(body: Column(children: [
      NameTop(tint: l.category == 'international' ? null : leatherOf(l.short), follow: FollowButton(on, () => a.toggle('leagues', l.id)), name: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(twoLines(l.name), maxLines: 3, overflow: TextOverflow.ellipsis, style: st(28, 400, p.tx, h: 1.12)),
        if (l.country.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text([l.country, if (l.season.isNotEmpty) l.season].join(', '), style: st(15, 400, p.mu))),
      ])),
      Tabs(['Live', tr(context, 'Upcoming', 'Agle'), tr(context, 'Results', 'Nataij'), tr(context, 'Table', 'Points table')], at, (i) => setState(() => at = i)),
      Expanded(child: ListView(padding: EdgeInsets.only(top: at == 0 || at == 3 ? 14 : 4, bottom: 28 + MediaQuery.paddingOf(context).bottom), children: [
        if (at < 3) MatchList(key: ValueKey(at), when: const ['live', 'next', 'done'][at], league: l.id) else StandingsPanel(l.id),
      ])),
    ]));
  }
}

class StandingsPanel extends StatelessWidget {
  final String id;
  final String? title;
  const StandingsPanel(this.id, {super.key, this.title});
  @override
  Widget build(BuildContext context) => Fresh<List<Standing>>(load: (s) => s.standings(id), every: 300, builder: (c, d, bad, again) {
        if (d == null) return bad ? Offline(again) : const Waiting();
        if (d.isEmpty) return Note(Icons.table_rows_outlined, tr(c, 'No table yet', 'Abhi points table nahi'), tr(c, 'It appears once the first matches are played.', 'Pehle matches ke baad yahan aa jayegi.'));
        final groups = <String, List<Standing>>{};
        for (final r in d) groups.putIfAbsent(r.group, () => []).add(r);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final g in groups.entries) ...[
          if (title != null || g.key.isNotEmpty) Heading(title ?? g.key),
          Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: Panel(pad: const EdgeInsets.symmetric(vertical: 3), child: PointsTable(g.value))),
        ]]);
      });
}

class FollowButton extends StatelessWidget {
  final bool on;
  final VoidCallback onTap;
  const FollowButton(this.on, this.onTap, {super.key});
  @override
  Widget build(BuildContext context) => Quiet(on ? tr(context, 'Following', 'Follow hai') : tr(context, 'Follow', 'Follow karein'), onTap, on: on);
}
