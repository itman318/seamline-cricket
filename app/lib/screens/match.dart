import 'dart:math' as math;
import 'package:flutter/material.dart' hide Badge;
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
            SafeArea(bottom: false, child: Padding(padding: const EdgeInsets.fromLTRB(8, 6, 12, 6), child: Align(alignment: Alignment.centerLeft, child: Tool(Icons.arrow_back_rounded, tr(c, 'Back', 'Wapas'), () => Navigator.of(c).pop())))),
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
    final p = Pal.of(context), o = Pal.night, a = App.of(context), i = m.now, top = MediaQuery.paddingOf(context).top;
    final room = Board.room(context, m), say = situation(m, a.ui), tall = 56 + room + 48, side = i == null ? m.home : m.sideOf(i), on = a.bells.contains(m.id), ball = (room + 56) * 1.12;
    return SliverAppBar(
      pinned: true, expandedHeight: tall, collapsedHeight: 56, toolbarHeight: 56, backgroundColor: stage, surfaceTintColor: Colors.transparent, automaticallyImplyLeading: false, titleSpacing: 8, systemOverlayStyle: bars(true, p.dark),
      flexibleSpace: LayoutBuilder(builder: (c, z) {
        final gone = tall + top - z.maxHeight, seen = (1 - gone / math.max(1, room)).clamp(0.0, 1.0);
        return Theme(data: themeOf(o), child: Stack(clipBehavior: Clip.hardEdge, children: [
          Positioned(left: 0, right: 0, top: 0, height: top + 56 + room, child: BallGround(kind: ballFor(m), size: ball, right: -ball * .44, top: top + 22 - gone * .6, sky: top + 78, fade: Curves.easeIn.transform(seen) * (m.done ? .8 : 1))),
          Positioned(left: 0, right: 0, top: top + 56 - gone, height: room, child: Opacity(opacity: Curves.easeIn.transform(seen), child: Board(m))),
        ]));
      }),
      title: Theme(data: themeOf(o), child: LayoutBuilder(builder: (c, _) {
        final far = c.dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>(), min = far == null ? 1.0 : (far.currentExtent - far.minExtent) / math.max(1, far.maxExtent - far.minExtent);
        return Row(children: [
          Tool(Icons.arrow_back_rounded, tr(c, 'Back', 'Wapas'), () => Navigator.of(c).pop()), const SizedBox(width: 6),
          Expanded(child: AnimatedSwitcher(duration: still(c) ? Duration.zero : const Duration(milliseconds: 160), layoutBuilder: (w, old) => Stack(alignment: Alignment.centerLeft, children: [...old, if (w != null) w]), child: min < .35 && i != null
              ? Column(key: const ValueKey(1), crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [Text('${side.short} ${i.score}${i.o == null ? '' : '  (${i.o})'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: st(17, 500, o.tx, h: 1.2)), Text(say, maxLines: 1, overflow: TextOverflow.ellipsis, style: st(13, 400, o.mu, h: 1.25))])
              : Text([m.title, if (m.venue.isNotEmpty) m.venue].join(', '), key: const ValueKey(2), maxLines: 2, overflow: TextOverflow.ellipsis, style: st(16, 400, o.tx, h: 1.2)))),
          Tool(on ? Icons.notifications_active_rounded : Icons.notifications_none_rounded, tr(c, 'Alerts', 'Alerts'), () => ring(c, m)),
          Tool(Icons.ios_share_rounded, tr(c, 'Share', 'Share'), () => SharePlus.instance.share(ShareParams(text: shareText(m, a.ui)))),
        ]);
      })),
      bottom: PreferredSize(preferredSize: const Size.fromHeight(48), child: Material(color: p.bg, child: TabBar(isScrollable: true, tabAlignment: TabAlignment.start, padding: const EdgeInsets.symmetric(horizontal: edge - 12), labelPadding: const EdgeInsets.symmetric(horizontal: 12), labelStyle: st(16, 500, p.tx), unselectedLabelStyle: st(16, 400, p.mu), labelColor: p.tx, unselectedLabelColor: p.mu, indicatorColor: p.tx, indicatorWeight: 1.6, indicatorSize: TabBarIndicatorSize.label, dividerColor: p.line, tabs: const [Tab(text: 'Live', height: 46), Tab(text: 'Commentary', height: 46), Tab(text: 'Scorecard', height: 46), Tab(text: 'Graphs', height: 46), Tab(text: 'Info', height: 46)]))),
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
    return [Note(Icons.schedule_rounded, tr(c, 'Play has not started', '${startsAt(c, m)} par shuru.'), tr(c, 'An alert comes 5 minutes before the start.', 'Pehli gend se 5 minute pehle alert.'), action: app.bells.contains(m.id) ? tr(c, 'Reminder is on', 'Yaad dilaya jayega') : tr(c, 'Remind me', 'Yaad dilana'), onAction: () => ring(c, m))];
  }
  final rr = m.requiredRate, cr = m.currentRate, pr = m.projected, stand = m.live ? partnership(i) : null, fall = i.falls.lastOrNull;
  final facts = [if (rr != null && m.live) (tr(c, 'Required rate', 'Darkar'), rr.toStringAsFixed(2)), if (cr != null) (tr(c, 'Run rate', 'Run rate'), cr.toStringAsFixed(2)), if (pr != null && m.live) (tr(c, 'Projected', 'Andaza'), '$pr'), if (m.target != null) ('Target', '${m.target}'), if (m.target == null && stand != null) (tr(c, 'Partnership', 'Partnership'), '${stand.$1}')];
  final batting = i.bat.where((x) => x.batting).toList(), lastBowler = i.balls.isEmpty ? null : i.balls.last.bowler, striker = m.status == 'live' ? _striker(i) : null;
  final b = i.bowl.where((x) => x.name == lastBowler).toList(), recent = i.balls.length > 14 ? i.balls.sublist(i.balls.length - 14) : i.balls;
  final lines = commentary(m, i, app.com).whereType<Line>().take(3).toList();
  Widget pace(String t, int at, int of) => Padding(padding: const EdgeInsets.only(top: 11), child: Row(children: [SizedBox(width: 44, child: Text(t, maxLines: 1, style: st(14, 400, p.mu))), Expanded(child: ChaseBar(at / of, color: t == 'Balls' || t == 'Gendein' ? p.mu : null)), SizedBox(width: 92, child: Text('$at of $of', textAlign: TextAlign.right, maxLines: 1, style: st(14.5, 400, p.tx)))]));
  return [
    if (facts.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(edge, 4, 12, 18), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final (k, v) in facts.take(3)) Expanded(child: Padding(padding: const EdgeInsets.only(right: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(v, maxLines: 1, style: st(24, 400, p.tx, h: 1.2).copyWith(fontFeatures: const [FontFeature.proportionalFigures()])), const SizedBox(height: 2), FittedBox(fit: BoxFit.scaleDown, child: Text(k, style: st(14, 400, p.mu)))])))])),
    if (recent.isNotEmpty) Container(height: 56, margin: const EdgeInsets.only(bottom: 16), decoration: BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: p.line))), child: ListView(scrollDirection: Axis.horizontal, reverse: true, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
      for (var k = recent.length - 1; k >= 0; k--) ...[
        Center(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: BallChip(recent[k], size: 28))),
        if (k > 0 && recent[k - 1].over != recent[k].over) Center(child: Container(margin: const EdgeInsets.symmetric(horizontal: 7), padding: const EdgeInsets.only(left: 11), decoration: BoxDecoration(border: Border(left: BorderSide(color: p.mu.withValues(alpha: .5)))), child: Text('Over ${recent[k].over + 1}', style: st(13.5, 400, p.mu)))),
      ],
    ])),
    if (!loaded && i.bat.isEmpty) const Waiting(),
    if (batting.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: Panel(pad: const EdgeInsets.fromLTRB(16, 12, 16, 12), child: Column(children: [
      _row(c, 'Batting', const ['R', 'B', '4s', '6s', 'SR'], head: true), for (final x in batting.take(2)) _row(c, x.name, ['${x.r}', '${x.b}', '${x.f}', '${x.s}', x.sr], strong: 0, dot: x.name == striker),
      if (b.isNotEmpty) ...[Divider(color: p.line, height: 21, thickness: 1), _row(c, 'Bowling', const ['O', 'M', 'R', 'W', 'Econ'], head: true), _row(c, b.first.name, [b.first.o, '${b.first.m}', '${b.first.r}', '${b.first.w}', b.first.econ], strong: 3)],
    ]))),
    if (m.live && (m.target != null || stand != null || fall != null)) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Panel(pad: const EdgeInsets.fromLTRB(16, 14, 16, 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (m.target != null) ...[Text(tr(c, 'The chase', 'Chase'), style: st(16, 500, p.tx)), pace(tr(c, 'Runs', 'Runs'), i.r, m.target!), pace(tr(c, 'Balls', 'Gendein'), i.legalBalls, m.limit * 6)],
      if (m.target != null && (stand != null || fall != null)) Divider(color: p.line, height: 29, thickness: 1),
      if (stand != null) _fact(p, tr(c, 'Partnership', 'Partnership'), tr(c, '${stand.$1} off ${stand.$2} ${stand.$2 == 1 ? 'ball' : 'balls'}', '${stand.$2} gendon par ${stand.$1}')),
      if (stand != null && fall != null) const SizedBox(height: 9),
      if (fall != null) _fact(p, tr(c, 'Last wicket', 'Aakhri wicket'), '${fall.text}, at ${fall.score}'),
    ]))),
    if (lines.isNotEmpty) ...[
      Heading('Commentary', action: tr(c, 'See all', 'Saari'), onAction: () => DefaultTabController.of(c).animateTo(1)),
      for (final l in lines) CommentTile(l),
    ],
  ];
}

