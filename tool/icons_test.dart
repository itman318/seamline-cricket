// Draws the launcher icons: flutter test ../tool/icons_test.dart (from app/)
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seamline/art.dart';

const green = Color(0xFF0C4636);
Future<void> draw(String path, int px, void Function(Canvas c, double z) f) async {
  final r = ui.PictureRecorder(), c = Canvas(r);
  f(c, px.toDouble());
  final i = await r.endRecording().toImage(px, px), b = await i.toByteData(format: ui.ImageByteFormat.png);
  File(path)..parent.createSync(recursive: true)..writeAsBytesSync(b!.buffer.asUint8List());
}
void mark(Canvas c, double z, double share) { final d = z * share; c.save(); c.translate((z - d) / 2, (z - d) / 2); const MarkPainter().paint(c, Size(d, d)); c.restore(); }

void main() => testWidgets('icons', (t) => t.runAsync(() async {
      const s = {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0, 'xxhdpi': 3.0, 'xxxhdpi': 4.0};
      for (final out in ['../tool/res', 'android/app/src/main/res']) for (final e in s.entries) {
        final d = '$out/mipmap-${e.key}';
        await draw('$d/ic_back.png', (108 * e.value).round(), (c, z) => c.drawRect(Offset.zero & Size(z, z), Paint()..color = green));
        await draw('$d/ic_fore.png', (108 * e.value).round(), (c, z) => mark(c, z, .52));
        await draw('$d/ic_launcher.png', (48 * e.value).round(), (c, z) { c.drawRRect(RRect.fromRectAndRadius(Offset.zero & Size(z, z), Radius.circular(z * .22)), Paint()..color = green); mark(c, z, .74); });
      }
      await draw('../tool/icon-512.png', 512, (c, z) { c.drawRect(Offset.zero & Size(z, z), Paint()..color = green); mark(c, z, .72); });
    }));
