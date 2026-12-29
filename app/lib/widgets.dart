import 'package:flutter/material.dart' hide Badge;
import 'app.dart';
import 'art.dart';
import 'commentary.dart';
import 'flags.dart';
import 'models.dart';
import 'screens/match.dart';

const double navSpace = 112;

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets pad;
  final VoidCallback? onTap;
  final double radius;
  final Color? tint;
  const Panel({super.key, required this.child, this.pad = const EdgeInsets.all(16), this.onTap, this.radius = 22, this.tint});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), r = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: r, gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.cardTop, p.card]), border: Border.all(color: p.dark ? const Color(0x17FFFFFF) : const Color(0xFFE2DAE6)), boxShadow: p.dark ? null : const [BoxShadow(color: Color(0x14301040), blurRadius: 14, offset: Offset(0, 5))]),
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: r, gradient: tint == null ? null : LinearGradient(colors: [tint!.withValues(alpha: p.dark ? .42 : .22), tint!.withValues(alpha: 0)], stops: const [0, .85])),
        child: Material(type: MaterialType.transparency, child: InkWell(borderRadius: r, onTap: onTap, child: Padding(padding: pad, child: child))),
      ),
    );
  }
}

class LivePill extends StatelessWidget {
  final String text;
  final bool live;
  const LivePill({super.key, this.text = 'LIVE', this.live = true});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(8, 3, 10, 3), decoration: BoxDecoration(color: live ? cherry : gold, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [if (live) Container(width: 6, height: 6, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)), SizedBox(width: live ? 5 : 2), Text(text, style: st(11.5, 800, live ? Colors.white : const Color(0xFF2A1A02)))]),
      );
}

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
          Padding(padding: const EdgeInsets.only(right: 8), child: Semantics(selected: i == at, button: true, child: Material(color: i == at ? p.tx : p.chip, borderRadius: BorderRadius.circular(22), child: InkWell(borderRadius: BorderRadius.circular(22), onTap: () => onPick(i), child: Container(constraints: const BoxConstraints(minHeight: 42), alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(items[i], style: st(14.5, 700, i == at ? p.bg : p.tx))))))),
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
    return Padding(padding: const EdgeInsets.fromLTRB(20, 22, 12, 8), child: Row(children: [
      Expanded(child: Semantics(header: true, child: Text(text, style: st(20, 800, p.tx)))),
      if (action != null) TextButton(onPressed: onAction, style: TextButton.styleFrom(foregroundColor: p.mu, minimumSize: const Size(48, 40)), child: Row(children: [Text(action!, style: st(14, 600, p.mu)), Icon(Icons.chevron_right_rounded, size: 20, color: p.mu)])),
    ]));
  }
}

class RoundButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color, ink;
  const RoundButton(this.icon, this.label, this.onTap, {super.key, this.color, this.ink});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return IconButton(onPressed: onTap, tooltip: label, icon: Icon(icon, size: 22, color: ink ?? p.tx), style: IconButton.styleFrom(backgroundColor: color ?? p.chip, minimumSize: const Size(44, 44)));
  }
}

/// Screen title row used by the four main tabs.
class TopTitle extends StatelessWidget {
  final String text;
  final List<Widget> actions;
  const TopTitle(this.text, {super.key, this.actions = const []});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(20, 14, 16, 14), child: Row(children: [Expanded(child: Semantics(header: true, child: Text(text, style: st(30, 800, Pal.of(context).tx, h: 1.1)))), ...actions]));
}

/// Page background with a soft light in one corner.
class Glow extends StatelessWidget {
  final Widget child;
  final Color color;
  final Alignment at;
  const Glow({super.key, required this.child, this.color = const Color(0xFFC3222D), this.at = const Alignment(.8, -1)});
  @override
  Widget build(BuildContext context) => Stack(children: [
        Positioned(top: 0, left: 0, right: 0, height: 300, child: IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(center: at, radius: .95, colors: [color.withValues(alpha: Pal.of(context).dark ? .42 : .16), color.withValues(alpha: 0)]))))),
        child,
      ]);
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
    return Padding(padding: const EdgeInsets.fromLTRB(32, 36, 32, 24), child: Column(children: [
      Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: p.chip, shape: BoxShape.circle), child: Icon(icon, size: 30, color: p.mu)),
      const SizedBox(height: 14), Text(title, textAlign: TextAlign.center, style: st(18, 800, p.tx)), const SizedBox(height: 4), Text(text, textAlign: TextAlign.center, style: st(15, 500, p.mu, h: 1.35)),
      if (action != null) Padding(padding: const EdgeInsets.only(top: 16), child: FilledButton(onPressed: onAction, child: Text(action!, style: st(15, 700, Colors.white)))),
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
    return Container(margin: const EdgeInsets.fromLTRB(16, 0, 16, 10), padding: const EdgeInsets.fromLTRB(14, 4, 4, 4), decoration: BoxDecoration(color: p.chip, borderRadius: BorderRadius.circular(16)), child: Row(children: [Icon(Icons.wifi_off_rounded, size: 18, color: p.mu), const SizedBox(width: 10), Expanded(child: Text(tr(context, 'These scores may be old', 'Yeh scores purane ho sakte hain'), style: st(14, 600, p.tx))), TextButton(onPressed: again, child: Text(tr(context, 'Try again', 'Dobara'), style: st(14, 700, goldInk(p))))]));
  }
}

