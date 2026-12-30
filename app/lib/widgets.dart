import 'package:flutter/material.dart' hide Badge;
import 'package:flutter/services.dart';
import 'app.dart';
import 'art.dart';
import 'commentary.dart';
import 'flags.dart';
import 'models.dart';
import 'screens/leagues.dart' show openLeague;
import 'screens/match.dart';

const double navSpace = 32, edge = 20;
bool still(BuildContext c) => MediaQuery.disableAnimationsOf(c);
double bigText(BuildContext c) => MediaQuery.textScalerOf(c).scale(1).clamp(1.0, 1.3);

/// Draws its child on the dark ground whatever the theme, with light status bar icons.
class Stage extends StatelessWidget {
  final Widget child;
  const Stage({super.key, required this.child});
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(value: bars(true, Pal.of(context).dark), child: Theme(data: themeOf(Pal.night), child: child));
}
SystemUiOverlayStyle bars(bool lightTop, bool dark) => SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: lightTop ? Brightness.light : Brightness.dark, systemNavigationBarColor: Colors.transparent, systemNavigationBarContrastEnforced: false, systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark);

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets pad;
  final VoidCallback? onTap;
  const Panel({super.key, required this.child, this.pad = const EdgeInsets.all(16), this.onTap});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Material(color: p.card, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: p.dark ? BorderSide.none : BorderSide(color: p.line)), clipBehavior: Clip.antiAlias, child: InkWell(onTap: onTap, child: Padding(padding: pad, child: child)));
  }
}

/// A red dot and one word. It breathes while play is on.
class LiveMark extends StatefulWidget {
  final String text;
  final bool live;
  const LiveMark({super.key, this.text = 'Live', this.live = true});
  @override
  State<LiveMark> createState() => _LiveMarkState();
}

class _LiveMarkState extends State<LiveMark> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
  @override
  void didChangeDependencies() { super.didChangeDependencies(); widget.live && !still(context) ? a.repeat(reverse: true) : a.stop(); }
  @override
  void dispose() { a.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    if (!widget.live) return Text(widget.text, style: st(14, 500, p.tx));
    return Row(mainAxisSize: MainAxisSize.min, children: [
      FadeTransition(opacity: Tween(begin: 1.0, end: .3).animate(a), child: Container(width: 7, height: 7, margin: const EdgeInsets.only(right: 7), decoration: BoxDecoration(color: p.red, shape: BoxShape.circle))),
      Text(widget.text, style: st(14, 500, p.red)),
    ]);
  }
}

/// The state of a match in a word, or nothing when there is nothing to say.
Widget? stateTag(Match m) => m.status == 'live' ? const LiveMark() : (m.status == 'break' ? LiveMark(text: m.statusText.isEmpty ? 'Break' : m.statusText, live: false) : null);

/// Words with a line under the chosen one.
class Tabs extends StatelessWidget {
  final List<String> items;
  final int at;
  final ValueChanged<int> onPick;
  const Tabs(this.items, this.at, this.onPick, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.line))), alignment: Alignment.centerLeft, child: SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: edge - 12), child: Row(children: [
      for (var i = 0; i < items.length; i++) Semantics(selected: i == at, button: true, child: InkWell(onTap: () => onPick(i), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Container(
        constraints: const BoxConstraints(minHeight: 46), alignment: Alignment.center, decoration: BoxDecoration(border: Border(bottom: BorderSide(color: i == at ? p.tx : Colors.transparent, width: 1.6))),
        child: Text(items[i], style: st(16, i == at ? 500 : 400, i == at ? p.tx : p.mu)),
      )))),
    ])));
  }
}

