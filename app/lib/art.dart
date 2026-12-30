import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'app.dart';
import 'flags.dart';
import 'models.dart';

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

/// Red ball for the long game, white ball for the short one, as on the field.
String ballFor(Match m) => m.limit > 0 || RegExp('t20|odi|t10|list a|one', caseSensitive: false).hasMatch(m.type) ? 'white' : 'red';

/// The photograph behind the big scores: one ball, lit from above, running off the right edge.
class BallShot extends StatelessWidget {
  final String kind;
  final double size;
  final Color? tint; // a league's own colour of leather
  const BallShot(this.kind, {super.key, required this.size, this.tint});
  @override
  Widget build(BuildContext context) {
    final px = (size * MediaQuery.devicePixelRatioOf(context)).ceil();
    Widget img(String n, [Color? c]) => Image.asset('assets/ball/$n.webp', width: size, height: size, cacheWidth: math.min(960, px), color: c, colorBlendMode: c == null ? null : BlendMode.modulate, gaplessPlayback: true, filterQuality: FilterQuality.medium);
    return ExcludeSemantics(child: tint == null ? img(kind) : Stack(children: [ClipOval(clipper: const _Round(), child: img('grey', tint)), img('thread')]));
  }
}

/// A small ball in a league's colour: its emblem, so no real logo is copied.
class LeagueBall extends StatelessWidget {
  final String label;
  final double size;
  const LeagueBall(this.label, {super.key, this.size = 36});
  @override
  Widget build(BuildContext context) => _Small(size, leatherOf(label));
}
class _Small extends StatelessWidget {
  final double size;
  final Color c;
  const _Small(this.size, this.c);
  @override
  Widget build(BuildContext context) {
    final px = math.min(256, (size * MediaQuery.devicePixelRatioOf(context)).ceil());
    Widget img(String n, [Color? c]) => Image.asset('assets/ball/$n.webp', width: size, height: size, cacheWidth: px, color: c, colorBlendMode: c == null ? null : BlendMode.modulate, gaplessPlayback: true, filterQuality: FilterQuality.medium);
    return ExcludeSemantics(child: SizedBox.square(dimension: size, child: Stack(children: [ClipOval(clipper: const _Round(), child: img('grey-s', c)), img('thread-s')])));
  }
}
/// Just outside the ball. New Android phones draw a hairline along the edge of a tinted picture; this cuts it off.
class _Round extends CustomClipper<Rect> {
  const _Round();
  @override
  Rect getClip(Size z) => (Offset.zero & z).deflate(z.width * .012);
  @override
  bool shouldReclip(_Round o) => false;
}
Color leatherOf(String league) => Color.lerp(leagueColors(league)[0], Colors.white, .12)!;

class Logo extends StatelessWidget {
  final double size;
  const Logo({super.key, this.size = 26});
  @override
  Widget build(BuildContext context) => _Small(size, const Color(0xFFD02A35));
}

