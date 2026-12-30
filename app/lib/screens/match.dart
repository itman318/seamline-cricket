import 'dart:math' as math;
import 'package:flutter/material.dart' hide Badge;
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../app.dart';
import '../art.dart';
import '../commentary.dart';
import '../models.dart';
import '../widgets.dart';
import 'graphs.dart';
import 'more.dart' show Segments;

class MatchScreen extends StatelessWidget {
  final String id;
  final Match? first;
  final int tab;
  const MatchScreen(this.id, {super.key, this.first, this.tab = 0});
  @override
  Widget build(BuildContext context) => Scaffold(body: Fresh<Match?>(
        load: (s) => s.match(id), every: first?.done == true ? 300 : App.of(context).info.poll,
        builder: (c, d, bad, again) {
          final m = d ?? first;
          if (m == null) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Band(child: Padding(padding: const EdgeInsets.fromLTRB(12, 6, 12, 6), child: Align(alignment: Alignment.centerLeft, child: RoundButton(Icons.arrow_back_rounded, tr(c, 'Back', 'Wapas'), () => Navigator.of(c).pop())))),
            Expanded(child: ListView(padding: const EdgeInsets.only(top: 14), children: [if (bad) Offline(again) else const Waiting()])),
          ]);
          return DefaultTabController(length: 5, initialIndex: tab, child: NestedScrollView(
            headerSliverBuilder: (c, _) => [SliverOverlapAbsorber(handle: NestedScrollView.sliverOverlapAbsorberHandleFor(c), sliver: _Head(m))],
            body: TabBarView(children: [
              _Tab('live', [if (bad) Offline(again, small: true), ..._live(c, m, d != null)]), _Commentary(m, d != null, bad ? again : null),
              _Tab('card', [Scorecard(m)]), _Tab('graphs', [Graphs(m)]), _Tab('info', _info(c, m)),
            ]),
          ));
        },
      ));
}

class _Tab extends StatelessWidget {
  final String name;
  final List<Widget> children;
  const _Tab(this.name, this.children);
  @override
  Widget build(BuildContext context) => CustomScrollView(key: PageStorageKey(name), slivers: [
        SliverOverlapInjector(handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context)),
        SliverPadding(padding: EdgeInsets.only(top: 14, bottom: 28 + MediaQuery.paddingOf(context).bottom), sliver: SliverList.list(children: children)),
      ]);
}

