import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'app.dart';
import 'flags.dart';
import 'models.dart';

/// Two rows of stitches along a curve: the mark that runs through the whole app.
void stitches(Canvas c, Path path, Paint p, {double gap = 4, double len = 7, double step = 9}) {
  for (final m in path.computeMetrics()) {
    for (var d = step / 2; d < m.length; d += step) {
      final t = m.getTangentForOffset(d);
      if (t == null) continue;
      final v = t.vector, n = Offset(-v.dy, v.dx);
      for (final s in const [-1.0, 1.0]) {
        final a = t.position + n * (s * gap);
        c.drawLine(a, a + n * (s * len) + v * (len * .75), p);
      }
    }
  }
}

class StadiumPainter extends CustomPainter {
  final double horizon, lamp;
  final int seed;
  const StadiumPainter({this.horizon = .42, this.lamp = .08, this.seed = 7});
  @override
  void paint(Canvas c, Size z) {
    final w = z.width, h = z.height, hz = h * horizon, mx = w / 2, r = math.Random(seed), all = Offset.zero & z;
    c.clipRect(all);
    c.drawRect(all, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF0A0D2B), Color(0xFF2A1745), Color(0xFF8A2F4C)], stops: [0, .2, .42]).createShader(all));
    final p = Paint();
    for (var i = 0; i < 46; i++) c.drawCircle(Offset(r.nextDouble() * w, r.nextDouble() * hz * .62), .3 + r.nextDouble() * .55, p..color = Colors.white.withValues(alpha: .2 + r.nextDouble() * .5));
    double top(double t) => hz - h * .105 - math.sin(math.pi * t) * h * .03;
    final roof = Path()..moveTo(-5, top(0))..quadraticBezierTo(mx, hz - h * .17, w + 5, top(1));
    c.drawPath(Path.from(roof)..lineTo(w + 5, hz + h * .3)..lineTo(-5, hz + h * .3)..close(), p..color = const Color(0xFF171026));
    c.drawPath(roof, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.4..color = const Color(0xBFFFD9A0));
    const crowd = [Color(0xFFFFE9C9), Color(0xFF7FC7A0), Color(0xFFF0C35A), Color(0xFFC9D4FF), Color(0xFFE0777A), Color(0xFF5FA8E8), Colors.white];
    final rows = ((h * .16 + 4) / 3.1).ceil(), cols = (w / 3.1).ceil();
    for (var y = 0; y < rows; y++) for (var x = 0; x < cols; x++) {
      final t = (x + r.nextDouble() * .6) / cols;
      c.drawCircle(Offset(t * w, top(t) + 5 + y * 3.1), 1.02, p..color = crowd[r.nextInt(7)].withValues(alpha: .12 + r.nextDouble() * .63));
    }
    final fy = hz + h * .02, ry = h * .75, cy = hz + h * .25;
    for (var i = 0; i < 9; i++) {
      final q = 1 - i * .105;
      c.drawOval(Rect.fromCenter(center: Offset(mx, cy + (fy + ry - cy) * q), width: w * 1.96 * q, height: ry * 2 * q), p..color = i.isEven ? const Color(0xFF2A8A4C) : const Color(0xFF237A43));
    }
    final line = Paint()..style = PaintingStyle.stroke..color = const Color(0xD9FFF6E6)..strokeWidth = 1.6;
    c.drawOval(Rect.fromCenter(center: Offset(mx, fy + ry), width: w * 1.91, height: ry * 1.93), line);
    final ring = Path()..addOval(Rect.fromCenter(center: Offset(mx, cy), width: w * .72, height: h * .26));
    for (final m in ring.computeMetrics()) for (var d = 0.0; d < m.length; d += 7) c.drawPath(m.extractPath(d, d + 3), Paint()..style = PaintingStyle.stroke..color = const Color(0x80FFFFFF));
    c.drawPath(Path()..moveTo(mx - w * .022, cy - h * .075)..lineTo(mx + w * .022, cy - h * .075)..lineTo(mx + w * .052, cy + h * .085)..lineTo(mx - w * .052, cy + h * .085)..close(), p..color = const Color(0xFF8F7450));
    for (final sx in [w * .13, w * .87]) {
      final ty = h * lamp, d = sx < mx ? 1.0 : -1.0;
      c.drawLine(Offset(sx, ty + 8), Offset(sx, hz - h * .08), Paint()..color = const Color(0xFF6B5F80)..strokeWidth = 2.2);
      final beam = Path()..moveTo(sx - 8, ty + 4)..lineTo(mx + d * w * .4, hz + h * .42)..lineTo(mx - d * w * .1, hz + h * .42)..lineTo(sx + 8, ty + 4)..close();
      c.drawPath(beam, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [const Color(0xFFFFF3CF).withValues(alpha: .28), const Color(0x00FFF3CF)]).createShader(beam.getBounds()));
      final g = Rect.fromCircle(center: Offset(sx, ty + 5), radius: h * .17);
      c.drawRect(g, Paint()..shader = const RadialGradient(colors: [Color(0xF2FFFBEA), Color(0x73FFE9B0), Color(0x00FFE0A0)], stops: [0, .25, 1]).createShader(g));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(sx - 13, ty, 26, 11), const Radius.circular(2)), p..color = const Color(0xFF2A2338));
      for (var a = 0; a < 5; a++) for (var b = 0; b < 2; b++) c.drawCircle(Offset(sx - 10 + a * 5, ty + 3 + b * 5), 1.9, p..color = const Color(0xFFFFFBEA));
    }
  }
  @override
  bool shouldRepaint(StadiumPainter o) => o.horizon != horizon || o.lamp != lamp;
}