class Waiting extends StatelessWidget {
  const Waiting({super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Column(children: [for (var i = 0; i < 4; i++) Container(margin: const EdgeInsets.fromLTRB(16, 0, 16, 12), height: 104, decoration: BoxDecoration(color: p.chip.withValues(alpha: .55 - i * .1), borderRadius: BorderRadius.circular(22)))]);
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

/// One match in a list: both sides, their scores, and where it stands.
class MatchCard extends StatelessWidget {
  final Match m;
  final bool showLeague;
  const MatchCard(this.m, {super.key, this.showLeague = true});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), app = App.of(context), bell = app.bells.contains(m.id);
    Widget row(Side s, bool home) {
      final i = m.of(home).toList(), cur = m.live && m.now?.home == home;
      return Padding(padding: const EdgeInsets.only(top: 9), child: Row(children: [
        Badge.side(s, size: 27), const SizedBox(width: 11),
        Expanded(child: Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: st(17, cur || !m.live ? 700 : 500, p.tx))),
        if (cur && m.limit > 0 && i.last.o != null) Padding(padding: const EdgeInsets.only(right: 8), child: Text('${i.last.o} ov', style: st(13, 500, p.mu))),
        for (var k = 0; k < i.length; k++) Text('${i[k].score}${k < i.length - 1 ? ' & ' : ''}', style: st(k == i.length - 1 && cur ? 23 : 21, k == i.length - 1 && (cur || m.done) ? 800 : 700, k == i.length - 1 && (cur || m.done) ? p.tx : p.mu, f: 'SofiaX')),
      ]));
    }
    final say = m.status == 'next' ? '' : situation(m, app.ui);
    return Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 11), child: Panel(
      onTap: () => openMatch(context, m), pad: const EdgeInsets.fromLTRB(16, 13, 14, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (m.status == 'live') const Padding(padding: EdgeInsets.only(right: 9), child: LivePill()) else if (m.status == 'break') Padding(padding: const EdgeInsets.only(right: 9), child: Text(m.statusText.isEmpty ? 'Break' : m.statusText, style: st(13, 700, goldInk(p)))),
          Expanded(child: Text([if (showLeague) m.league, if (m.round.isNotEmpty) m.round].join(', '), maxLines: 1, overflow: TextOverflow.ellipsis, style: st(13.5, 600, p.mu))),
          if (m.status == 'next') SizedBox(height: 26, child: IconButton(padding: EdgeInsets.zero, tooltip: tr(context, 'Remind me', 'Yaad dilana'), onPressed: () => ring(context, m), icon: Icon(bell ? Icons.notifications_active_rounded : Icons.notifications_none_rounded, size: 23, color: bell ? goldInk(p) : p.mu)))
          else if (m.done) Text(dayOf(context, m.start), style: st(13, 600, p.mu)),
        ]),
        row(m.home, true), row(m.away, false),
        if (m.status == 'next') Padding(padding: const EdgeInsets.only(top: 11), child: Text('${dayOf(context, m.start)}, ${clockOf(m.start)}', style: st(14.5, 700, goldInk(p))))
        else if (say.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 11), child: Text(say, maxLines: 2, overflow: TextOverflow.ellipsis, style: st(14, 600, m.status == 'live' ? goldInk(p) : p.mu))),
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
    final p = Pal.of(context), nrr = rows.any((r) => r.nrr.isNotEmpty);
    Widget cell(String t, double w, TextStyle s) => SizedBox(width: w, child: Text(t, textAlign: TextAlign.right, maxLines: 1, style: s));
    final h = st(13, 600, p.mu), n = st(15.5, 500, p.mu, f: 'SofiaC');
    Widget line(List<Widget> c, {bool on = false}) => Container(margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 1), padding: const EdgeInsets.fromLTRB(8, 5, 8, 5), decoration: BoxDecoration(color: on ? gold.withValues(alpha: .13) : null, borderRadius: BorderRadius.circular(10)), child: Row(children: c));
    return Column(children: [
      line([Expanded(child: Text('Team', style: h)), for (final x in ['P', 'W', 'L', 'D']) cell(x, 23, h), if (nrr) cell('NRR', 46, h), cell('Pts', 34, h)]),
      for (final r in rows) line(on: r.place <= top, [
        SizedBox(width: 18, child: Text('${r.place}', style: st(14, 700, r.place <= top ? goldInk(p) : p.mu, f: 'SofiaC'))), Badge(r.team, countryOf(r.team), size: 23), const SizedBox(width: 8),
        Expanded(child: Text(r.team, maxLines: 1, overflow: TextOverflow.ellipsis, style: st(15.5, r.place <= top ? 700 : 600, p.tx))),
        for (final x in [r.played, r.won, r.lost, r.drawn]) cell(x.isEmpty ? '-' : x, 23, n), if (nrr) cell(r.nrr, 46, n), cell(r.points, 34, st(18, 800, p.tx, f: 'SofiaC')),
      ]),
    ]);
  }
}