/// Small choices inside a screen. Only the chosen one has a ground.
class Chips extends StatelessWidget {
  final List<String> items;
  final int at;
  final ValueChanged<int> onPick;
  const Chips(this.items, this.at, this.onPick, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Align(alignment: Alignment.centerLeft, child: SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [
      for (var i = 0; i < items.length; i++) Semantics(selected: i == at, button: true, child: InkWell(borderRadius: BorderRadius.circular(20), onTap: () => onPick(i), child: Container(
        constraints: const BoxConstraints(minHeight: 44), alignment: Alignment.center, child: Container(padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7), decoration: BoxDecoration(color: i == at ? p.chip : Colors.transparent, borderRadius: BorderRadius.circular(20)), child: Text(items[i], style: st(15, i == at ? 500 : 400, i == at ? p.tx : p.mu))),
      ))),
    ])));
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
    return Padding(padding: const EdgeInsets.fromLTRB(edge, 22, 10, 6), child: Row(children: [
      Expanded(child: Semantics(header: true, child: Text(text, style: st(19, 500, p.tx, ls: -.2)))),
      SizedBox(height: 40, child: action == null ? null : TextButton(onPressed: onAction, style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10)), child: Text(action!, style: st(15, 400, p.mu)))),
    ]));
  }
}

class Tool extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? ink;
  const Tool(this.icon, this.label, this.onTap, {super.key, this.ink});
  @override
  Widget build(BuildContext context) => IconButton(onPressed: onTap, tooltip: label, icon: Icon(icon, size: 23, color: ink ?? Pal.of(context).tx), style: IconButton.styleFrom(minimumSize: const Size(44, 44)));
}

/// The name of a main screen, with its tools on the right.
class PageTop extends StatelessWidget {
  final String text;
  final List<Widget> tools;
  const PageTop(this.text, {super.key, this.tools = const []});
  @override
  Widget build(BuildContext context) => SafeArea(bottom: false, child: Padding(padding: const EdgeInsets.fromLTRB(edge, 10, 8, 8), child: Row(children: [Expanded(child: Semantics(header: true, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(text, maxLines: 1, style: st(28, 400, Pal.of(context).tx))))), const SizedBox(width: 8, height: 46), ...tools])));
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
    return Padding(padding: const EdgeInsets.fromLTRB(36, 44, 36, 32), child: Column(children: [
      Icon(icon, size: 32, color: p.mu), const SizedBox(height: 16),
      Text(title, textAlign: TextAlign.center, style: st(20, 500, p.tx, h: 1.2)), const SizedBox(height: 6), Text(text, textAlign: TextAlign.center, style: st(15, 400, p.mu, h: 1.4)),
      if (action != null) Padding(padding: const EdgeInsets.only(top: 20), child: Quiet(action!, onAction)),
    ]));
  }
}

/// An outlined button; filled softly once it is on.
class Quiet extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final bool on;
  const Quiet(this.text, this.onTap, {super.key, this.on = false});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return OutlinedButton(onPressed: onTap, style: OutlinedButton.styleFrom(backgroundColor: on ? p.chip : Colors.transparent, side: BorderSide(color: on ? p.chip : p.mu.withValues(alpha: .55)), minimumSize: const Size(48, 42), padding: const EdgeInsets.symmetric(horizontal: 20), shape: const StadiumBorder()), child: Row(mainAxisSize: MainAxisSize.min, children: [if (on) Padding(padding: const EdgeInsets.only(right: 7), child: Icon(Icons.check_rounded, size: 17, color: p.tx)), Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: st(15, 500, p.tx)))]));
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
    return Padding(padding: const EdgeInsets.fromLTRB(edge, 4, 10, 4), child: Row(children: [Icon(Icons.wifi_off_rounded, size: 17, color: p.mu), const SizedBox(width: 10), Expanded(child: Text(tr(context, 'These scores may be old', 'Yeh scores purane ho sakte hain'), style: st(14.5, 400, p.mu))), TextButton(onPressed: again, child: Text(tr(context, 'Try again', 'Dobara'), style: st(14.5, 500, p.tx)))]));
  }
}

/// Matches in outline while the real ones load.
class Waiting extends StatefulWidget {
  const Waiting({super.key});
  @override
  State<Waiting> createState() => _WaitingState();
}