/// Clubs are found by the city or state in their name, whatever the provider adds to it.
const _cc = {
  'Lahore': 0xFF1C7F3F, 'Karachi': 0xFF1B4DA6, 'Quetta': 0xFF5D2A8A, 'Islamabad': 0xFFC8242F, 'Peshawar': 0xFFF2BE1F, 'Multan': 0xFF0C7C86, 'Sialkot': 0xFF8A3B12, 'Faisalabad': 0xFF2F4858, 'Rawalpindi': 0xFF9C1F55, 'Hyderabad': 0xFFEE6A1B, 'Abbottabad': 0xFF3C5A99,
  'Mumbai': 0xFF1A57A6, 'Chennai': 0xFFF4C01E, 'Kolkata': 0xFF4C2A7D, 'Bengaluru': 0xFFB81F2C, 'Bangalore': 0xFFB81F2C, 'Delhi': 0xFF1F4FB0, 'Rajasthan': 0xFFCB2170, 'Punjab': 0xFFCF2230, 'Gujarat': 0xFF1C2C4C, 'Lucknow': 0xFF0B7FA6,
  'Sydney': 0xFFC2237F, 'Perth': 0xFFEF7A1A, 'Melbourne': 0xFF0E7F52, 'Brisbane': 0xFF0B7F86, 'Adelaide': 0xFF1A6FBF, 'Hobart': 0xFF5A2D82,
  'Dhaka': 0xFF7D1F6B, 'Sylhet': 0xFF0D7A55, 'Rangpur': 0xFF1B66B5, 'Chattogram': 0xFFC43A1D, 'Khulna': 0xFF8A1F3A, 'Barishal': 0xFFC02733, 'Rajshahi': 0xFF1F3F94,
  'Durban': 0xFF1C5FA8, 'Cape Town': 0xFF1B2F6B, 'Johannesburg': 0xFFF0BC1E, 'Pretoria': 0xFF2A6FB0, 'Paarl': 0xFFCB2170, 'Sunrisers': 0xFFEE6A1B,
};
List<Color> teamColors(String name, String country) {
  for (final e in _cc.entries) if (name.contains(e.key)) { final c = HSLColor.fromColor(Color(e.value)); return [Color(e.value), HSLColor.fromAHSL(1, (c.hue + 160) % 360, .6, .3).toColor()]; }
  final n = name.codeUnits.fold(11, (a, c) => (a * 33 + c) & 0xffffff), h = (n % 24) * 15.0;
  Color deep(double hue, double sat) { var l = .34; var c = HSLColor.fromAHSL(1, hue, sat, l).toColor(); while (contrast(c, Colors.white) < 4.7) { c = HSLColor.fromAHSL(1, hue, sat, l -= .02).toColor(); } return c; }
  return [deep(h, .68), deep((h + 165) % 360, .62)];
}

/// A country shows its flag; a club shows its letters on its own colour.
class Badge extends StatelessWidget {
  final String name, country;
  final double size;
  const Badge(this.name, this.country, {super.key, this.size = 26});
  Badge.side(Side s, {super.key, this.size = 26}) : name = s.name, country = s.country;
  @override
  Widget build(BuildContext context) {
    final code = flagCodes[country], px = (size * MediaQuery.devicePixelRatioOf(context)).ceil(), edge = Border.all(color: Pal.of(context).dark ? const Color(0x33FFFFFF) : const Color(0x1F000000), width: .8);
    Widget letters(String t, Color c) => Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: c), foregroundDecoration: BoxDecoration(shape: BoxShape.circle, border: edge), padding: EdgeInsets.symmetric(horizontal: size * .17), alignment: Alignment.center, child: FittedBox(fit: BoxFit.scaleDown, child: Text(t, textScaler: TextScaler.noScaling, style: st(size * .38, 500, inkOn(c), ls: 0))));
    return ExcludeSemantics(child: code != null
        ? Container(width: size, height: size, clipBehavior: Clip.antiAlias, decoration: const BoxDecoration(shape: BoxShape.circle), foregroundDecoration: BoxDecoration(shape: BoxShape.circle, border: edge), child: Image.asset('assets/flags/$code.png', width: size, height: size, cacheWidth: math.min(192, px), fit: BoxFit.cover, gaplessPlayback: true))
        : country == 'West Indies' ? letters('WI', const Color(0xFF7D1534)) : letters(shortOf(name), teamColors(name, '')[0]));
  }
}

/// One ball of an over. A wicket is red, a six is solid, a four is ringed, the rest stay quiet.
class BallChip extends StatelessWidget {
  final Ball ball;
  final double size;
  const BallChip(this.ball, {super.key, this.size = 28});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context), out = ball.k == 'wicket', six = ball.k == 'run' && ball.r == 6, four = ball.k == 'run' && ball.r == 4, dot = ball.k == 'run' && ball.r == 0;
    return Semantics(label: dot ? 'dot' : ball.chip, excludeSemantics: true, child: Container(
      width: size, height: size, alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: out ? leather : (six ? p.tx : (four ? null : p.chip)), border: four ? Border.all(color: p.tx, width: 1.3) : null),
      child: dot ? Container(width: 4, height: 4, decoration: BoxDecoration(shape: BoxShape.circle, color: p.mu))
          : Padding(padding: EdgeInsets.all(size * .1), child: FittedBox(fit: BoxFit.scaleDown, child: Text(ball.chip, textScaler: TextScaler.noScaling, style: st(size * .48, 500, out ? Colors.white : (six ? p.bg : p.tx), ls: 0)))),
    ));
  }
}
