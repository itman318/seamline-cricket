import 'dart:math' as math;
import 'package:flutter/material.dart' hide Badge;
import '../app.dart';
import '../models.dart';
import '../widgets.dart';

/// Home is always the blue line and away the amber one, whoever is ahead. Checked for colour blindness on both backgrounds.
Color seriesOf(bool home, Pal p) => home ? (p.dark ? const Color(0xFF3E9FE0) : const Color(0xFF1769B5)) : (p.dark ? const Color(0xFFD08A12) : const Color(0xFFB87400));

class Worm {
  final String label;
  final bool home;
  final List<(double, int)> at; // overs, total
  final List<(double, int)> wickets;
  final List<int> perOver, wicketsPerOver;
  const Worm(this.label, this.home, this.at, this.wickets, this.perOver, this.wicketsPerOver);
  factory Worm.of(Match m, Innings i) {
    final at = <(double, int)>[(0, 0)], w = <(double, int)>[], per = <int>[], wp = <int>[];
    var tot = 0, legal = 0;
    for (final b in i.balls) {
      tot += b.r;
      if (b.legal) legal++;
      while (per.length <= b.over) { per.add(0); wp.add(0); }
      per[b.over] += b.r;
      if (b.k == 'wicket') { w.add((legal / 6, tot)); wp[b.over]++; }
      if (b.legal) at.add((legal / 6, tot));
    }
    if (at.last.$2 != tot) at.add((legal / 6, tot));
    return Worm(m.sideOf(i).short, i.home, at, w, per, wp);
  }
  int totalAt(double o) { var v = 0; for (final (x, t) in at) { if (x > o + .001) break; v = t; } return v; }
  double get end => at.last.$1;
}

class Graphs extends StatelessWidget {
  final Match m;
  const Graphs(this.m, {super.key});
  @override
  Widget build(BuildContext context) {
    final l = [for (final i in m.innings) if (i.complete) Worm.of(m, i)];
    if (l.isEmpty) return Note(Icons.show_chart_rounded, tr(context, 'No graph yet', 'Abhi graph nahi'), tr(context, 'Graphs need every ball from the start of the innings.', 'Graph ke liye innings ki har ball ka data chahiye.'));
    final p = Pal.of(context), overs = m.limit > 0 ? m.limit : l.map((w) => w.end.ceil()).reduce(math.max);
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: Panel(pad: const EdgeInsets.fromLTRB(16, 13, 12, 12), child: _WormChart(l, overs))),
      Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: Panel(pad: const EdgeInsets.fromLTRB(16, 13, 12, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr(context, 'Runs in each over', 'Har over ke runs'), style: hd(28, p.tx, h: 1.1)), Text(tr(context, 'A red dot is a wicket', 'Laal nishan wicket hai'), style: st(14, 500, p.mu)),
        for (final w in l) ...[const SizedBox(height: 12), Row(children: [Container(width: 11, height: 11, decoration: BoxDecoration(color: seriesOf(w.home, p), borderRadius: BorderRadius.circular(3))), const SizedBox(width: 7), Text(w.label, style: st(14.5, 700, p.tx))]), const SizedBox(height: 4), SizedBox(height: 122, width: double.infinity, child: CustomPaint(painter: _Bars(w, overs, p, l.expand((x) => x.perOver).fold(6, math.max))))],
      ]))),
    ]);
  }
}

class _WormChart extends StatefulWidget {
  final List<Worm> l;
  final int overs;
  const _WormChart(this.l, this.overs);
  @override
  State<_WormChart> createState() => _WormChartState();
}

class _WormChartState extends State<_WormChart> {
  double? touch;
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), t = touch;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(tr(context, 'Runs by over', 'Over ke sath runs'), style: hd(28, p.tx, h: 1.1)),
      SizedBox(height: 25, child: t == null ? FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(tr(context, 'Touch the graph to compare any over', 'Kisi bhi over par ungli rakhein'), style: st(14, 500, p.mu))) : Row(children: [Text('Over ${t.toStringAsFixed(0)}', style: st(14.5, 700, p.mu)), for (final w in widget.l) if (t <= w.end + .5) ...[const SizedBox(width: 14), Container(width: 11, height: 11, decoration: BoxDecoration(color: seriesOf(w.home, p), borderRadius: BorderRadius.circular(3))), const SizedBox(width: 6), Text('${w.label} ${w.totalAt(t)}', style: st(14.5, 800, p.tx))]])),
      const SizedBox(height: 6),
      LayoutBuilder(builder: (c, z) {
        void at(Offset o) => setState(() => touch = ((o.dx - _Line.left) / (z.maxWidth - _Line.left - _Line.right) * widget.overs).clamp(0, widget.overs).roundToDouble());
        return Semantics(label: [for (final w in widget.l) '${w.label} ${w.at.last.$2}'].join(', '), child: GestureDetector(onTapDown: (d) => at(d.localPosition), onHorizontalDragUpdate: (d) => at(d.localPosition), child: SizedBox(height: 214, width: double.infinity, child: CustomPaint(painter: _Line(widget.l, widget.overs, p, t)))));
      }),
    ]);
  }
}