class _WaitingState extends State<Waiting> with SingleTickerProviderStateMixin {
  late final a = AnimationController(vsync: this, duration: const Duration(milliseconds: 900), value: 1);
  @override
  void didChangeDependencies() { super.didChangeDependencies(); if (!still(context)) a.repeat(reverse: true); }
  @override
  void dispose() { a.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    Widget bar(double w, double h) => Container(width: w, height: h, decoration: BoxDecoration(color: p.chip, borderRadius: BorderRadius.circular(h)));
    Widget row(double w) => Padding(padding: const EdgeInsets.only(top: 14), child: Row(children: [bar(24, 24), const SizedBox(width: 12), bar(w, 11), const Spacer(), bar(46, 13)]));
    return Semantics(label: 'Loading', child: FadeTransition(opacity: Tween(begin: .45, end: 1.0).animate(a), child: Column(children: [for (final w in const [118.0, 92.0, 134.0]) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [bar(150, 10), row(w), row(210 - w)])))])));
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
  final double share, height;
  final Color? color;
  const ChaseBar(this.share, {super.key, this.height = 3, this.color});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ExcludeSemantics(child: TweenAnimationBuilder<double>(tween: Tween(begin: 0, end: share.clamp(0, 1)), duration: still(context) ? Duration.zero : const Duration(milliseconds: 480), curve: Curves.easeOutCubic, builder: (c, v, _) => Container(height: height, alignment: Alignment.centerLeft, decoration: BoxDecoration(color: p.tx.withValues(alpha: .16), borderRadius: BorderRadius.circular(height)), child: FractionallySizedBox(widthFactor: v == 0 ? .001 : v, child: Container(decoration: BoxDecoration(color: color ?? p.tx, borderRadius: BorderRadius.circular(height)))))));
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

/// The score of one match, large and light, beside the ball. Always on the dark ground; the caller gives it the room.
class Board extends StatelessWidget {
  final Match m;
  final bool title; // names the match on its first line
  const Board(this.m, {super.key, this.title = false});

  static double room(BuildContext c, Match m, {bool title = false}) { final k = bigText(c) - 1; return (m.now == null || m.done ? 172 + 60 * k : 222 + 74 * k) + (title ? 38 + 20 * k : 0); }

  @override
  Widget build(BuildContext context) {
    final p = Pal.night, i = m.now, app = App.of(context), say = situation(m, app.ui), tag = stateTag(m), chase = m.live && m.target != null;
    Widget name(Side s, double size, int w, Color c) => Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: st(size, w, c));
    String all(bool home) => m.of(home).map((x) => x.score).join(' & ');
    String overs(Innings x) => x.o == null ? '' : '${x.o} ov';
    final won = winner(m);
    // Finished or not begun: names in one column, scores in the next, both clear of the ball.
    Widget pair() {
      Widget cell(Widget w) => SizedBox(height: 40 * (bigText(context) * .6 + .4), child: Align(alignment: Alignment.centerLeft, child: w));
      final sides = [(m.home, true, won != false), (m.away, false, won != true)];
      return Row(children: [
        Flexible(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final (s, _, strong) in sides) cell(Row(mainAxisSize: MainAxisSize.min, children: [Badge.side(s, size: 26), const SizedBox(width: 11), Flexible(child: Text(s.name.length > (bigText(context) > 1.15 ? 9 : 16) ? s.short : s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: st(19, 400, strong ? p.tx : p.mu)))]))])),
        if (i != null) ...[const SizedBox(width: 18), ConstrainedBox(constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .36), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final (_, home, strong) in sides) cell(FittedBox(fit: BoxFit.scaleDown, child: Text(all(home), style: st(24, 400, strong ? p.tx : p.mu))))]))],
      ]);
    }
    final List<Widget> rows;
    if (i == null || m.done) {
      rows = [pair()];
    } else {
      final bat = m.sideOf(i), bowl = m.bowlingTo(i), mine = m.of(i.home).toList(), back = m.of(!i.home).toList();
      rows = [
        Row(children: [Badge.side(bat, size: 24), const SizedBox(width: 10), Flexible(child: name(bat, 17, 500, p.tx)), if (mine.length > 1) Text('   ${mine.first.score} &', maxLines: 1, style: st(16, 400, p.mu))]),
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Flexible(child: MediaQuery.withNoTextScaling(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Turning(i.score, st(66, 300, p.tx, h: 1.18, ls: -.8).copyWith(fontFeatures: const [FontFeature.proportionalFigures()]))))), const SizedBox(width: 12),
          Text(overs(i), maxLines: 1, style: st(15, 400, p.tx)),
        ]),
        const SizedBox(height: 4),
        Row(children: [Badge.side(bowl, size: 20), const SizedBox(width: 9), Flexible(child: name(bowl, 15.5, 400, p.mu)), const SizedBox(width: 10), Text(back.isEmpty ? 'yet to bat' : all(!i.home), maxLines: 1, style: st(15.5, back.isEmpty ? 400 : 500, back.isEmpty ? p.mu : p.tx)), if (back.isNotEmpty && back.last.o != null) Text('   ${overs(back.last)}', maxLines: 1, style: st(14, 400, p.mu))]),
      ];
    }
    return Padding(padding: const EdgeInsets.fromLTRB(edge, 0, edge, 18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (title) Padding(padding: EdgeInsets.only(top: 18, right: MediaQuery.sizeOf(context).width * .24), child: Row(children: [Flexible(child: Text([m.title, if (m.venue.isNotEmpty) m.venue].join(', '), maxLines: 1, overflow: TextOverflow.ellipsis, style: st(14.5, 400, p.mu)))])),
      const Spacer(), ...rows, const Spacer(),
      Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [if (tag != null) Padding(padding: const EdgeInsets.only(right: 12), child: tag), Expanded(child: Text(i == null ? startsAt(context, m) : say, maxLines: 2, overflow: TextOverflow.ellipsis, style: st(16, 400, p.tx, h: 1.25)))]),
      if (chase) Padding(padding: const EdgeInsets.only(top: 13), child: ChaseBar(i!.r / m.target!, height: 2)),
    ]));
  }
}