class _Head extends StatelessWidget {
  final Match m;
  const _Head(this.m);
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), o = Pal.on(p.band), a = App.of(context), i = m.now, scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.3), top = MediaQuery.paddingOf(context).top;
    final field = 182 + 60 * (scale - 1), say = situation(m, a.ui), tag = stateTag(m), chase = m.live && m.target != null, foot = i == null ? 0.0 : 66.0 + 44 * (scale - 1) + (chase ? 16 : 0), tall = 56 + field + foot + 48;
    final side = i == null ? m.home : m.sideOf(i), on = a.bells.contains(m.id);
    return SliverAppBar(
      pinned: true, expandedHeight: tall, collapsedHeight: 56, toolbarHeight: 56, backgroundColor: p.band, surfaceTintColor: Colors.transparent, automaticallyImplyLeading: false, titleSpacing: 12,
      systemOverlayStyle: SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.light, systemNavigationBarColor: Colors.transparent, systemNavigationBarContrastEnforced: false, systemNavigationBarIconBrightness: p.dark ? Brightness.light : Brightness.dark),
      flexibleSpace: LayoutBuilder(builder: (c, z) => Stack(clipBehavior: Clip.hardEdge, children: [
        Positioned(left: 0, right: 0, top: top + 56 - (tall + top - z.maxHeight), height: field + foot, child: ColoredBox(color: p.card, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Versus(m, height: field),
          if (i != null) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [if (tag != null) Padding(padding: const EdgeInsets.only(right: 11), child: tag), Expanded(child: Text(say, maxLines: 2, overflow: TextOverflow.ellipsis, style: st(say.length > 27 ? 17 : 19, 800, p.tx, h: 1.12)))]),
            if (chase) Padding(padding: const EdgeInsets.only(top: 10), child: ChaseBar(i.r / m.target!)),
          ]))),
        ]))),
        Positioned(left: 0, right: 0, top: 0, height: top + 56, child: ColoredBox(color: p.band)),
      ])),
      title: Theme(data: themeOf(o), child: LayoutBuilder(builder: (c, _) {
        final far = c.dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>(), min = far == null ? 1.0 : (far.currentExtent - far.minExtent) / math.max(1, far.maxExtent - far.minExtent);
        return Row(children: [
          RoundButton(Icons.arrow_back_rounded, tr(c, 'Back', 'Wapas'), () => Navigator.of(c).pop()), const SizedBox(width: 12),
          Expanded(child: AnimatedSwitcher(duration: still(c) ? Duration.zero : const Duration(milliseconds: 160), layoutBuilder: (w, old) => Stack(alignment: Alignment.centerLeft, children: [...old, if (w != null) w]), child: min < .4 && i != null
              ? Column(key: const ValueKey(1), crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [Text('${side.short} ${i.score}${i.o == null ? '' : ' (${i.o})'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: hd(26, o.tx, h: 1)), Text(say, maxLines: 1, overflow: TextOverflow.ellipsis, style: st(13.5, 600, o.mu))])
              : Text([m.title, if (m.venue.isNotEmpty) m.venue].join(', '), key: const ValueKey(2), maxLines: 2, overflow: TextOverflow.ellipsis, style: st(16, 800, o.tx, h: 1.1)))),
          const SizedBox(width: 10),
          RoundButton(on ? Icons.notifications_active_rounded : Icons.notifications_none_rounded, tr(c, 'Alerts', 'Alerts'), () => ring(c, m), ink: on ? brass : null), const SizedBox(width: 8),
          RoundButton(Icons.share_outlined, tr(c, 'Share', 'Share'), () => SharePlus.instance.share(ShareParams(text: shareText(m, a.ui)))),
        ]);
      })),
      bottom: PreferredSize(preferredSize: const Size.fromHeight(48), child: Material(color: p.card, child: TabBar(isScrollable: true, tabAlignment: TabAlignment.start, padding: const EdgeInsets.symmetric(horizontal: 7), labelPadding: const EdgeInsets.symmetric(horizontal: 11), labelStyle: st(16, 800, p.tx), unselectedLabelStyle: st(16, 600, p.mu), labelColor: p.tx, unselectedLabelColor: p.mu, indicatorColor: p.act, indicatorWeight: 3, dividerColor: p.line, tabs: const [Tab(text: 'Live', height: 47), Tab(text: 'Commentary', height: 47), Tab(text: 'Scorecard', height: 47), Tab(text: 'Graphs', height: 47), Tab(text: 'Info', height: 47)]))),
    );
  }
}

String shareText(Match m, Lang l) => ['${m.home.name} v ${m.away.name}', if (m.title.isNotEmpty) m.title, for (final i in m.innings) '${m.sideOf(i).name} ${i.score}${i.o == null ? '' : ' (${i.o})'}', situation(m, l)].where((e) => e.isNotEmpty).join('\n');

/// Runs added by the two at the crease and the balls they took, when every ball is known.
(int, int)? partnership(Innings i) {
  if (!i.complete || (i.w ?? 0) >= 10) return null;
  final k = i.balls.lastIndexWhere((b) => b.k == 'wicket'), l = i.balls.sublist(k + 1);
  return (l.fold(0, (a, b) => a + b.r), l.where((b) => b.legal).length);
}

