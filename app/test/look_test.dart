import 'dart:io';
import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_test/flutter_test.dart';
import 'package:seamline/app.dart';
import 'package:seamline/art.dart';
import 'package:seamline/widgets.dart';

void main() {
  test('words can be read on every ground the app puts them on', () {
    void ok(Color ink, Color bg, String why, [double least = 4.5]) => expect(contrast(ink, bg), greaterThanOrEqualTo(least), reason: why);
    for (final p in [Pal.night, Pal.day]) for (final bg in [p.bg, p.card, p.chip]) { ok(p.tx, bg, 'text'); ok(p.mu, bg, 'quiet text'); if (bg != p.chip) ok(p.red, bg, 'live'); }
    ok(Pal.night.mu, stage, 'quiet text beside the ball'); ok(Pal.night.red, stage, 'live beside the ball'); ok(Colors.white, leather, 'wicket');
    for (final n in ['Lahore', 'Karachi', 'Quetta', 'Islamabad', 'Peshawar', 'Multan', 'Mumbai', 'Chennai', 'Kolkata', 'Perth', 'Sydney', 'Dhaka', 'Sylhet', 'Gloucestershire', 'Otago', 'Canterbury', 'Kathmandu', 'Seattle']) for (final k in teamColors(n, '')) ok(inkOn(k), k, '$n $k', 4.4);
  });

  test('nothing in the app is set bold', () {
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final t = f.readAsStringSync();
      expect(RegExp(r'FontWeight\.(bold|w[6-9]00)').hasMatch(t), isFalse, reason: f.path);
      for (final m in RegExp(r'\bst\([^,]+, ([^,]+),').allMatches(t)) expect(RegExp(r'[6-9]00').hasMatch(m[1]!), isFalse, reason: '${f.path}: ${m[0]}');
    }
    expect(RegExp('weight: [6-9]00').hasMatch(File('pubspec.yaml').readAsStringSync()), isFalse);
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