/// True for home, false for away, null when nobody has won.
bool? winner(Match m) => !m.done ? null : (m.info.startsWith('${m.home.name} won') ? true : (m.info.startsWith('${m.away.name} won') ? false : null));
String startsAt(BuildContext c, Match m) => '${dayOf(c, m.start)}, ${clockOf(m.start)}';

/// The ball behind a [Board], with the ground closing over its left side so that words stay clear.
class BallGround extends StatelessWidget {
  final String kind;
  final Color? tint;
  final double size, right, top;
  final double fade; // 1 shows the ball, 0 hides it
  final double sky; // how far down the ground closes in from the top, for buttons that sit there
  const BallGround({super.key, this.kind = 'red', this.tint, required this.size, required this.right, required this.top, this.fade = 1, this.sky = 0});
  @override
  Widget build(BuildContext context) => ClipRect(child: Stack(children: [
        const Positioned.fill(child: ColoredBox(color: stage)),
        if (fade > 0) Positioned(right: right, top: top, child: Opacity(opacity: fade, child: BallShot(kind, size: size, tint: tint))),
        if (sky > 0) Positioned(left: 0, right: 0, top: 0, height: sky, child: const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [stage, Color(0xD9101213), Color(0x00101213)], stops: [.3, .6, 1])))),
        const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(colors: [stage, Color(0xE6101213), Color(0x66101213), Color(0x00101213)], stops: [.46, .62, .80, .98])))),
      ]));
}

/// Breaks a long name at the space that leaves its two lines most even.
String twoLines(String n) {
  final w = n.split(' ');
  if (w.length < 2 || n.length < 12) return n;
  String cut(int i) => '${w.take(i).join(' ')}\n${w.skip(i).join(' ')}';
  int long(String s) => s.split('\n').map((e) => e.length).reduce((a, b) => a > b ? a : b);
  return [for (var i = 1; i < w.length; i++) cut(i)].reduce((a, b) => long(b) < long(a) ? b : a);
}