const _gloss = RadialGradient(center: Alignment(-.3, -.6), radius: .95, colors: [Color(0x6BFFFFFF), Color(0x0FFFFFFF), Color(0x00000000), Color(0x52000000)], stops: [0, .35, .7, 1]);

class _BallPaint extends CustomPainter {
  final Color a, b;
  final bool side;
  const _BallPaint(this.a, this.b, {this.side = false});
  @override
  void paint(Canvas c, Size z) {
    final r = z.width / 2, box = Offset.zero & z, o = Offset(r, r);
    c.clipPath(Path()..addOval(box));
    c.drawCircle(o, r, Paint()..shader = RadialGradient(center: const Alignment(-.32, -.48), radius: .95, colors: [a, a, b], stops: const [0, .45, 1]).createShader(box));
    final p = Paint()..color = ivory.withValues(alpha: side ? 1 : .75)..strokeWidth = r * (side ? .085 : .05)..strokeCap = StrokeCap.round;
    if (side) {
      // the raised seam of a cricket ball: a middle line with two rows of stitches on each side
      c.save();
      c.translate(r, r);
      c.rotate(.42);
      final n = r > 24 ? 11 : 7, gap = 2 * r / n;
      p.strokeWidth = r * (r > 24 ? .06 : .09);
      for (final q in const [-1.0, 1.0]) for (final (x, y) in r > 24 ? const [(.07, .2), (.27, .36)] : const [(.1, .32)]) for (var i = 0; i < n; i++) c.drawLine(Offset(q * r * x, -r + gap * (i + .5)), Offset(q * r * y, -r + gap * (i + .5) + r * .045), p);
      c.drawLine(Offset(0, -r), Offset(0, r), Paint()..color = const Color(0xFF5E0B13)..strokeWidth = r * .035);
      c.restore();
    } else {
      for (final s in const [-1.0, 1.0]) stitches(c, Path()..moveTo(r * .05, r + s * r * .75)..quadraticBezierTo(r * .98, r + s * r * .98, r * 1.95, r + s * r * .75), p, gap: r * .055, len: r * .13, step: r * .21);
    }
    c.drawCircle(o, r, Paint()..shader = _gloss.createShader(box));
  }
  @override
  bool shouldRepaint(_BallPaint o) => o.a != a || o.b != b;
}

