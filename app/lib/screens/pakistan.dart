import 'dart:math' as math;
import 'package:flutter/material.dart' hide Badge;
import '../app.dart';
import '../art.dart';
import '../models.dart';
import '../widgets.dart';
import 'leagues.dart';
import 'home.dart';

/// The 2026-27 calendar as published before the season; the server can replace it.
final _season = [
  SeasonItem('President’s Trophy', DateTime(2026, 9, 12), DateTime(2026, 10, 28)), SeasonItem('Quaid-e-Azam Trophy', DateTime(2026, 11), DateTime(2026, 12, 17)),
  SeasonItem('National T20 Cup', DateTime(2027, 2, 5), DateTime(2027, 3, 6)),
];

class PakistanScreen extends StatelessWidget {
  const PakistanScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final a = App.of(context);
    return Column(children: [
      PageTop('Pakistan domestic', tools: [searchTool(context)]),
      Expanded(child: ListView(padding: const EdgeInsets.only(top: 6, bottom: navSpace), children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 0), child: Panel(pad: const EdgeInsets.fromLTRB(16, 15, 16, 16), child: Season(a.info.season.isEmpty ? _season : a.info.season))),
        Fresh<List<League>>(load: (s) => s.leagues(), every: 300, builder: (c, d, bad, again) {
          final l = (d ?? const <League>[]).where((x) => x.category == 'pakistan').toList()..sort((x, y) => (y.live * 9 + y.next) - (x.live * 9 + x.next)), p = Pal.of(c);
          if (d == null) return bad ? Offline(again) : const Waiting();
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (l.isNotEmpty) StandingsPanel(l.first.id, key: ValueKey(l.first.id), title: l.first.name),
            if (l.length > 1) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Panel(pad: EdgeInsets.zero, child: Column(children: [for (final x in l) ...[if (x != l.first) Divider(height: 1, thickness: 1, indent: 60, color: p.line), InkWell(onTap: () => openLeague(c, x), child: Padding(padding: const EdgeInsets.fromLTRB(16, 13, 12, 13), child: Row(children: [LeagueBall(x.short, size: 30), const SizedBox(width: 14), Expanded(child: Text(x.name, style: st(16, 400, p.tx))), Icon(Icons.chevron_right_rounded, size: 21, color: p.mu)])))]]))),
          ]);
        }),
        Heading(tr(context, 'Live now', 'Abhi live')), const MatchList(cat: 'pakistan', emptyEn: 'No domestic match is live', emptyUr: 'Abhi koi domestic match live nahi'),
        Heading(tr(context, 'Next matches', 'Agle matches')), const MatchList(when: 'next', cat: 'pakistan', take: 10),
        Heading(tr(context, 'Results', 'Nataij')), const MatchList(when: 'done', cat: 'pakistan', take: 6),
      ])),
    ]);
  }
}

/// The season as bars on a line of months, with today marked.
class Season extends StatelessWidget {
  final List<SeasonItem> items;
  final DateTime? today;
  const Season(this.items, {super.key, this.today});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), now = today ?? clock().toLocal(), scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.3);
    var from = items.first.from, to = items.first.to;
    for (final i in items) { if (i.from.isBefore(from)) from = i.from; if (i.to.isAfter(to)) to = i.to; }
    from = DateTime(from.year, from.month);
    to = DateTime(to.year, to.month + 1);
    final months = (to.year - from.year) * 12 + to.month - from.month;
    double pos(DateTime d) => ((d.year - from.year) * 12 + d.month - from.month + (d.day - 1) / 30.5) / months;
    const names = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return LayoutBuilder(builder: (c, z) {
      final w = z.maxWidth, row = 29.0 * scale, h = 26 * scale + items.length * row + 2, t = pos(now), on = t >= 0 && t <= 1;
      final style = st(14, 400, p.tx, h: 1.15);
      return SizedBox(height: h, child: Stack(clipBehavior: Clip.none, children: [
        for (var i = 0; i < months; i++) ...[
          Positioned(left: w * i / months, top: 24 * scale, bottom: 0, child: Container(width: 1, color: p.line)),
          Positioned(left: w * i / months + 3, top: 0, child: Text(names[(from.month - 1 + i) % 12], style: st(13.5, 400, p.mu))),
        ],
        if (on) Positioned(left: w * t - .7, top: 22 * scale, bottom: 0, child: Container(width: 1.4, color: p.red)),
        for (var i = 0; i < items.length; i++) () {
          final it = items[i], a = w * pos(it.from), b = w * pos(it.to.add(const Duration(days: 1))), live = !now.isBefore(it.from) && now.isBefore(it.to.add(const Duration(days: 1)));
          final tp = TextPainter(text: TextSpan(text: it.name, style: style), textScaler: MediaQuery.textScalerOf(context), textDirection: TextDirection.ltr)..layout();
          final tw = tp.width, inside = b - a > tw + 16, left = !inside && a > tw + 8 && (b + 7 + tw > w || pos(it.from) > t);
          tp.dispose();
          final y = 26 * scale + i * row;
          return Positioned(left: 0, right: 0, top: y, height: row - 6, child: Stack(clipBehavior: Clip.none, children: [
            Positioned(left: a, width: b - a, top: 0, bottom: 0, child: Container(alignment: Alignment.center, decoration: BoxDecoration(color: live ? leather : (p.dark ? const Color(0xFF34393C) : const Color(0xFFD5D6D2)), borderRadius: BorderRadius.circular(6)), child: inside ? Text(it.name, maxLines: 1, style: live ? style.copyWith(color: Colors.white) : style) : null)),
            if (!inside) Positioned(left: left ? a - tw - 7 : b + 7, top: 0, bottom: 0, child: Align(alignment: Alignment.centerLeft, child: ConstrainedBox(constraints: BoxConstraints(maxWidth: left ? tw + 2 : math.max(40, w - b - 7)), child: FittedBox(fit: BoxFit.scaleDown, child: ColoredBox(color: p.card, child: Text(it.name, maxLines: 1, style: style)))))),
          ]));
        }(),
        if (on) Positioned(left: w * t - 4, top: 19 * scale, child: Container(width: 8, height: 8, decoration: BoxDecoration(color: p.red, shape: BoxShape.circle))),
      ]));
    });
  }
}
