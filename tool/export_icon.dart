import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/animation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bloom_flow/pond.dart';

// Run with flutter test tool/export_icon.dart to render iOS icons from the menu.
void main() {
  test('Render iOS lotus artwork', () async {
    const root = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    final entries = jsonDecode(
      File('$root/Contents.json').readAsStringSync(),
    )['images'];
    for (final entry in entries) {
      final w =
          (double.parse(entry['size'].split('x').first) *
                  int.parse(entry['scale'][0]))
              .round();
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawColor(palettes.first.sky, BlendMode.src);
      canvas.scale(w / 221);
      canvas.translate(-79.5, -20);
      Pond(
        palettes.first,
        const AlwaysStoppedAnimation(0.0),
      ).paint(canvas, const Size(380, 258));
      final picture = recorder.endRecording();
      final image = await picture.toImage(w, w);
      final bytes = await image.toByteData(format: ImageByteFormat.png);
      File(
        '$root/${entry['filename']}',
      ).writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
      picture.dispose();
    }
  });
}