const _lc = {
  'PSL': [0xFF18A06A, 0xFF07492F], 'IPL': [0xFF3F6BE0, 0xFF172A78], 'BBL': [0xFFF08A2C, 0xFF93400A], 'BPL': [0xFFE0484F, 0xFF7A131D], 'SA20': [0xFF1FA3B5, 0xFF0A4C5B], '100': [0xFFC445B4, 0xFF5C1457], '100W': [0xFFC445B4, 0xFF5C1457], 'CPL': [0xFFE3A01E, 0xFF8F5A06], 'ILT20': [0xFF7A5BE0, 0xFF33217E],
  'MLC': [0xFFD9434B, 0xFF6E121C], 'LPL': [0xFF3C8FE6, 0xFF133F7E], 'T20': [0xFF4E9E38, 0xFF1F5315], 'SS': [0xFF5C6F86, 0xFF25303F], 'NPL': [0xFFD8487E, 0xFF6E1437], 'WBBL': [0xFFE8704F, 0xFF8A2D18], 'WPL': [0xFF9A56D8, 0xFF451A78], 'T10': [0xFF2CA79B, 0xFF0C514B], 'QEA': [0xFF1E9A8A, 0xFF0B473F], 'NT20': [0xFF2E9A55, 0xFF104D27], 'PT': [0xFFB88A2A, 0xFF5E4410], 'INT': [0xFFC3222D, 0xFF6A0F18],
};
List<Color> leagueColors(String s) {
  final k = _lc[s];
  if (k != null) return [Color(k[0]), Color(k[1])];
  final h = s.codeUnits.fold(7, (a, c) => a * 31 + c) % 360;
  return [HSLColor.fromAHSL(1, h.toDouble(), .5, .46).toColor(), HSLColor.fromAHSL(1, h.toDouble(), .6, .2).toColor()];
}

/// Every league is a cricket ball in its own colour, never a copied logo.
class LeagueBall extends StatelessWidget {
  final String label;
  final double size;
  const LeagueBall(this.label, {super.key, this.size = 58});
  @override
  Widget build(BuildContext context) {
    final c = leagueColors(label);
    return ExcludeSemantics(child: SizedBox.square(dimension: size, child: CustomPaint(painter: _BallPaint(c[0], c[1]), child: Padding(padding: EdgeInsets.symmetric(horizontal: size * .1), child: Center(child: FittedBox(child: Text(label, textScaler: TextScaler.noScaling, style: st(size * .36, 800, Colors.white, f: 'SofiaC'))))))));
  }
}

class Logo extends StatelessWidget {
  final double size;
  const Logo({super.key, this.size = 30});
  @override
  Widget build(BuildContext context) => SizedBox.square(dimension: size, child: const CustomPaint(painter: _BallPaint(Color(0xFFE8444D), Color(0xFF7A0F1A), side: true)));
}

class _Shield extends CustomPainter {
  final Color a, b;
  const _Shield(this.a, this.b);
  @override
  void paint(Canvas c, Size z) {
    final x = z.width / 2, r = x * .94;
    double X(double v) => x + v * r;
    double Y(double v) => z.height / 2 + v * r * .98;
    final p = Path()..moveTo(X(0), Y(-1.02))..quadraticBezierTo(X(.5), Y(-.78), X(.92), Y(-.8))..lineTo(X(.92), Y(.1))..quadraticBezierTo(X(.88), Y(.75), X(0), Y(1.04))..quadraticBezierTo(X(-.88), Y(.75), X(-.92), Y(.1))..lineTo(X(-.92), Y(-.8))..quadraticBezierTo(X(-.5), Y(-.78), X(0), Y(-1.02))..close();
    c.drawPath(p, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [a, b]).createShader(Offset.zero & z));
    c.drawPath(p, Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(.8, r * .06)..color = const Color(0x66FFFFFF));
  }
  @override
  bool shouldRepaint(_Shield o) => o.a != a;
}