List<Widget> _live(BuildContext c, Match m, bool loaded) {
  final p = Pal.of(c), i = m.now, app = App.of(c);
  if (i == null) {
    return [Note(Icons.schedule_rounded, tr(c, 'Starts ${dayOf(c, m.start) == 'Today' ? 'today' : dayOf(c, m.start) == 'Tomorrow' ? 'tomorrow' : dayOf(c, m.start)}, ${clockOf(m.start)}', '${dayOf(c, m.start)}, ${clockOf(m.start)} par shuru.'), tr(c, 'An alert comes 5 minutes before the start.', 'Pehli gend se 5 minute pehle alert.'), action: app.bells.contains(m.id) ? tr(c, 'Reminder is on', 'Yaad dilaya jayega') : tr(c, 'Remind me', 'Yaad dilana'), onAction: () => ring(c, m))];
  }
  final rr = m.requiredRate, cr = m.currentRate, pr = m.projected, stand = m.live ? partnership(i) : null, fall = i.falls.lastOrNull;
  final facts = [if (rr != null && m.live) (tr(c, 'Required rate', 'Darkar'), rr.toStringAsFixed(2)), if (cr != null) (tr(c, 'Run rate', 'Run rate'), cr.toStringAsFixed(2)), if (pr != null && m.live) (tr(c, 'Projected', 'Andaza'), '$pr'), if (m.target != null) ('Target', '${m.target}'), if (m.target == null && stand != null) (tr(c, 'Partnership', 'Partnership'), '${stand.$1}')];
  final batting = i.bat.where((x) => x.batting).toList(), lastBowler = i.balls.isEmpty ? null : i.balls.last.bowler, striker = m.status == 'live' ? _striker(i) : null;
  final b = i.bowl.where((x) => x.name == lastBowler).toList(), recent = i.balls.length > 14 ? i.balls.sublist(i.balls.length - 14) : i.balls;
  final lines = commentary(m, i, app.com).whereType<Line>().take(3).toList();
  Widget pace(String t, int at, int of) => Padding(padding: const EdgeInsets.only(top: 9), child: Row(children: [SizedBox(width: 44, child: Text(t, style: st(14.5, 600, p.mu))), Expanded(child: ChaseBar(at / of, color: t == 'Balls' || t == 'Gendein' ? p.dim : null)), SizedBox(width: 82, child: Text('$at of $of', textAlign: TextAlign.right, maxLines: 1, style: st(15, 700, p.tx, f: 'SofiaC')))]));
  return [
    if (facts.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(18, 2, 18, 16), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final (k, v) in facts.take(3)) Expanded(child: Padding(padding: const EdgeInsets.only(right: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(v, maxLines: 1, style: hd(38, p.tx, h: 1)), const SizedBox(height: 2), FittedBox(fit: BoxFit.scaleDown, child: Text(k, style: st(14, 600, p.mu)))])))])),
    if (recent.isNotEmpty) Container(height: 58, margin: const EdgeInsets.only(bottom: 14), color: p.card, child: ListView(scrollDirection: Axis.horizontal, reverse: true, padding: const EdgeInsets.symmetric(horizontal: 14), children: [
      for (var k = recent.length - 1; k >= 0; k--) ...[
        Center(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: BallChip(recent[k], size: 32, ring: k == recent.length - 1 && m.status == 'live'))),
        if (k > 0 && recent[k - 1].over != recent[k].over) Center(child: Container(margin: const EdgeInsets.symmetric(horizontal: 7), padding: const EdgeInsets.symmetric(horizontal: 7), decoration: BoxDecoration(border: Border(left: BorderSide(color: p.dim, width: 1.4))), child: Text('Over ${recent[k].over + 1}', style: st(14, 700, p.mu, f: 'SofiaC')))),
      ],
    ])),
    if (!loaded && i.bat.isEmpty) const Waiting(),
    if (batting.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: Panel(pad: const EdgeInsets.fromLTRB(16, 12, 16, 12), child: Column(children: [
      _row(c, 'Batting', const ['R', 'B', '4s', '6s', 'SR'], head: true), for (final x in batting.take(2)) _row(c, x.name, ['${x.r}', '${x.b}', '${x.f}', '${x.s}', x.sr], strong: 0, dot: x.name == striker),
      if (b.isNotEmpty) ...[Divider(color: p.line, height: 20), _row(c, 'Bowling', const ['O', 'M', 'R', 'W', 'Econ'], head: true), _row(c, b.first.name, [b.first.o, '${b.first.m}', '${b.first.r}', '${b.first.w}', b.first.econ], strong: 3)],
    ]))),
    if (m.live && (m.target != null || stand != null || fall != null)) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Panel(pad: const EdgeInsets.fromLTRB(16, 13, 16, 15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (m.target != null) ...[Text(tr(c, 'The chase', 'Chase'), style: hd(26, p.tx, h: 1)), pace(tr(c, 'Runs', 'Runs'), i.r, m.target!), pace(tr(c, 'Balls', 'Gendein'), i.legalBalls, m.limit * 6)],
      if (m.target != null && (stand != null || fall != null)) Divider(color: p.line, height: 26),
      if (stand != null) _fact(p, tr(c, 'Partnership', 'Partnership'), tr(c, '${stand.$1} off ${stand.$2} ${stand.$2 == 1 ? 'ball' : 'balls'}', '${stand.$2} gendon par ${stand.$1}')),
      if (stand != null && fall != null) const SizedBox(height: 7),
      if (fall != null) _fact(p, tr(c, 'Last wicket', 'Aakhri wicket'), '${fall.text}, at ${fall.score}'),
    ]))),
    if (lines.isNotEmpty) ...[
      Heading('Commentary', action: tr(c, 'See all', 'Saari'), onAction: () => DefaultTabController.of(c).animateTo(1)),
      for (final l in lines) CommentTile(l),
    ],
  ];
}

