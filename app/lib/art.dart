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

/// Two colours meeting along the seam of a ball. Teams, leagues and the app's own mark are all drawn with it.
class SeamSplit extends CustomPainter {
  final Color a, b;
  final double top, end; // where the seam starts and ends, as shares of the width
  const SeamSplit(this.a, this.b, {this.top = .73, this.end = .60});
  Path seam(Size z) => Path()..moveTo(z.width * top, 0)..cubicTo(z.width * (top + .05), z.height * .38, z.width * (end - .07), z.height * .60, z.width * end, z.height);
  @override
  void paint(Canvas c, Size z) {
    final box = Offset.zero & z;
    c.clipRect(box);
    c.drawRect(box, Paint()..color = b);
    c.drawPath(seam(z)..lineTo(0, z.height)..lineTo(0, 0)..close(), Paint()..color = a);
    // each side casts a little shade into the seam, so it reads as raised
    c.drawPath(seam(z), Paint()..style = PaintingStyle.stroke..strokeWidth = 30..color = const Color(0x1F000000));
    c.drawPath(seam(z), Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = const Color(0x73000000));
    final thread = Paint()..strokeWidth = 2.2..strokeCap = StrokeCap.round..color = ivory;
    stitches(c, seam(z), thread, gap: 4.5, len: 6.5, step: 10.5);
  }
  @override
  bool shouldRepaint(SeamSplit o) => o.a != a || o.b != b || o.top != top || o.end != end;
}

/// A round cap in one colour with a stitched seam down its right side.
class _Cap extends CustomPainter {
  final Color a, b;
  const _Cap(this.a, this.b);
  @override
  void paint(Canvas c, Size z) {
    final r = z.width / 2, box = Offset.zero & z;
    c.save();
    c.clipPath(Path()..addOval(box));
    c.drawRect(box, Paint()..color = a);
    final seam = Path()..moveTo(r * 1.28, -r * .1)..quadraticBezierTo(r * 1.98, r, r * 1.28, r * 2.1);
    c.drawPath(Path.from(seam)..lineTo(r * 2.2, r * 2.1)..lineTo(r * 2.2, -r * .1)..close(), Paint()..color = b);
    stitches(c, seam, Paint()..strokeWidth = math.max(.9, r * .045)..strokeCap = StrokeCap.round..color = ivory.withValues(alpha: .9), gap: r * .05, len: r * .1, step: r * .22);
    c.restore();
  }
  @override
  bool shouldRepaint(_Cap o) => o.a != a || o.b != b;
}

/// The mark: a red ball and a white ball, joined at the seam.
class MarkPainter extends CustomPainter {
  const MarkPainter();
  @override
  void paint(Canvas c, Size z) {
    final r = z.width / 2, box = Offset.zero & z;
    c.save();
    c.clipPath(Path()..addOval(box));
    c.drawRect(box, Paint()..color = const Color(0xFFF8F3E4));
    final seam = Path()..moveTo(r * 1.62, -r * .1)..cubicTo(r * 1.5, r * .75, r * .5, r * 1.25, r * .38, r * 2.1);
    c.drawPath(Path.from(seam)..lineTo(-r * .2, r * 2.1)..lineTo(-r * .2, -r * .1)..close(), Paint()..color = cherry);
    c.drawPath(seam, Paint()..style = PaintingStyle.stroke..strokeWidth = r * .07..color = const Color(0xFF0C3A2D));
    for (final m in seam.computeMetrics()) {
      final n = r < 24 ? 5 : 8, step = m.length / n;
      for (var i = 0; i < n; i++) {
        final t = m.getTangentForOffset(step * (i + .5))!, v = t.vector, q = Offset(-v.dy, v.dx);
        // ivory thread on the red side, red thread on the white side
        for (final (s, col) in const [(1.0, Color(0xFFF8F3E4)), (-1.0, cherry)]) {
          final a = t.position + q * (s * r * .13);
          c.drawLine(a, a + q * (s * r * .2) + v * (r * .13), Paint()..strokeWidth = r * .075..strokeCap = StrokeCap.round..color = col);
        }
      }
    }
    c.restore();
  }
  @override
  bool shouldRepaint(MarkPainter o) => false;
}

