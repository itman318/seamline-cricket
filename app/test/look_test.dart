import 'dart:io';
import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_test/flutter_test.dart';
import 'package:seamline/app.dart';
import 'package:seamline/art.dart';
import 'package:seamline/flags.dart';
import 'package:seamline/models.dart';
import 'package:seamline/sample.dart';
import 'package:seamline/widgets.dart';

void main() {
  test('words can be read on every colour the app puts them on', () {
    Color over(Color ink, Color bg) => Color.alphaBlend(ink, bg);
    void ok(Color ink, Color bg, String why, [double least = 4.5]) => expect(contrast(over(ink, bg), bg), greaterThanOrEqualTo(least), reason: why);
    for (final p in [Pal.night, Pal.day]) {
      for (final bg in [p.bg, p.card]) { ok(p.tx, bg, 'text'); ok(p.mu, bg, 'quiet text'); ok(goldInk(p), bg, 'brass text'); ok(p.act, bg, 'chosen tab'); }
      ok(p.tx, p.chip, 'chip'); ok(p.onAct, p.act, 'button');
    }
    final names = [...flagCodes.keys.map((c) => (c, c)), for (final l in ['Lahore', 'Karachi', 'Quetta', 'Islamabad', 'Peshawar', 'Multan', 'Mumbai', 'Chennai', 'Kolkata', 'Perth', 'Sydney', 'Dhaka', 'Sylhet', 'Gloucestershire', 'Otago', 'Canterbury', 'Kathmandu', 'Seattle']) (l, '')];
    for (final (n, c) in names) for (final k in teamColors(n, c)) ok(inkOn(k), k, '$n $k', 4.4);
    for (final l in SampleSource.leaguesList) { final k = leagueColors(l.short)[0], p = Pal.on(k); ok(p.tx, k, l.short); ok(p.mu, k, l.short, 4); }
    for (final k in [cherry, sky, brass]) ok(inkOn(k), k, 'event');
  });

  test('two sides never share a colour', () {
    Side s(String n, String c) => Side(n, n, c);
    final all = [for (final c in flagCodes.keys) s(c, c), for (final l in ['Lahore Whites', 'Lahore Blues', 'Karachi Blues', 'Karachi Whites', 'Multan', 'Quetta', 'Sydney Sixers', 'Sydney Thunder']) s(l, '')];
    for (final a in all) for (final b in all) if (a.name != b.name) {
      final (x, y) = versus(a, b);
      final d = ((x.r - y.r).abs() + (x.g - y.g).abs() + (x.b - y.b).abs()) * 255;
      expect(d, greaterThan(70), reason: '${a.name} v ${b.name}');
    }
  });

  test('long names break evenly', () {
    expect(twoLines('Pakistan'), 'Pakistan');
    expect(twoLines('Royal Challengers Bengaluru'), 'Royal Challengers\nBengaluru');
    expect(twoLines('Bangladesh Women'), 'Bangladesh\nWomen');
  });

  test('no Roman Urdu can reach the screen while languages are off', () {
    expect(AppState.languages, isFalse);
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final t = f.readAsStringSync();
      expect(RegExp(r"prefs\.get\w+\('(ui|com)'\)").allMatches(t).length, f.path.endsWith('app.dart') ? 2 : 0, reason: f.path);
    }
  });
}