Widget _fact(Pal p, String k, String v) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 104, child: Text(k, style: st(15, 600, p.mu))), Expanded(child: Text(v, textAlign: TextAlign.right, style: st(15.5, 700, p.tx, h: 1.2)))]);

/// Who faces the next ball, worked out from the last one.
String? _striker(Innings i) {
  final at = i.bat.where((x) => x.batting).map((x) => x.name).toList();
  if (i.balls.isEmpty || at.length < 2) return at.firstOrNull;
  final b = i.balls.last, off = at.first == b.batter ? at[1] : at.first;
  if (b.k == 'wicket' || !at.contains(b.batter)) return null;
  final crossed = (b.k == 'wide' || b.k == 'noball' ? b.r - 1 : b.r).isOdd, end = b.legal && b.o.endsWith('.6');
  return crossed != end ? off : b.batter;
}

Widget _row(BuildContext c, String name, List<String> v, {bool head = false, int strong = -1, bool dot = false, String? sub, bool star = false}) {
  final p = Pal.of(c);
  const w = [38.0, 34.0, 29.0, 29.0, 50.0];
  return Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Flexible(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: head ? st(14, 600, p.mu) : st(16.5, 700, p.tx))), if (dot) Semantics(label: 'on strike', child: Padding(padding: const EdgeInsets.only(left: 6), child: Icon(Icons.sports_cricket, size: 16, color: goldInk(p))))]),
      if (sub != null && sub.isNotEmpty) Text(sub, style: st(14, 500, p.mu, h: 1.2)),
    ])),
    for (var i = 0; i < 5; i++) Container(width: w[i], padding: const EdgeInsets.only(left: 5), child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(v[i], style: head ? st(14, 600, p.mu) : (i == strong ? hd(25, star ? goldInk(p) : p.tx, h: 1) : st(16.5, 600, p.mu, f: 'SofiaC'))))),
  ]));
}