const _lc = {
  'PSL': [0xFF0F7F50, 0xFF07492F], 'IPL': [0xFF3159CC, 0xFF172A78], 'BBL': [0xFFF08A2C, 0xFF93400A], 'BPL': [0xFFC22F3C, 0xFF7A131D], 'SA20': [0xFF0F7686, 0xFF0A4C5B], '100': [0xFFAE2F9F, 0xFF5C1457], '100W': [0xFFAE2F9F, 0xFF5C1457], 'CPL': [0xFFE3A01E, 0xFF8F5A06], 'ILT20': [0xFF6446CB, 0xFF33217E],
  'MLC': [0xFFB92E3A, 0xFF6E121C], 'LPL': [0xFF2168BC, 0xFF133F7E], 'T20': [0xFF35782A, 0xFF1F5315], 'SS': [0xFF5C6F86, 0xFF25303F], 'NPL': [0xFFC03068, 0xFF6E1437], 'WBBL': [0xFFB54826, 0xFF8A2D18], 'WPL': [0xFF7F40BD, 0xFF451A78], 'T10': [0xFF14776D, 0xFF0C514B], 'QEA': [0xFF127267, 0xFF0B473F], 'NT20': [0xFF1F7A42, 0xFF104D27], 'PT': [0xFFB88A2A, 0xFF5E4410], 'INT': [0xFFC3222D, 0xFF6A0F18],
};
List<Color> leagueColors(String s) {
  final k = _lc[s];
  if (k != null) return [Color(k[0]), Color(k[1])];
  final h = s.codeUnits.fold(7, (a, c) => a * 31 + c) % 360;
  return [HSLColor.fromAHSL(1, h.toDouble(), .5, .46).toColor(), HSLColor.fromAHSL(1, h.toDouble(), .6, .2).toColor()];
}

