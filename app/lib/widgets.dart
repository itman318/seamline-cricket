import 'package:flutter/material.dart' hide Badge;
import 'package:flutter/services.dart';
import 'app.dart';
import 'art.dart';
import 'commentary.dart';
import 'flags.dart';
import 'models.dart';
import 'screens/match.dart';

const double navSpace = 28;
bool still(BuildContext c) => MediaQuery.disableAnimationsOf(c);

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets pad;
  final VoidCallback? onTap;
  final double radius;
  const Panel({super.key, required this.child, this.pad = const EdgeInsets.all(16), this.onTap, this.radius = 18});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), r = BorderRadius.circular(radius);
    return Material(color: p.card, shape: RoundedRectangleBorder(borderRadius: r, side: p.dark ? BorderSide.none : BorderSide(color: p.line)), clipBehavior: Clip.antiAlias, child: InkWell(onTap: onTap, child: Padding(padding: pad, child: child)));
  }
}

/// A coloured page header with a row of stitches along its lower edge. Everything inside takes colours that read on it.
class Band extends StatelessWidget {
  final Color? color;
  final Widget child;
  final bool seam;
  const Band({super.key, this.color, required this.child, this.seam = true});
  @override
  Widget build(BuildContext context) {
    final p = Pal.on(color ?? Pal.of(context).band);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: p.dark ? Brightness.light : Brightness.dark, systemNavigationBarColor: Colors.transparent, systemNavigationBarContrastEnforced: false, systemNavigationBarIconBrightness: Pal.of(context).dark ? Brightness.light : Brightness.dark),
      child: Theme(data: themeOf(p), child: Material(color: p.bg, child: SafeArea(bottom: false, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        child,
        if (seam) SizedBox(height: 13, child: CustomPaint(painter: SeamLine(p.tx.withValues(alpha: .42)))),
      ])))),
    );
  }
}

class LivePill extends StatefulWidget {
  final String text;
  final bool live, bare; // bare: white, for tiles that are already coloured
  const LivePill({super.key, this.text = 'LIVE', this.live = true, this.bare = false});
  @override
  State<LivePill> createState() => _LivePillState();
}

class _LivePillState extends State<LivePill> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  @override
  void didChangeDependencies() { super.didChangeDependencies(); widget.live && !still(context) ? a.repeat(reverse: true) : a.stop(); }
  @override
  void dispose() { a.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(8, 3, 9, 3), decoration: BoxDecoration(color: widget.bare ? Colors.white : (widget.live ? cherry : brass), borderRadius: BorderRadius.circular(6)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (widget.live) FadeTransition(opacity: Tween(begin: 1.0, end: .25).animate(a), child: Container(width: 7, height: 7, margin: const EdgeInsets.only(right: 6), decoration: BoxDecoration(color: widget.bare ? cherry : Colors.white, shape: BoxShape.circle))),
          Text(widget.text, style: st(12, 800, widget.bare ? const Color(0xFFB81F2B) : (widget.live ? Colors.white : darkInk))),
        ]),
      );
}

/// The state of a match as a small tag, or nothing when there is nothing to say.
Widget? stateTag(Match m) => m.status == 'live' ? const LivePill() : (m.status == 'break' ? LivePill(text: m.statusText.isEmpty ? 'Break' : m.statusText, live: false) : null);

class Chips extends StatelessWidget {
  final List<String> items;
  final int at;
  final ValueChanged<int> onPick;
  const Chips(this.items, this.at, this.onPick, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Align(alignment: Alignment.centerLeft, child: SingleChildScrollView(
      scrollDirection: Axis.horizontal, padding: const EdgeInsets.only(left: 16, right: 8),
      child: Row(children: [
        for (var i = 0; i < items.length; i++)
          Padding(padding: const EdgeInsets.only(right: 8), child: Semantics(selected: i == at, button: true, child: Material(color: i == at ? p.act : p.chip, borderRadius: BorderRadius.circular(10), child: InkWell(borderRadius: BorderRadius.circular(10), onTap: () => onPick(i), child: Container(constraints: const BoxConstraints(minHeight: 40), alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 14), child: Text(items[i], style: st(15, 700, i == at ? p.onAct : p.tx))))))),
      ]),
    ));
  }
}

class Heading extends StatelessWidget {
  final String text;
  final String? action;
  final VoidCallback? onAction;
  const Heading(this.text, {super.key, this.action, this.onAction});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Padding(padding: const EdgeInsets.fromLTRB(18, 24, 10, 10), child: Row(children: [
      Expanded(child: Semantics(header: true, child: Text(text, style: hd(30, p.tx)))),
      if (action != null) TextButton(onPressed: onAction, style: TextButton.styleFrom(foregroundColor: goldInk(p), minimumSize: const Size(48, 40)), child: Text(action!, style: st(15, 700, goldInk(p)))),
    ]));
  }
}

class RoundButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? ink;
  const RoundButton(this.icon, this.label, this.onTap, {super.key, this.ink});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return IconButton(onPressed: onTap, tooltip: label, icon: Icon(icon, size: 23, color: ink ?? p.tx), style: IconButton.styleFrom(backgroundColor: p.chip, minimumSize: const Size(44, 44), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))));
  }
}

/// Screen title row used by the four main tabs.
class TopTitle extends StatelessWidget {
  final String text;
  final List<Widget> actions;
  const TopTitle(this.text, {super.key, this.actions = const []});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(18, 10, 14, 12), child: Row(children: [Expanded(child: Semantics(header: true, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(text, maxLines: 1, style: hd(44, Pal.of(context).tx, w: 900))))), const SizedBox(width: 8), ...actions]));
}

class Note extends StatelessWidget {
  final IconData icon;
  final String title, text;
  final String? action;
  final VoidCallback? onAction;
  const Note(this.icon, this.title, this.text, {super.key, this.action, this.onAction});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Padding(padding: const EdgeInsets.fromLTRB(32, 40, 32, 28), child: Column(children: [
      Icon(icon, size: 40, color: p.dim), const SizedBox(height: 14),
      Text(title, textAlign: TextAlign.center, style: hd(30, p.tx, h: 1)), const SizedBox(height: 6), Text(text, textAlign: TextAlign.center, style: st(15.5, 500, p.mu, h: 1.35)),
      if (action != null) Padding(padding: const EdgeInsets.only(top: 18), child: FilledButton(onPressed: onAction, style: FilledButton.styleFrom(backgroundColor: p.act, foregroundColor: p.onAct, minimumSize: const Size(48, 46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: Text(action!, style: st(15.5, 800, p.onAct)))),
    ]));
  }
}

class Offline extends StatelessWidget {
  final Future<void> Function() again;
  final bool small;
  const Offline(this.again, {super.key, this.small = false});
  @override
  Widget build(BuildContext context) {
    if (!small) return Note(Icons.wifi_off_rounded, tr(context, 'Can’t reach the scores', 'Scores tak rabta nahi hua'), tr(context, 'Check your internet, then try again.', 'Internet dekhein, phir dobara koshish karein.'), action: tr(context, 'Try again', 'Dobara koshish'), onAction: again);
    final p = Pal.of(context);
    return Container(margin: const EdgeInsets.fromLTRB(16, 0, 16, 10), padding: const EdgeInsets.fromLTRB(14, 4, 4, 4), decoration: BoxDecoration(color: p.chip, borderRadius: BorderRadius.circular(12)), child: Row(children: [Icon(Icons.wifi_off_rounded, size: 18, color: p.mu), const SizedBox(width: 10), Expanded(child: Text(tr(context, 'These scores may be old', 'Yeh scores purane ho sakte hain'), style: st(14.5, 600, p.tx))), TextButton(onPressed: again, child: Text(tr(context, 'Try again', 'Dobara'), style: st(14.5, 700, goldInk(p))))]));
  }
}

/// Match cards in outline while the real ones load.
class Waiting extends StatefulWidget {
  const Waiting({super.key});
  @override
  State<Waiting> createState() => _WaitingState();
}

class _WaitingState extends State<Waiting> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 800), value: 1);
  @override
  void didChangeDependencies() { super.didChangeDependencies(); if (!still(context)) a.repeat(reverse: true); }
  @override
  void dispose() { a.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    Widget bar(double w, double h, {bool round = false}) => Container(width: w, height: h, decoration: BoxDecoration(color: p.chip, borderRadius: BorderRadius.circular(round ? h : 5)));
    Widget row(double w) => Padding(padding: const EdgeInsets.only(top: 12), child: Row(children: [bar(28, 28, round: true), const SizedBox(width: 11), bar(w, 15), const Spacer(), bar(54, 20)]));
    return Semantics(label: 'Loading', child: FadeTransition(opacity: Tween(begin: .45, end: 1.0).animate(a), child: Column(children: [for (final w in const [118.0, 92.0, 134.0]) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [bar(150, 12), row(w), row(210 - w), const SizedBox(height: 14), bar(180, 12)])))])));
  }
}