/// One ball. Wickets, fours and sixes take a whole block of their colour, so the turning points stand out while scrolling.
class CommentTile extends StatelessWidget {
  final Line l;
  const CommentTile(this.l, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), b = l.ball, big = b.k == 'wicket' || b.k == 'run' && (b.r == 4 || b.r == 6);
    if (big) {
      final c = b.k == 'wicket' ? cherry : (b.r == 6 ? brass : sky), ink = inkOn(c), word = l.head.replaceAll('!', '');
      return Padding(padding: const EdgeInsets.fromLTRB(16, 3, 16, 9), child: Container(decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(16)), padding: const EdgeInsets.fromLTRB(16, 11, 16, 13), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(word, style: hd(40, ink, w: 900, h: 1)))), Text(b.o, style: hd(26, ink, h: 1))]),
        const SizedBox(height: 2), Text(l.text, style: st(16, 600, ink, h: 1.28)),
        if (l.extra != null) Padding(padding: const EdgeInsets.only(top: 5), child: Text(l.extra!, style: st(16, 800, ink, h: 1.25))),
      ])));
    }
    return Padding(padding: const EdgeInsets.fromLTRB(18, 7, 18, 9), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 42, child: Padding(padding: const EdgeInsets.only(top: 4), child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(b.o, style: hd(22, p.mu, w: 700, h: 1))))),
      BallChip(b, size: 30), const SizedBox(width: 13),
      Expanded(child: Padding(padding: const EdgeInsets.only(top: 4), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(l.text, style: st(16, 500, p.tx, h: 1.3)),
        if (l.extra != null) Padding(padding: const EdgeInsets.only(top: 3), child: Text(l.extra!, style: st(15.5, 700, goldInk(p), h: 1.25))),
      ]))),
    ]));
  }
}

class _Commentary extends StatefulWidget {
  final Match m;
  final bool loaded;
  final Future<void> Function()? again;
  const _Commentary(this.m, this.loaded, this.again);
  @override
  State<_Commentary> createState() => _CommentaryState();
}

class _CommentaryState extends State<_Commentary> {
  int f = 0;
  int? pick;
  @override
  Widget build(BuildContext context) {
    final m = widget.m, a = App.of(context), p = Pal.of(context), at = [for (var i = 0; i < m.innings.length; i++) if (m.innings[i].balls.isNotEmpty) i], i = pick != null && at.contains(pick) ? pick! : at.lastOrNull;
    final all = i == null || !widget.loaded ? const <Object>[] : commentary(m, m.innings[i], a.com);
    final list = switch (f) { 1 => all.where((x) => x is Line && x.ball.k == 'wicket'), 2 => all.where((x) => x is Line && x.ball.k == 'run' && x.ball.r == 4), 3 => all.where((x) => x is Line && x.ball.k == 'run' && x.ball.r == 6), 4 => all.whereType<OverEnd>(), _ => all }.toList();
    final top = <Widget>[
      if (widget.again != null) Offline(widget.again!, small: true),
      if (AppState.languages) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: Segments<Lang>(const [(Lang.ur, 'Roman Urdu'), (Lang.en, 'English')], a.com, (v) => a.com = v)),
      if (at.length > 1) Padding(padding: const EdgeInsets.only(bottom: 8), child: Chips([for (final k in at) '${m.sideOf(m.innings[k]).short} ${m.innings[k].score}'], at.indexOf(i!), (k) => setState(() => pick = at[k]))),
      Chips([tr(context, 'All', 'Sab'), 'Wickets', tr(context, 'Fours', 'Chaukay'), tr(context, 'Sixes', 'Chhakkay'), 'Overs'], f, (v) => setState(() => f = v)), const SizedBox(height: 12),
      if (!widget.loaded) const Waiting()
      else if (all.isEmpty) Note(Icons.chat_bubble_outline_rounded, tr(context, 'No ball by ball here', 'Ball by ball mojood nahi'), m.innings.isEmpty ? tr(context, 'It starts with the first ball.', 'Pehli gend se shuru hogi.') : tr(context, 'The scorecard has what came in for this match.', 'Is match ka scorecard dekh lein.'))
      else if (list.isEmpty) Padding(padding: const EdgeInsets.all(28), child: Text(tr(context, 'None in this innings yet.', 'Is innings mein abhi koi nahi.'), textAlign: TextAlign.center, style: st(15.5, 600, p.mu))),
    ];
    return CustomScrollView(key: const PageStorageKey('com'), slivers: [
      SliverOverlapInjector(handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context)),
      SliverPadding(padding: EdgeInsets.only(top: 14, bottom: 28 + MediaQuery.paddingOf(context).bottom), sliver: SliverList.builder(itemCount: top.length + list.length, itemBuilder: (c, k) {
        if (k < top.length) return top[k];
        final x = list[k - top.length];
        return x is Line ? CommentTile(x) : _Over(x as OverEnd);
      })),
    ]);
  }
}