/// The colours a side plays in: the main one, and a second for when both sides are too close.
const _tc = {
  'Pakistan': [0xFF0B7A45, 0xFFF3C846], 'India': [0xFF1B5FC6, 0xFFF27A1F], 'Australia': [0xFFF5B81C, 0xFF0B5B3B], 'England': [0xFFC4122F, 0xFF1B2F6B], 'New Zealand': [0xFF20272C, 0xFF9FB3BD], 'South Africa': [0xFF067A5B, 0xFFF4C430], 'Sri Lanka': [0xFF1C3F9E, 0xFFF2B21C],
  'Bangladesh': [0xFF0A6B4B, 0xFFDD2F3B], 'Afghanistan': [0xFF1257B8, 0xFFCF2B31], 'West Indies': [0xFF7D1534, 0xFFF0A81E], 'Ireland': [0xFF12803F, 0xFF1D2E70], 'Zimbabwe': [0xFFD0222B, 0xFFF4B41A], 'Nepal': [0xFFC61F3D, 0xFF1F3F94], 'Scotland': [0xFF2B2F86, 0xFFB9C6E8], 'Netherlands': [0xFFEF6A1C, 0xFF1B3F8B],
  'United Arab Emirates': [0xFFC6202E, 0xFF0E6B46], 'Namibia': [0xFF1A3D8C, 0xFFD23B3B], 'United States': [0xFF23408E, 0xFFC6202E], 'Oman': [0xFFC21F2D, 0xFF0F7A45],
};
/// Clubs are found by the city or state in their name, whatever the provider adds to it.
const _cc = {
  'Lahore': 0xFF1C7F3F, 'Karachi': 0xFF1B4DA6, 'Quetta': 0xFF5D2A8A, 'Islamabad': 0xFFC8242F, 'Peshawar': 0xFFF2BE1F, 'Multan': 0xFF0C7C86, 'Sialkot': 0xFF8A3B12, 'Faisalabad': 0xFF2F4858, 'Rawalpindi': 0xFF9C1F55, 'Hyderabad': 0xFFEE6A1B, 'Abbottabad': 0xFF3C5A99,
  'Mumbai': 0xFF1A57A6, 'Chennai': 0xFFF4C01E, 'Kolkata': 0xFF4C2A7D, 'Bengaluru': 0xFFB81F2C, 'Bangalore': 0xFFB81F2C, 'Delhi': 0xFF1F4FB0, 'Rajasthan': 0xFFCB2170, 'Punjab': 0xFFCF2230, 'Gujarat': 0xFF1C2C4C, 'Lucknow': 0xFF0B7FA6,
  'Sydney': 0xFFC2237F, 'Perth': 0xFFEF7A1A, 'Melbourne': 0xFF0E7F52, 'Brisbane': 0xFF0B7F86, 'Adelaide': 0xFF1A6FBF, 'Hobart': 0xFF5A2D82,
  'Dhaka': 0xFF7D1F6B, 'Sylhet': 0xFF0D7A55, 'Rangpur': 0xFF1B66B5, 'Chattogram': 0xFFC43A1D, 'Khulna': 0xFF8A1F3A, 'Barishal': 0xFFC02733, 'Rajshahi': 0xFF1F3F94,
  'Durban': 0xFF1C5FA8, 'Cape Town': 0xFF1B2F6B, 'Johannesburg': 0xFFF0BC1E, 'Pretoria': 0xFF2A6FB0, 'Paarl': 0xFFCB2170, 'Sunrisers': 0xFFEE6A1B,
};
List<Color> teamColors(String name, String country) {
  final k = _tc[country];
  if (k != null) return [Color(k[0]), Color(k[1])];
  for (final e in _cc.entries) if (name.contains(e.key)) { final c = HSLColor.fromColor(Color(e.value)); return [Color(e.value), HSLColor.fromAHSL(1, (c.hue + 160) % 360, .6, .3).toColor()]; }
  final n = name.codeUnits.fold(11, (a, c) => (a * 33 + c) & 0xffffff), h = (n % 24) * 15.0;
  Color deep(double hue, double sat) { var l = .34; var c = HSLColor.fromAHSL(1, hue, sat, l).toColor(); while (contrast(c, Colors.white) < 4.7) { c = HSLColor.fromAHSL(1, hue, sat, l -= .02).toColor(); } return c; }
  return [deep(h, .68), deep((h + 165) % 360, .62)];
}
double _apart(Color a, Color b) { final r = (a.r - b.r) * 255, g = (a.g - b.g) * 255, u = (a.b - b.b) * 255; return math.sqrt(2 * r * r + 4 * g * g + 3 * u * u); }

/// One colour for each side of a match, never two that look alike.
(Color, Color) versus(Side x, Side y) {
  final a = teamColors(x.name, x.country), b = teamColors(y.name, y.country);
  if (_apart(a[0], b[0]) > 122) return (a[0], b[0]);
  final best = [(a[0], b[1]), (a[1], b[0]), (a[1], b[1])].reduce((x, y) => _apart(y.$1, y.$2) > _apart(x.$1, x.$2) ? y : x);
  return _apart(best.$1, best.$2) > 122 ? best : (a[0], brass);
}

/// A league's initials on a cap in its own colour, never a copied logo.
class LeagueBall extends StatelessWidget {
  final String label;
  final double size;
  const LeagueBall(this.label, {super.key, this.size = 58});
  @override
  Widget build(BuildContext context) {
    final c = leagueColors(label);
    return ExcludeSemantics(child: SizedBox.square(dimension: size, child: CustomPaint(painter: _Cap(c[0], c[1]), child: Padding(padding: EdgeInsets.only(left: size * .1, right: size * .22), child: Center(child: FittedBox(child: Text(label, textScaler: TextScaler.noScaling, style: st(size * .4, 900, inkOn(c[0]), f: 'SofiaX'))))))));
  }
}

class Logo extends StatelessWidget {
  final double size;
  const Logo({super.key, this.size = 30});
  @override
  Widget build(BuildContext context) => SizedBox.square(dimension: size, child: const CustomPaint(painter: MarkPainter()));
}