/// A country shows its flag; a club shows a shield with its letters.
class Badge extends StatelessWidget {
  final String name, country;
  final double size;
  const Badge(this.name, this.country, {super.key, this.size = 32});
  Badge.side(Side s, {super.key, this.size = 32}) : name = s.name, country = s.country;
  @override
  Widget build(BuildContext context) {
    final code = flagCodes[country], px = (size * MediaQuery.devicePixelRatioOf(context)).ceil();
    Widget w;
    if (code != null || country == 'West Indies') {
      w = Container(
        width: size, height: size, clipBehavior: Clip.antiAlias, decoration: const BoxDecoration(shape: BoxShape.circle),
        foregroundDecoration: BoxDecoration(shape: BoxShape.circle, gradient: _gloss, border: Border.all(color: const Color(0x8CFFFFFF), width: math.max(1, size * .028))),
        child: code != null ? Image.asset('assets/flags/$code.png', width: size, height: size, cacheWidth: math.min(192, px), fit: BoxFit.cover, gaplessPlayback: true) : _letters('WI', const [Color(0xFF7B1E3A), Color(0xFF2E7D4F)]),
      );
    } else {
      final h = (name.codeUnits.fold(11, (a, c) => a * 33 + c) % 12) * 30.0, a = HSLColor.fromAHSL(1, h, .55, .44).toColor(), b = HSLColor.fromAHSL(1, h, .6, .24).toColor();
      w = SizedBox.square(dimension: size, child: CustomPaint(painter: _Shield(a, b), child: Padding(padding: EdgeInsets.all(size * .14), child: Center(child: FittedBox(child: Text(shortOf(name), textScaler: TextScaler.noScaling, style: st(size * .36, 800, Colors.white, f: 'SofiaC')))))));
    }
    return ExcludeSemantics(child: w);
  }
  Widget _letters(String t, List<Color> c) => DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c[0], c[0], c[1], c[1]], stops: const [0, .64, .64, 1])), child: Center(child: Text(t, textScaler: TextScaler.noScaling, style: st(size * .38, 800, Colors.white, f: 'SofiaC'))));
}

class BallChip extends StatelessWidget {
  final Ball ball;
  final double size;
  final bool ring;
  const BallChip(this.ball, {super.key, this.size = 29, this.ring = false});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), k = ball.k;
    final fill = k == 'wicket' ? cherry : (k == 'run' && ball.r == 6 ? gold : (k == 'run' && ball.r == 4 ? sky : null));
    final dot = k == 'run' && ball.r == 0;
    Widget w = Container(
      width: size, height: size, alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: fill ?? p.chip, border: fill == null ? Border.all(color: p.dim) : null),
      foregroundDecoration: fill == null ? null : const BoxDecoration(shape: BoxShape.circle, gradient: _gloss),
      child: dot ? Container(width: size * .17, height: size * .17, decoration: BoxDecoration(shape: BoxShape.circle, color: p.mu))
          : Padding(padding: EdgeInsets.all(size * .1), child: FittedBox(child: Text(ball.chip, textScaler: TextScaler.noScaling, style: st(size * .56, 800, fill == null ? p.tx : (fill == gold ? const Color(0xFF2A1A02) : Colors.white), f: 'SofiaC')))),
    );
    if (ring) w = Container(padding: const EdgeInsets.all(2.5), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: p.tx, width: 1.8)), child: w);
    return Semantics(label: dot ? 'dot' : ball.chip, excludeSemantics: true, child: w);
  }
}

class SeamLine extends CustomPainter {
  final Color color;
  const SeamLine(this.color);
  @override
  void paint(Canvas c, Size z) => stitches(c, Path()..moveTo(0, z.height / 2)..lineTo(z.width, z.height / 2), Paint()..color = color..strokeWidth = 1.1..strokeCap = StrokeCap.round, gap: 2.5, len: 5, step: 10);
  @override
  bool shouldRepaint(SeamLine o) => o.color != color;
}
class CornerSeam extends CustomPainter {
  const CornerSeam();
  @override
  void paint(Canvas c, Size z) { c.clipRect(Offset.zero & z); stitches(c, Path()..moveTo(z.width * .4, -20)..quadraticBezierTo(z.width * 1.08, z.height * .2, z.width * 1.05, z.height * 1.15), Paint()..color = const Color(0x38F6E8D4)..strokeWidth = 1.6..strokeCap = StrokeCap.round, gap: 4, len: 8, step: 13); }
  @override
  bool shouldRepaint(CornerSeam o) => false;
}