/// One match in a list: both sides, their scores, and where it stands. No box of its own; the panel around it groups several.
class MatchRow extends StatelessWidget {
  final Match m;
  final bool showLeague;
  const MatchRow(this.m, {super.key, this.showLeague = true});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), app = App.of(context), bell = app.bells.contains(m.id), next = m.status == 'next', say = next ? '' : situation(m, app.ui), tag = stateTag(m), won = winner(m);
    Widget row(Side s, bool home) {
      final i = m.of(home).toList(), cur = m.live && m.now?.home == home, strong = cur || next || (m.done && won == home), plain = m.done && won == null;
      return Padding(padding: const EdgeInsets.only(top: 9), child: Row(children: [
        Badge.side(s, size: 24), const SizedBox(width: 11),
        Expanded(child: Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: st(16.5, strong && !next ? 500 : 400, strong || plain ? p.tx : p.mu))),
        if (cur && i.last.o != null && i.length < 2) Padding(padding: const EdgeInsets.only(left: 8, right: 10), child: Text('${i.last.o} ov', style: st(14, 400, p.mu))),
        if (i.isNotEmpty) ConstrainedBox(constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .42), child: FittedBox(fit: BoxFit.scaleDown, child: Text(i.map((x) => x.score).join(' & '), style: st(17, strong ? 500 : 400, strong || plain ? p.tx : p.mu)))),
      ]));
    }
    final where = [if (showLeague) m.league, if (m.round.isNotEmpty) m.round].join(', ');
    return Semantics(button: true, child: InkWell(onTap: () => openMatch(context, m), child: Padding(padding: EdgeInsets.fromLTRB(16, where.isEmpty ? 5 : 13, next ? 6 : 16, 14), child: next
        ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (where.isNotEmpty) Text(where, maxLines: 1, overflow: TextOverflow.ellipsis, style: st(14, 400, p.mu)),
            Row(children: [
              Expanded(child: Column(children: [row(m.home, true), row(m.away, false)])), const SizedBox(width: 10),
              Text(clockOf(m.start), style: st(16, 400, p.tx)),
              Tool(bell ? Icons.notifications_active_rounded : Icons.notifications_none_rounded, tr(context, 'Remind me', 'Yaad dilana'), () => ring(context, m), ink: bell ? p.tx : p.mu),
            ]),
          ])
        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (where.isNotEmpty) Text(where, maxLines: 1, overflow: TextOverflow.ellipsis, style: st(14, 400, p.mu)),
            row(m.home, true), row(m.away, false),
            if (tag != null || say.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 11), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [if (tag != null) Padding(padding: const EdgeInsets.only(right: 10), child: tag), Expanded(child: Text(say, maxLines: 2, overflow: TextOverflow.ellipsis, style: st(14, 400, p.mu, h: 1.25)))])),
          ]))));
  }
}

/// Matches that belong together, in one panel with hairlines between them.
class MatchPanel extends StatelessWidget {
  final List<Match> l;
  final bool showLeague;
  const MatchPanel(this.l, {super.key, this.showLeague = true});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: Panel(pad: EdgeInsets.zero, child: Column(children: [
        for (final m in l) ...[if (m != l.first) Divider(height: 1, thickness: 1, indent: 16, endIndent: 16, color: Pal.of(context).line), MatchRow(m, key: ValueKey(m.id), showLeague: showLeague)],
      ])));
}

void ring(BuildContext c, Match m) {
  final a = App.read(c), on = !a.bells.contains(m.id);
  a.toggle('bells', m.id);
  ScaffoldMessenger.of(c)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(on ? tr2(a, 'Alerts on for ${m.home.short} v ${m.away.short}', '${m.home.short} v ${m.away.short} ke alerts on') : tr2(a, 'Alerts off', 'Alerts band')), duration: const Duration(seconds: 2)));
}
String tr2(AppState a, String en, String ur) => a.ui == Lang.ur ? ur : en;