/// A country shows its flag; a club shows its letters on its own colour.
class Badge extends StatelessWidget {
  final String name, country;
  final double size;
  final bool bright; // on a team's colour the edge is white
  const Badge(this.name, this.country, {super.key, this.size = 32, this.bright = false});
  Badge.side(Side s, {super.key, this.size = 32, this.bright = false}) : name = s.name, country = s.country;
  @override
  Widget build(BuildContext context) {
    final code = flagCodes[country], px = (size * MediaQuery.devicePixelRatioOf(context)).ceil(), line = math.max(1.0, size * .035), edge = bright || Pal.of(context).dark ? const Color(0xD9FFFFFF) : const Color(0x33000000);
    Widget letters(String t, Decoration d, [Color ink = Colors.white]) => Container(width: size, height: size, decoration: d, padding: EdgeInsets.symmetric(horizontal: size * .13), alignment: Alignment.center, child: FittedBox(child: Text(t, textScaler: TextScaler.noScaling, style: st(size * .46, 900, ink, f: 'SofiaX'))));
    final Widget w;
    if (code != null) {
      w = Container(width: size, height: size, clipBehavior: Clip.antiAlias, decoration: const BoxDecoration(shape: BoxShape.circle), foregroundDecoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: edge, width: line)), child: Image.asset('assets/flags/$code.png', width: size, height: size, cacheWidth: math.min(192, px), fit: BoxFit.cover, gaplessPlayback: true));
    } else if (country == 'West Indies') {
      w = letters('WI', BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF7D1534), border: Border.all(color: edge, width: line)));
    } else {
      final c = teamColors(name, '')[0];
      w = letters(shortOf(name), BoxDecoration(color: c, borderRadius: BorderRadius.circular(size * .3), border: Border.all(color: edge, width: line)), inkOn(c));
    }
    return ExcludeSemantics(child: w);
  }
}

class BallChip extends StatelessWidget {
  final Ball ball;
  final double size;
  final bool ring;
  const BallChip(this.ball, {super.key, this.size = 29, this.ring = false});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), k = ball.k;
    final fill = k == 'wicket' ? cherry : (k == 'run' && ball.r == 6 ? brass : (k == 'run' && ball.r == 4 ? sky : p.chip)), plain = fill == p.chip, dot = k == 'run' && ball.r == 0;
    Widget w = Container(
      width: size, height: size, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: fill),
      child: dot ? Container(width: size * .2, height: size * .2, decoration: BoxDecoration(shape: BoxShape.circle, color: p.mu))
          : Padding(padding: EdgeInsets.all(size * .11), child: FittedBox(child: Text(ball.chip, textScaler: TextScaler.noScaling, style: st(size * .6, 800, plain ? p.tx : inkOn(fill), f: 'SofiaC')))),
    );
    if (ring) w = Container(padding: const EdgeInsets.all(2.5), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: p.act, width: 2)), child: w);
    return Semantics(label: dot ? 'dot' : ball.chip, excludeSemantics: true, child: w);
  }
}

/// A row of stitches, used as a rule under headers.
class SeamLine extends CustomPainter {
  final Color color;
  const SeamLine(this.color);
  @override
  void paint(Canvas c, Size z) {
    c.clipRect(Offset.zero & z);
    final k = z.height / 2, p = Paint()..color = color..strokeWidth = 1.6..strokeCap = StrokeCap.round;
    for (var x = 3.0; x < z.width; x += 9) { c.drawLine(Offset(x, k - 2.2), Offset(x + 3.4, 1), p); c.drawLine(Offset(x, k + 2.2), Offset(x + 3.4, z.height - 1), p); }
  }
  @override
  bool shouldRepaint(SeamLine o) => o.color != color;
}

/// One long curve of stitches across the corner of a coloured tile.
class CornerSeam extends CustomPainter {
  final Color color;
  const CornerSeam(this.color);
  @override
  void paint(Canvas c, Size z) { c.clipRect(Offset.zero & z); stitches(c, Path()..moveTo(z.width * .62, -10)..quadraticBezierTo(z.width * .98, z.height * .42, z.width * .8, z.height * 1.1), Paint()..color = color..strokeWidth = 2..strokeCap = StrokeCap.round, gap: 4, len: 7, step: 11); }
  @override
  bool shouldRepaint(CornerSeam o) => o.color != color;
}