String two(int n) => n.toString().padLeft(2, '0');
String clockOf(DateTime d) { final t = d.toLocal(); return '${t.hour % 12 == 0 ? 12 : t.hour % 12}:${two(t.minute)} ${t.hour < 12 ? 'AM' : 'PM'}'; }
/// The clock behind "Today" and "Tomorrow"; tests set their own.
DateTime Function() clock = DateTime.now;

String dayOf(BuildContext c, DateTime d) {
  final t = d.toLocal(), n = clock().toLocal(), k = DateTime(t.year, t.month, t.day).difference(DateTime(n.year, n.month, n.day)).inHours / 24;
  final i = k.round();
  if (i == 0) return tr(c, 'Today', 'Aaj');
  if (i == 1) return tr(c, 'Tomorrow', 'Kal');
  if (i == -1) return tr(c, 'Yesterday', 'Guzra kal');
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'], w = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return '${w[t.weekday - 1]} ${t.day} ${m[t.month - 1]}';
}

void openMatch(BuildContext c, Match m) => Navigator.of(c).push(MaterialPageRoute(builder: (_) => MatchScreen(m.id, first: m)));

/// How far a chase has come: runs made out of the target.
class ChaseBar extends StatelessWidget {
  final double share;
  final double height;
  final Color? color;
  const ChaseBar(this.share, {super.key, this.height = 8, this.color});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ExcludeSemantics(child: TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: share.clamp(0, 1)), duration: still(context) ? Duration.zero : const Duration(milliseconds: 420), curve: Curves.easeOutCubic, builder: (c, v, _) => Container(height: height, alignment: Alignment.centerLeft, decoration: BoxDecoration(color: p.chip, borderRadius: BorderRadius.circular(height)), child: FractionallySizedBox(widthFactor: v == 0 ? .001 : v, child: Container(decoration: BoxDecoration(color: color ?? p.act, borderRadius: BorderRadius.circular(height)))))));
  }
}

/// A number that slides over when it changes.
class Turning extends StatelessWidget {
  final String text;
  final TextStyle style;
  const Turning(this.text, this.style, {super.key});
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: still(context) ? Duration.zero : const Duration(milliseconds: 380), switchInCurve: Curves.easeOutCubic, switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (w, a) => ClipRect(child: SlideTransition(position: Tween(begin: const Offset(0, .7), end: Offset.zero).animate(a), child: FadeTransition(opacity: a, child: w))),
        child: Text(text, key: ValueKey(text), maxLines: 1, style: style),
      );
}

/// The two sides face to face in their own colours, with the seam of the ball between them.
class Versus extends StatelessWidget {
  final Match m;
  final double? height;
  const Versus(this.m, {super.key, this.height});
  @override
  Widget build(BuildContext context) {
    final i = m.now, left = i == null ? m.home : m.sideOf(i), right = i == null ? m.away : m.bowlingTo(i);
    final (a, b) = versus(left, right);
    final ia = inkOn(a), ib = inkOn(b);
    final mine = i == null ? const <Innings>[] : m.of(i.home).toList(), back = i == null ? const <Innings>[] : m.of(!i.home).toList();
    Widget who(Side s, Color ink, bool end) => FittedBox(fit: BoxFit.scaleDown, alignment: end ? Alignment.topRight : Alignment.centerLeft, child: Text(twoLines(s.name), textAlign: end ? TextAlign.right : TextAlign.left, style: st(16.5, 800, ink, h: 1.08)));
    final height = this.height ?? 178 + 60 * (MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.3) - 1);
    return LayoutBuilder(builder: (c, z) {
      final w = z.maxWidth;
      return SizedBox(height: height, width: w, child: CustomPaint(painter: SeamSplit(a, b), child: Stack(children: [
        Positioned(left: 18, top: 16, bottom: 12, width: w * .54, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Badge.side(left, size: 34, bright: true), const SizedBox(width: 10), Expanded(child: who(left, ia, false))]),
          const Spacer(),
          SizedBox(width: w * .50, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.bottomLeft, child: MediaQuery.withNoTextScaling(child: Turning(i?.score ?? left.short, hd(98, ia, w: 900, h: .86))))),
          const SizedBox(height: 5),
          SizedBox(width: w * .48, child: Text(i == null ? '' : [if (i.o != null) '${i.o} overs', if (mine.length > 1) '1st inns ${mine.first.score}'].join(', '), maxLines: 1, overflow: TextOverflow.ellipsis, style: st(15, 700, ia, f: 'SofiaC'))),
        ])),
        Positioned(right: 16, top: 16, bottom: 12, width: w * .29, child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Badge.side(right, size: 34, bright: true), const SizedBox(height: 8), SizedBox(width: w * .21, child: Align(alignment: Alignment.topRight, child: who(right, ib, true))),
          const Spacer(),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.bottomRight, child: Text(textScaler: TextScaler.noScaling, i == null ? right.short : (back.isEmpty ? 'Yet to bat' : back.map((x) => x.score).join(' & ')), maxLines: 1, style: i != null && back.isEmpty ? st(14.5, 700, ib) : hd(i == null ? 62 : 42, ib, w: i == null ? 900 : 800, h: .9))),
          if (i != null && back.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 5), child: Text(back.last.o == null ? '' : '${back.last.o} overs', maxLines: 1, style: st(15, 700, ib, f: 'SofiaC'))),
        ])),
      ])));
    });
  }
}