Widget _fact(Pal p, String k, String v) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 104, child: Text(k, style: st(15, 400, p.mu))), Expanded(child: Text(v, textAlign: TextAlign.right, style: st(15, 400, p.tx, h: 1.25)))]);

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
  final tight = MediaQuery.sizeOf(c).width / bigText(c) < 290;
  const w = [38.0, 36.0, 30.0, 30.0, 52.0];
  return Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Flexible(child: Text(name, maxLines: tight ? 2 : 1, overflow: TextOverflow.ellipsis, style: head ? st(13.5, 400, p.mu) : st(15.5, star || dot ? 500 : 400, p.tx))), if (dot && !tight) Semantics(label: 'on strike', child: Padding(padding: const EdgeInsets.only(left: 6), child: Icon(Icons.sports_cricket, size: 14, color: p.mu)))]),
      if (sub != null && sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 1), child: Text(sub, style: st(13.5, 400, p.mu, h: 1.3))),
    ])),
    for (var i = 0; i < 5; i++) Container(width: w[i], padding: const EdgeInsets.only(left: 5), child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: Text(v[i], style: head ? st(13.5, 400, p.mu) : st(15.5, i == strong ? 500 : 400, i == strong ? p.tx : p.mu)))),
  ]));
}

/// One ball. Fours, sixes and wickets get a word of their own above the line; colour is left to the ball mark, and to wickets.
class CommentTile extends StatelessWidget {
  final Line l;
  const CommentTile(this.l, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), b = l.ball, out = b.k == 'wicket', big = out || b.k == 'run' && (b.r == 4 || b.r == 6), word = l.head.replaceAll('!', '');
    return Padding(padding: const EdgeInsets.fromLTRB(edge, 10, edge, 10), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 40 * bigText(context), child: Padding(padding: const EdgeInsets.only(top: 4), child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(b.o, style: st(14.5, 400, p.mu))))),
      BallChip(b), const SizedBox(width: 14),
      Expanded(child: Padding(padding: const EdgeInsets.only(top: 3), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (big) Padding(padding: const EdgeInsets.only(bottom: 3), child: Text('${word[0]}${word.substring(1).toLowerCase()}', style: st(17, 500, out ? p.red : p.tx, h: 1.2))),
        Text(l.text, style: st(15.5, 400, big ? p.mu : p.tx, h: 1.4)),
        if (l.extra != null) Padding(padding: const EdgeInsets.only(top: 3), child: Text(l.extra!, style: st(15, 400, big ? p.tx : p.mu, h: 1.35))),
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
      else if (list.isEmpty) Padding(padding: const EdgeInsets.all(28), child: Text(tr(context, 'None in this innings yet.', 'Is innings mein abhi koi nahi.'), textAlign: TextAlign.center, style: st(15.5, 400, p.mu))),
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
    final p = Pal.of(context), s = st(14, 400, p.mu);
    final runs = '${o.runs} ${o.runs == 1 ? 'run' : 'runs'}${o.wickets > 0 ? ', ${o.wickets} ${o.wickets == 1 ? 'wicket' : 'wickets'}' : ''}';
    return Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: Panel(pad: const EdgeInsets.fromLTRB(16, 13, 16, 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(App.of(context).com == Lang.ur ? 'Over ${o.over} mukammal' : 'End of over ${o.over}', style: st(16, 500, p.tx)), const SizedBox(height: 2), Text(runs, style: s)])),
        if (o.score.isNotEmpty) Text(o.score, style: st(24, 400, p.tx, h: 1.1)),
      ]),
      const SizedBox(height: 11), Wrap(spacing: 6, runSpacing: 6, children: [for (final b in o.balls) BallChip(b, size: 25)]), const SizedBox(height: 11),
      Wrap(spacing: 18, runSpacing: 3, children: [for (final b in o.batters) Text(b, style: s), Text(o.bowler, style: s)]),
    ])));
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
    final side = m.sideOf(i), best = i.bat.fold(29, (a, b) => math.max(a, b.r)), haul = i.bowl.fold(2, (a, b) => math.max(a, b.w));
    Widget box(List<Widget> w, {Widget? head}) => Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: Panel(pad: const EdgeInsets.fromLTRB(16, 12, 16, 14), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [if (head != null) head, ...w])));
    List<Widget> split(List<Widget> r) => [for (final x in r) ...[Divider(color: p.line, height: 9, thickness: 1), x]];
    return Column(children: [
      if (m.innings.length > 1) ...[Chips([for (final x in m.innings) '${m.sideOf(x).short}${m.of(x.home).length > 1 ? ' ${x.n == 1 ? '1st' : '2nd'}' : ''}  ${x.score}'], k, (v) => setState(() => pick = v)), const SizedBox(height: 12)],
      if (i.bat.isEmpty) Note(Icons.receipt_long_outlined, tr(context, 'No player details here', 'Khilariyon ki tafseel nahi aayi'), tr(context, 'Only the total has come in for this innings.', 'Is innings ka sirf total mila hai.'))
      else box(head: Padding(padding: const EdgeInsets.only(bottom: 14, top: 2), child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [Badge.side(side, size: 28), const SizedBox(width: 12), Expanded(child: Text(side.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: st(17, 500, p.tx, h: 1.2))), const SizedBox(width: 10), Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(i.score, style: st(28, 400, p.tx, h: 1.1)), if (i.o != null) Text('${i.o} overs', style: st(14, 400, p.mu))])])), [
        _row(context, 'Batting', const ['R', 'B', '4s', '6s', 'SR'], head: true), ...split([for (final b in i.bat) _row(context, b.name, ['${b.r}', '${b.b}', '${b.f}', '${b.s}', b.sr], strong: 0, star: b.r == best, sub: b.batting && m.status == 'live' && k == m.innings.length - 1 ? tr(context, 'batting', 'batting') : b.how)]),
        Divider(color: p.line, height: 19, thickness: 1), Row(children: [Expanded(child: Text('Extras${i.extrasText.isEmpty ? '' : ' (${i.extrasText})'}', style: st(15, 400, p.mu))), Text('${i.extras}', style: st(15.5, 400, p.tx))]),
        if (yet.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text('${tr(context, 'Yet to bat', 'Batting baqi')}: ${yet.join(', ')}', style: st(14.5, 400, p.mu, h: 1.45))),
      ]),
      if (i.bowl.isNotEmpty) box([_row(context, 'Bowling', const ['O', 'M', 'R', 'W', 'Econ'], head: true), ...split([for (final b in i.bowl) _row(context, b.name, [b.o, '${b.m}', '${b.r}', '${b.w}', b.econ], strong: 3, star: b.w == haul)])]),
      if (i.falls.isNotEmpty) box([Text(tr(context, 'Fall of wickets', 'Wickets kab giri'), style: st(16, 500, p.tx)), const SizedBox(height: 7), for (final f in i.falls) Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [SizedBox(width: 72, child: Text(f.score, style: st(15.5, 400, p.tx))), Expanded(child: Text(f.text, style: st(15, 400, p.mu))), Text('${f.over} ov', style: st(14.5, 400, p.mu))]))]),
    ]);
  }
}

