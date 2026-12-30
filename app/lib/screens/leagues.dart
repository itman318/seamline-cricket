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
  Widget build(BuildContext context) => Column(children: [
        Band(child: TopTitle('Leagues', actions: [RoundButton(Icons.search_rounded, tr(context, 'Search', 'Dhoondein'), () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen())))])),
        Expanded(child: Fresh<List<League>>(load: (s) => s.leagues(), every: 300, builder: (c, d, bad, again) {
          if (d == null) return ListView(padding: const EdgeInsets.only(top: 14), children: [bad ? Offline(again) : const Waiting()]);
          final big = <League>[], rest = <League>[], others = <League>[];
          for (final l in d) {
            if (l.category == 'league') (const ['PSL', 'IPL', 'BBL', 'BPL'].contains(l.short) && big.length < 4 ? big : rest).add(l);
            else if (l.category == 'other') others.add(l);
          }
          Widget pairs(List<League> l, Widget Function(League) f, double gap) => Column(children: [for (var i = 0; i < l.length; i += 2) Padding(padding: EdgeInsets.fromLTRB(16, 0, 16, gap), child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(child: f(l[i])), SizedBox(width: gap), Expanded(child: i + 1 < l.length ? f(l[i + 1]) : const SizedBox())])))]);
          return ListView(padding: const EdgeInsets.only(top: 14, bottom: navSpace), children: [
            if (bad) Offline(again, small: true),
            pairs(big, _Big.new, 10),
            Heading(tr(c, 'More leagues', 'Aur leagues')),
            pairs(rest, _Row.new, 8),
            if (others.isNotEmpty) ...[Heading(tr(c, 'Everything else', 'Baqi sab')), pairs(others, _Row.new, 8)],
          ]);
        })),
      ]);
}

/// The four biggest leagues, each a full tile of its own colour.
class _Big extends StatelessWidget {
  final League l;
  const _Big(this.l);
  @override
  Widget build(BuildContext context) {
    final c = leagueColors(l.short)[0], ink = inkOn(c), on = App.of(context).leagues.contains(l.id);
    return Material(color: c, borderRadius: BorderRadius.circular(18), clipBehavior: Clip.antiAlias, child: InkWell(onTap: () => openLeague(context, l), child: CustomPaint(painter: CornerSeam(ink.withValues(alpha: .45)), child: Padding(padding: const EdgeInsets.fromLTRB(14, 10, 12, 13), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(height: 24, child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [if (l.live > 0) const LivePill(bare: true) else if (on) Icon(Icons.check_circle_rounded, color: ink, size: 24)])),
      Text(l.short, maxLines: 1, textScaler: TextScaler.noScaling, style: hd(66, ink, w: 900, h: .9)), const SizedBox(height: 6),
      Text(l.name, maxLines: 3, overflow: TextOverflow.ellipsis, style: st(15.5, 700, ink, h: 1.15)),
    ])))));
  }
}

class _Row extends StatelessWidget {
  final League l;
  const _Row(this.l);
  @override
  Widget build(BuildContext context) => Panel(radius: 14, pad: const EdgeInsets.fromLTRB(10, 10, 8, 10), onTap: () => openLeague(context, l), child: Row(children: [LeagueCap(l, size: 42), const SizedBox(width: 10), Expanded(child: Text(l.name, maxLines: 3, overflow: TextOverflow.ellipsis, style: st(14.5, 700, Pal.of(context).tx, h: 1.15)))]));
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
    final l = widget.l, a = App.of(context), on = a.leagues.contains(l.id), c = leagueColors(l.short)[0], ink = inkOn(c);
    return Scaffold(body: Column(children: [
      Band(color: c, child: CustomPaint(painter: CornerSeam(ink.withValues(alpha: .4)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.fromLTRB(14, 8, 14, 0), child: Row(children: [RoundButton(Icons.arrow_back_rounded, tr(context, 'Back', 'Wapas'), () => Navigator.of(context).pop()), const Spacer(), FollowButton(on, () => a.toggle('leagues', l.id))])),
        Padding(padding: const EdgeInsets.fromLTRB(18, 12, 18, 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.short, textScaler: TextScaler.noScaling, maxLines: 1, style: hd(92, ink, w: 900, h: .88)), const SizedBox(height: 6),
          Text(l.name, style: st(20, 800, ink, h: 1.12)),
          if (l.country.isNotEmpty) Text([l.country, if (l.season.isNotEmpty) l.season].join(', '), style: st(15, 600, ink)),
        ])),
        Chips(['Live', tr(context, 'Upcoming', 'Agle'), tr(context, 'Results', 'Nataij'), tr(context, 'Table', 'Points table')], at, (i) => setState(() => at = i)), const SizedBox(height: 12),
      ]))),
      Expanded(child: ListView(padding: EdgeInsets.only(top: 14, bottom: 28 + MediaQuery.paddingOf(context).bottom), children: [
        if (at < 3) MatchList(key: ValueKey(at), when: const ['live', 'next', 'done'][at], league: l.id, showLeague: false) else StandingsPanel(l.id),
      ])),
    ]));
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
        return Column(children: [for (final g in groups.entries) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: Panel(pad: const EdgeInsets.fromLTRB(0, 8, 0, 4), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (title != null || g.key.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 4), child: Text(title ?? g.key, style: hd(28, Pal.of(c).tx, h: 1))),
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
    return FilledButton.icon(onPressed: onTap, icon: Icon(on ? Icons.check_rounded : Icons.add_rounded, size: 20), label: Text(on ? tr(context, 'Following', 'Follow hai') : tr(context, 'Follow', 'Follow karein'), style: st(15, 800, on ? p.tx : p.onAct)), style: FilledButton.styleFrom(backgroundColor: on ? p.chip : p.act, foregroundColor: on ? p.tx : p.onAct, minimumSize: const Size(48, 44), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))));
  }
}