/// Breaks a long name at the space that leaves its two lines most even.
String twoLines(String n) {
  final w = n.split(' ');
  if (w.length < 2 || n.length < 12) return n;
  String cut(int i) => '${w.take(i).join(' ')}\n${w.skip(i).join(' ')}';
  int long(String s) => s.split('\n').map((e) => e.length).reduce((a, b) => a > b ? a : b);
  return [for (var i = 1; i < w.length; i++) cut(i)].reduce((a, b) => long(b) < long(a) ? b : a);
}

/// One match in a list: both sides, their scores, and where it stands.
class MatchCard extends StatelessWidget {
  final Match m;
  final bool showLeague;
  const MatchCard(this.m, {super.key, this.showLeague = true});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), app = App.of(context), bell = app.bells.contains(m.id), next = m.status == 'next', say = next ? '' : situation(m, app.ui), tag = stateTag(m);
    final won = !m.done ? null : (m.info.startsWith('${m.home.name} won') ? true : (m.info.startsWith('${m.away.name} won') ? false : null));
    Widget row(Side s, bool home) {
      final i = m.of(home).toList(), cur = m.live && m.now?.home == home, bright = cur || next || (m.done && (won == null || won == home));
      return Padding(padding: const EdgeInsets.only(top: 10), child: Row(children: [
        Badge.side(s, size: 28), const SizedBox(width: 11),
        Expanded(child: Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: st(17.5, bright ? 700 : 600, bright ? p.tx : p.mu))),
        if (cur && i.last.o != null && i.length < 2) Padding(padding: const EdgeInsets.only(right: 9, left: 6), child: Text('${i.last.o} ov', style: st(14, 600, p.mu))),
        if (i.isNotEmpty) Flexible(flex: 0, child: ConstrainedBox(constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .4), child: FittedBox(fit: BoxFit.scaleDown, child: Text.rich(TextSpan(children: [const TextSpan(text: '  '), for (var k = 0; k < i.length; k++) TextSpan(text: '${i[k].score}${k < i.length - 1 ? ' & ' : ''}', style: hd(27, bright && k == i.length - 1 ? p.tx : p.mu, w: bright && k == i.length - 1 ? 800 : 700, h: 1.05))]))))),
      ]));
    }
    final where = Text([if (showLeague) m.league, if (m.round.isNotEmpty) m.round].join(', '), maxLines: 1, overflow: TextOverflow.ellipsis, style: st(14, 600, p.mu));
    return Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: Panel(
      onTap: () => openMatch(context, m), pad: EdgeInsets.fromLTRB(16, 13, next ? 8 : 16, 14),
      child: next
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Expanded(child: where), SizedBox(width: 40, height: 24, child: OverflowBox(maxHeight: 44, maxWidth: 44, child: IconButton(padding: EdgeInsets.zero, tooltip: tr(context, 'Remind me', 'Yaad dilana'), onPressed: () => ring(context, m), icon: Icon(bell ? Icons.notifications_active_rounded : Icons.notifications_none_rounded, size: 24, color: bell ? goldInk(p) : p.mu))))]),
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Expanded(child: Column(children: [row(m.home, true), row(m.away, false)])), const SizedBox(width: 10),
                Padding(padding: const EdgeInsets.only(right: 8), child: SizedBox(width: 92, child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  FittedBox(child: Text(dayOf(context, m.start), style: st(15, 700, goldInk(p)))), const SizedBox(height: 1),
                  FittedBox(child: Text(clockOf(m.start), style: hd(32, p.tx, h: 1.05))),
                ]))),
              ]),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [if (tag != null) Padding(padding: const EdgeInsets.only(right: 9), child: tag), Expanded(child: where), if (m.done) Padding(padding: const EdgeInsets.only(left: 8), child: Text(dayOf(context, m.start), style: st(14, 600, p.mu)))]),
              row(m.home, true), row(m.away, false),
              if (m.live && m.target != null) Padding(padding: const EdgeInsets.only(top: 13), child: ChaseBar(m.now!.r / m.target!, height: 5)),
              if (say.isNotEmpty) Padding(padding: EdgeInsets.only(top: m.live && m.target != null ? 9 : 12), child: Text(say, maxLines: 2, overflow: TextOverflow.ellipsis, style: st(15, 700, m.live ? goldInk(p) : p.tx))),
            ]),
    ));
  }
}