List<Widget> _info(BuildContext c, Match m) {
  final p = Pal.of(c);
  final facts = [(tr(c, 'League', 'League'), m.league), (tr(c, 'Match', 'Match'), [m.round, m.type].where((e) => e.isNotEmpty).join(', ')), (tr(c, 'Starts', 'Waqt'), startsAt(c, m)), (tr(c, 'Ground', 'Ground'), m.venue), ('Toss', m.toss), (tr(c, 'Player of the match', 'Behtareen khilari'), m.potm)].where((e) => e.$2.isNotEmpty).toList();
  Widget xi(Side s, List<String> l) => Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(16, 15, 8, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Badge.side(s, size: 28), const SizedBox(height: 9), Text(twoLines(s.name), maxLines: 2, overflow: TextOverflow.ellipsis, style: st(16, 500, p.tx, h: 1.2)), const SizedBox(height: 8),
    for (final n in l) Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Text(n, maxLines: 1, overflow: TextOverflow.ellipsis, style: st(15, 400, p.mu))),
  ])));
  return [
    Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: Panel(pad: const EdgeInsets.fromLTRB(16, 3, 16, 3), child: Column(children: [
      for (final (k, v) in facts) ...[if (k != facts.first.$1) Divider(height: 1, thickness: 1, color: p.line), Padding(padding: const EdgeInsets.symmetric(vertical: 11), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 112, child: Text(k, style: st(15, 400, p.mu, h: 1.3))), Expanded(child: Text(v, style: st(15, 400, p.tx, h: 1.3)))]))],
    ]))),
    if (m.homeXi.isNotEmpty || m.awayXi.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Panel(pad: EdgeInsets.zero, child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [xi(m.home, m.homeXi), Container(width: 1, color: p.line), xi(m.away, m.awayXi)])))),
  ];
}