class _Over extends StatelessWidget {
  final OverEnd o;
  const _Over(this.o);
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), s = st(15, 600, p.mu);
    final runs = '${o.runs} ${o.runs == 1 ? 'run' : 'runs'}${o.wickets > 0 ? ', ${o.wickets} ${o.wickets == 1 ? 'wicket' : 'wickets'}' : ''}';
    return Container(margin: const EdgeInsets.only(top: 6, bottom: 12), color: p.card, padding: const EdgeInsets.fromLTRB(18, 13, 18, 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(App.of(context).com == Lang.ur ? 'Over ${o.over} mukammal' : 'End of over ${o.over}', style: hd(28, p.tx, h: 1.05)), Text(runs, style: st(15.5, 700, goldInk(p)))])),
        if (o.score.isNotEmpty) Text(o.score, style: hd(40, p.tx, w: 900, h: 1)),
      ]),
      const SizedBox(height: 10), Wrap(spacing: 6, runSpacing: 6, children: [for (final b in o.balls) BallChip(b, size: 29)]), const SizedBox(height: 11),
      Wrap(spacing: 18, runSpacing: 3, children: [for (final b in o.batters) Text(b, style: s), Text(o.bowler, style: s)]),
    ]));
  }
}

class Scorecard extends StatefulWidget {
  final Match m;
  const Scorecard(this.m, {super.key});
  @override
  State<Scorecard> createState() => _ScorecardState();
}