/// A list of matches that loads, refreshes, and says so when it is empty. Live ones are kept by competition, the rest by day.
class MatchList extends StatelessWidget {
  final String when, cat, league, team, group;
  final Widget Function(BuildContext, Match)? lead; // draws the first match its own way
  final String emptyEn, emptyUr;
  final int take;
  const MatchList({super.key, this.when = 'live', this.cat = '', this.league = '', this.team = '', this.group = '', this.lead, this.emptyEn = 'No matches here right now', this.emptyUr = 'Abhi yahan koi match nahi', this.take = 60});
  @override
  Widget build(BuildContext context) => Fresh<List<Match>>(
        load: (s) => s.matches(when: when, cat: cat, league: league, team: team, group: group), every: when == 'live' ? App.of(context).info.poll : 120,
        builder: (c, d, bad, again) {
          if (d == null) return bad ? Offline(again) : const Waiting();
          final p = Pal.of(c), rest = (lead == null ? d : d.skip(1)).take(take).toList(), sets = <String, List<Match>>{};
          for (final m in rest) sets.putIfAbsent(when == 'live' ? m.leagueId : dayOf(c, m.start), () => []).add(m);
          Widget over(List<Match> l) {
            final m = l.first;
            if (when != 'live') return Padding(padding: const EdgeInsets.fromLTRB(edge, 12, edge, 9), child: Text(dayOf(c, m.start), style: st(15, 500, p.tx)));
            return InkWell(onTap: () => openLeague(c, League(m.leagueId, m.league, m.leagueShort, m.category)), child: Padding(padding: const EdgeInsets.fromLTRB(edge, 12, edge - 4, 9), child: Row(children: [
              if (m.category == 'international') Icon(Icons.public_rounded, size: 19, color: p.mu) else LeagueBall(m.leagueShort, size: 20), const SizedBox(width: 9),
              Expanded(child: Text(m.league, maxLines: 1, overflow: TextOverflow.ellipsis, style: st(15, 500, p.tx))), Icon(Icons.chevron_right_rounded, size: 20, color: p.mu),
            ])));
          }
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (bad) Offline(again, small: true),
            if (lead != null && d.isNotEmpty) lead!(c, d.first),
            if (d.isEmpty) Note(Icons.sports_cricket_outlined, tr(c, emptyEn, emptyUr), when == 'live' ? tr(c, 'Upcoming matches are a tap away.', 'Agle matches upar se dekh sakte hain.') : tr(c, 'New matches show up here on their own.', 'Naye matches yahan khud aa jayenge.')),
            for (final e in sets.entries) ...[if (league.isEmpty || when != 'live') over(e.value), MatchPanel(e.value, key: ValueKey(e.key), showLeague: when != 'live' && league.isEmpty)],
          ]);
        });
}

class PointsTable extends StatelessWidget {
  final List<Standing> rows;
  const PointsTable(this.rows, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), nrr = rows.any((r) => r.nrr.isNotEmpty), tight = MediaQuery.sizeOf(context).width / bigText(context) < (nrr ? 340 : 280);
    Widget cell(String t, double w, TextStyle s) => SizedBox(width: w * (bigText(context) * .5 + .5), child: Text(t, textAlign: TextAlign.right, maxLines: 1, style: s));
    final h = st(13.5, 400, p.mu), n = st(15, 400, p.mu);
    Widget line(List<Widget> c, {bool rule = false}) => Column(children: [if (rule) Divider(height: 1, thickness: 1, indent: 16, endIndent: 16, color: p.line), Padding(padding: const EdgeInsets.fromLTRB(16, 11, 16, 11), child: Row(children: c))]);
    return Column(children: [
      line([Expanded(child: Text('Team', style: h)), for (final x in ['P', 'W', 'L', 'D']) cell(x, 25, h), if (nrr) cell('NRR', 50, h), cell('Pts', 38, h)]),
      for (final r in rows) line(rule: true, [
        SizedBox(width: 22, child: Text('${r.place}', style: st(15, 400, p.mu))), if (!tight) ...[Badge(r.team, countryOf(r.team), size: 22), const SizedBox(width: 10)],
        Expanded(child: Text(r.team, maxLines: tight ? 2 : 1, overflow: TextOverflow.ellipsis, style: st(15.5, 400, p.tx))),
        for (final x in [r.played, r.won, r.lost, r.drawn]) cell(x.isEmpty ? '-' : x, 25, n), if (nrr) cell(r.nrr, 50, n), cell(r.points, 38, st(15.5, 500, p.tx)),
      ]),
    ]);
  }
}