void ring(BuildContext c, Match m) {
  final a = App.read(c), on = !a.bells.contains(m.id);
  a.toggle('bells', m.id);
  ScaffoldMessenger.of(c)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(on ? tr2(a, 'Alerts on for ${m.home.short} v ${m.away.short}', '${m.home.short} v ${m.away.short} ke alerts on') : tr2(a, 'Alerts off', 'Alerts band')), duration: const Duration(seconds: 2)));
}
String tr2(AppState a, String en, String ur) => a.ui == Lang.ur ? ur : en;

/// A list of matches that loads, refreshes, and says so when it is empty.
class MatchList extends StatelessWidget {
  final String when, cat, league, team, group;
  final Widget Function(BuildContext, List<Match>)? head;
  final String emptyEn, emptyUr;
  final bool sliver, showLeague;
  final int take;
  const MatchList({super.key, this.when = 'live', this.cat = '', this.league = '', this.team = '', this.group = '', this.head, this.emptyEn = 'No matches here right now', this.emptyUr = 'Abhi yahan koi match nahi', this.sliver = false, this.showLeague = true, this.take = 60});
  @override
  Widget build(BuildContext context) => Fresh<List<Match>>(
        load: (s) => s.matches(when: when, cat: cat, league: league, team: team, group: group), every: when == 'live' ? App.of(context).info.poll : 120,
        builder: (c, d, bad, again) {
          if (d == null) return bad ? Offline(again) : const Waiting();
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (bad) Offline(again, small: true),
            if (head != null) head!(c, d),
            if (d.isEmpty) Note(Icons.sports_cricket_rounded, tr(c, emptyEn, emptyUr), when == 'live' ? tr(c, 'Upcoming matches are a tap away.', 'Agle matches upar se dekh sakte hain.') : tr(c, 'New matches show up here on their own.', 'Naye matches yahan khud aa jayenge.')),
            for (final m in head == null ? d.take(take) : d.skip(1).take(take)) MatchCard(m, key: ValueKey(m.id), showLeague: showLeague),
          ]);
        });
}

class PointsTable extends StatelessWidget {
  final List<Standing> rows;
  final int top;
  const PointsTable(this.rows, {super.key, this.top = 0});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), nrr = rows.any((r) => r.nrr.isNotEmpty), tight = MediaQuery.sizeOf(context).width / MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.3) < (nrr ? 340 : 280);
    Widget cell(String t, double w, TextStyle s) => SizedBox(width: w, child: Text(t, textAlign: TextAlign.right, maxLines: 1, style: s));
    final h = st(13.5, 600, p.mu), n = st(16, 600, p.mu, f: 'SofiaC');
    Widget line(List<Widget> c, {bool rule = false}) => Container(padding: const EdgeInsets.fromLTRB(16, 9, 16, 9), decoration: BoxDecoration(border: rule ? Border(top: BorderSide(color: p.line)) : null), child: Row(children: c));
    return Column(children: [
      line([Expanded(child: Text('Team', style: h)), for (final x in ['P', 'W', 'L', 'D']) cell(x, 23, h), if (nrr) cell('NRR', 46, h), cell('Pts', 36, h)]),
      for (final r in rows) line(rule: true, [
        SizedBox(width: 22, child: Text('${r.place}', style: hd(21, r.place <= top ? goldInk(p) : p.dim, h: 1))), if (!tight) ...[Badge(r.team, countryOf(r.team), size: 24), const SizedBox(width: 9)],
        Expanded(child: Text(r.team, maxLines: 1, overflow: TextOverflow.ellipsis, style: st(16.5, r.place <= top ? 800 : 700, p.tx, f: tight ? 'SofiaC' : 'Sofia'))),
        for (final x in [r.played, r.won, r.lost, r.drawn]) cell(x.isEmpty ? '-' : x, 23, n), if (nrr) cell(r.nrr, 46, n), cell(r.points, 36, hd(23, p.tx, h: 1)),
      ]),
    ]);
  }
}
