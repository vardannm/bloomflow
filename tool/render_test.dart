import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bloom_flow/main.dart';
import 'package:bloom_flow/grove.dart';
import 'package:bloom_flow/progress.dart';
import 'package:bloom_flow/pond.dart';

void main() {
  testWidgets('Captures', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    await t.runAsync(() async {
      for (final x in {
        'Roboto': 'C:/Windows/Fonts/segoeui.ttf',
        'Georgia': 'C:/Windows/Fonts/georgia.ttf',
        'MaterialIcons':
            '.tools/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      }.entries) {
        final loader = FontLoader(x.key)
          ..addFont(
            Future.value(ByteData.sublistView(File(x.value).readAsBytesSync())),
          );
        await loader.load();
      }
    });
    final k = GlobalKey();
    Future<void> shot(String name) async {
      await t.runAsync(() async {
        final image =
            await (k.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 1);
        File('build/$name.png').writeAsBytesSync(
          (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!.buffer.asUint8List(),
        );
      });
    }

    Future<void> tap(String key) async {
      await t.tap(find.byKey(ValueKey(key)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 1100));
    }

    for (final level in [1, 7, 31, 37, 43, 55, 56, 70]) {
      final i = level - 1, l = groves[i];
      final p = Progress()
        ..active = i
        ..taught = true;
      if (i > 0) p.best[i - 1] = groves[i - 1].par;
      await t.pumpWidget(
        RepaintBoundary(
          key: k,
          child: BloomFlow(key: ValueKey(level), progress: p),
        ),
      );
      await t.pump(Opening.duration);
      await tap('play');
      await shot('level$level');
      if (level == 43) {
        await tap('tile0');
        await shot('awake');
      }
      if (level == 56) {
        await tap('sky');
        await shot('moon');
      }
      if (level == 37) {
        final bad = List.generate(
          l.phase,
          (a) => a,
        ).firstWhere((a) => l.play(l.start, a).failed != 0);
        await tap('tile$bad');
        await shot('withered');
      }
    }
  });
}