void _text(Canvas c, String s, Offset o, TextStyle t, {double ax = 0}) {
  final p = TextPainter(text: TextSpan(text: s, style: t), textDirection: TextDirection.ltr)..layout();
  p.paint(c, Offset(o.dx - p.width * ax, o.dy - p.height / 2));
  p.dispose();
}

class _Line extends CustomPainter {
  static const left = 34.0, right = 48.0;
  final List<Worm> l;
  final int overs;
  final Pal p;
  final double? touch;
  const _Line(this.l, this.overs, this.p, this.touch);
  @override
  void paint(Canvas c, Size z) {
    final hi = l.map((w) => w.at.last.$2).reduce(math.max), step = hi <= 80 ? 20 : (hi <= 220 ? 50 : 100), top = math.max(step, ((hi + step * .12) / step).ceil() * step), h = z.height - 26, w = z.width - left - right;
    double X(double o) => left + w * (o / overs).clamp(0, 1);
    double Y(num r) => 6 + (h - 6) * (1 - r / top);
    final g = Paint()..color = p.line..strokeWidth = 1, ink = st(13, 600, p.mu, f: 'SofiaC');
    for (var r = 0; r <= top; r += step) { c.drawLine(Offset(left, Y(r)), Offset(left + w, Y(r)), g); _text(c, '$r', Offset(left - 7, Y(r)), ink, ax: 1); }
    final every = overs <= 10 ? 2 : (overs <= 20 ? 5 : (overs <= 50 ? 10 : (overs / 5).ceil()));
    for (var o = 0; o <= overs; o += every) _text(c, '$o', Offset(X(o.toDouble()), z.height - 9), ink, ax: .5);
    if (touch != null) c.drawLine(Offset(X(touch!), 6), Offset(X(touch!), h), Paint()..color = p.mu..strokeWidth = 1.2);
    final ends = <(double, Worm)>[];
    for (final s in l) {
      final path = Path()..moveTo(X(0), Y(0));
      for (final (o, t) in s.at.skip(1)) path.lineTo(X(o), Y(t));
      c.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..strokeJoin = StrokeJoin.round..strokeCap = StrokeCap.round..color = seriesOf(s.home, p));
      for (final (o, t) in s.wickets) { c.drawCircle(Offset(X(o), Y(t)), 5, Paint()..color = p.card); c.drawCircle(Offset(X(o), Y(t)), 3.4, Paint()..color = p.dark ? const Color(0xFFFF7A76) : cherry); }
      final e = Offset(X(s.end), Y(s.at.last.$2));
      c.drawCircle(e, 6, Paint()..color = p.card); c.drawCircle(e, 4.4, Paint()..color = seriesOf(s.home, p));
      ends.add((e.dy, s));
    }
    // names sit at the line ends, pushed apart when the scores are close
    ends.sort((a, b) => a.$1.compareTo(b.$1));
    var floor = 0.0;
    for (final (y, s) in ends) { final at = math.max(y, floor); floor = at + 17; final far = s.end > overs * .82; _text(c, s.label, Offset(X(s.end) + (far ? 9 : -9), far ? at : at - 12), st(13.5, 800, p.tx, f: 'SofiaC'), ax: far ? 0 : 1); }
  }
  @override
  bool shouldRepaint(_Line o) => true;
}

class _Bars extends CustomPainter {
  final Worm s;
  final int overs, hi;
  final Pal p;
  const _Bars(this.s, this.overs, this.p, this.hi);
  @override
  void paint(Canvas c, Size z) {
    const left = 34.0;
    final top = hi <= 10 ? 10 : (hi <= 20 ? 20 : 40), h = z.height - 22, w = z.width - left - 6, slot = w / overs, bar = math.min(14.0, math.max(2.0, slot - 2)), ink = st(13, 600, p.mu, f: 'SofiaC');
    double Y(num r) => 12 + (h - 12) * (1 - r / top);
    for (final r in [0, top ~/ 2, top]) { c.drawLine(Offset(left, Y(r)), Offset(left + w, Y(r)), Paint()..color = p.line); _text(c, '$r', Offset(left - 7, Y(r)), ink, ax: 1); }
    for (var i = 0; i < s.perOver.length && i < overs; i++) {
      final x = left + slot * i + (slot - bar) / 2, y = Y(s.perOver[i]);
      if (s.perOver[i] > 0) c.drawRRect(RRect.fromRectAndCorners(Rect.fromLTRB(x, y, x + bar, h), topLeft: Radius.circular(math.min(4, bar / 2)), topRight: Radius.circular(math.min(4, bar / 2))), Paint()..color = seriesOf(s.home, p));
      for (var k = 0; k < s.wicketsPerOver[i]; k++) c.drawCircle(Offset(x + bar / 2, math.max(4, y - 6 - k * 8)), 3, Paint()..color = p.dark ? const Color(0xFFFF7A76) : cherry);
    }
    final every = overs <= 20 ? 5 : (overs <= 50 ? 10 : (overs / 5).ceil());
    for (var o = every; o <= overs; o += every) _text(c, '$o', Offset(left + slot * (o - .5), z.height - 8), ink, ax: .5);
  }
  @override
  bool shouldRepaint(_Bars o) => true;
}
