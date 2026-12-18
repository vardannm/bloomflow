import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bloom_flow/main.dart';

void main() {
  testWidgets('Captures', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    await t.runAsync(() async {
      for (final x in {
        'Roboto': 'C:/Windows/Fonts/segoeui.ttf',
        'serif': 'C:/Windows/Fonts/georgia.ttf',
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
    await t.pumpWidget(RepaintBoundary(key: k, child: const BloomFlow()));
    await t.pump(const Duration(milliseconds: 660));
    Future<void> shot(String name) async {
      await t.runAsync(() async {
        final image =
            await (k.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 2);
        File('build/$name.png').writeAsBytesSync(
          (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!.buffer.asUint8List(),
        );
      });
    }

    await shot('start');
    await t.tap(find.byKey(const ValueKey('menu')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await t.tap(find.text('Parallel springs'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await t.pump();
    await shot('parallel');
    await t.tap(find.text('Switch to night'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    await shot('moon');
  });
}