class _ScorecardState extends State<Scorecard> {
  int? pick;
  @override
  Widget build(BuildContext context) {
    final m = widget.m, p = Pal.of(context);
    if (m.innings.isEmpty) return Note(Icons.receipt_long_outlined, tr(context, 'No scorecard yet', 'Abhi scorecard nahi'), tr(context, 'It fills in once play starts.', 'Khel shuru hote hi aa jayega.'));
    final k = (pick ?? m.innings.length - 1).clamp(0, m.innings.length - 1), i = m.innings[k], xi = i.home ? m.homeXi : m.awayXi, yet = xi.where((n) => !i.bat.any((b) => b.name == n)).toList();
    final (hc, ac) = versus(m.home, m.away);
    final c = i.home ? hc : ac, ink = inkOn(c), side = m.sideOf(i), best = i.bat.fold(29, (a, b) => math.max(a, b.r)), haul = i.bowl.fold(2, (a, b) => math.max(a, b.w));
    Widget box(List<Widget> w, {Widget? head}) => Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: Panel(pad: EdgeInsets.zero, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [if (head != null) head, Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 13), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: w))])));
    List<Widget> split(List<Widget> r) => [for (final x in r) ...[Divider(color: p.line, height: 9), x]];
    return Column(children: [
      if (m.innings.length > 1) ...[Chips([for (final x in m.innings) '${m.sideOf(x).short}${m.of(x.home).length > 1 ? ' ${x.n == 1 ? '1st' : '2nd'}' : ''}  ${x.score}'], k, (v) => setState(() => pick = v)), const SizedBox(height: 12)],
      if (i.bat.isEmpty) Note(Icons.receipt_long_outlined, tr(context, 'No player details here', 'Khilariyon ki tafseel nahi aayi'), tr(context, 'Only the total has come in for this innings.', 'Is innings ka sirf total mila hai.'))
      else box(head: Container(color: c, padding: const EdgeInsets.fromLTRB(16, 11, 16, 11), child: Row(children: [Badge.side(side, size: 32, bright: true), const SizedBox(width: 11), Expanded(child: Text(side.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: st(17.5, 800, ink, h: 1.1))), Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(i.score, style: hd(40, ink, w: 900, h: .95)), if (i.o != null) Text('${i.o} overs', style: st(14, 700, ink))])])), [
        _row(context, 'Batting', const ['R', 'B', '4s', '6s', 'SR'], head: true), ...split([for (final b in i.bat) _row(context, b.name, ['${b.r}', '${b.b}', '${b.f}', '${b.s}', b.sr], strong: 0, star: b.r == best, sub: b.batting && m.status == 'live' && k == m.innings.length - 1 ? tr(context, 'batting', 'batting') : b.how)]),
        Divider(color: p.line, height: 17), Row(children: [Expanded(child: Text('Extras${i.extrasText.isEmpty ? '' : ' (${i.extrasText})'}', style: st(15.5, 600, p.mu))), Text('${i.extras}', style: hd(23, p.tx, h: 1))]),
        if (yet.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text('${tr(context, 'Yet to bat', 'Batting baqi')}: ${yet.join(', ')}', style: st(15, 500, p.mu, h: 1.35))),
      ]),
      if (i.bowl.isNotEmpty) box([_row(context, 'Bowling', const ['O', 'M', 'R', 'W', 'Econ'], head: true), ...split([for (final b in i.bowl) _row(context, b.name, [b.o, '${b.m}', '${b.r}', '${b.w}', b.econ], strong: 3, star: b.w == haul)])]),
      if (i.falls.isNotEmpty) box([const SizedBox(height: 3), Text(tr(context, 'Fall of wickets', 'Wickets kab giri'), style: hd(26, p.tx, h: 1)), const SizedBox(height: 8), for (final f in i.falls) Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [SizedBox(width: 78, child: Text(f.score, style: hd(23, p.tx, h: 1))), Expanded(child: Text(f.text, style: st(15.5, 600, p.mu))), Text('${f.over} ov', style: st(15, 600, p.mu, f: 'SofiaC'))]))]),
    ]);
  }
}

List<Widget> _info(BuildContext c, Match m) {
  final p = Pal.of(c);
  final (hc, ac) = versus(m.home, m.away);
  Widget line(String k, String v) => v.isEmpty ? const SizedBox.shrink() : Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 112, child: Text(k, style: st(15.5, 600, p.mu))), Expanded(child: Text(v, style: st(16, 700, p.tx, h: 1.25)))]));
  Widget xi(Side s, List<String> l, Color k) => Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Container(color: k, constraints: const BoxConstraints(minHeight: 60), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), child: Row(children: [Badge.side(s, size: 28, bright: true), const SizedBox(width: 9), Expanded(child: Text(s.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: st(16, 800, inkOn(k), h: 1.08)))])),
    const SizedBox(height: 8), for (final n in l) Padding(padding: const EdgeInsets.fromLTRB(14, 6, 8, 6), child: Text(n, maxLines: 1, overflow: TextOverflow.ellipsis, style: st(16, 600, p.tx))), const SizedBox(height: 10),
  ]));
  return [
    Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: Panel(pad: const EdgeInsets.fromLTRB(16, 9, 16, 9), child: Column(children: [
      line(tr(c, 'League', 'League'), m.league), line(tr(c, 'Match', 'Match'), [m.round, m.type].where((e) => e.isNotEmpty).join(', ')), line(tr(c, 'Starts', 'Waqt'), '${dayOf(c, m.start)}, ${clockOf(m.start)}'), line(tr(c, 'Ground', 'Ground'), m.venue), line('Toss', m.toss), line(tr(c, 'Player of the match', 'Behtareen khilari'), m.potm),
    ]))),
    if (m.homeXi.isNotEmpty || m.awayXi.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Panel(pad: EdgeInsets.zero, child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [xi(m.home, m.homeXi, hc), Container(width: 1, color: p.line), xi(m.away, m.awayXi, ac)])))),
  ];
}
