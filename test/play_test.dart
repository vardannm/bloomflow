import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:bloom_flow/main.dart';
import 'package:bloom_flow/grove.dart';

void main() {
  testWidgets(
    'Phone playthrough, including hint, undo, reset and phase changes',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(const BloomFlow());
      Future<void> tap(Finder button) async {
        await t.ensureVisible(button);
        await t.tap(button);
        await t.pump();
        await t.pump(const Duration(milliseconds: 660));
        expect(t.takeException(), isNull);
      }

      await tap(find.text('Hint'));
      expect(find.textContaining('highlighted'), findsOneWidget);
      await tap(find.byKey(const ValueKey('tile0')));
      await tap(find.text('Undo'));
      await tap(find.byKey(const ValueKey('tile0')));
      await tap(find.text('Reset'));
      for (final l in groves) {
        expect(find.text(l.name), findsOneWidget);
        for (final i in l.solve(l.start)!) {
          await tap(find.byKey(ValueKey(i == l.phase ? 'sky' : 'tile$i')));
        }
        expect(find.textContaining('fewest'), findsOneWidget);
        if (l != groves.last) await tap(find.text('Next grove'));
      }
      await tap(find.text('Choose a grove'));
      expect(find.text('First light'), findsOneWidget);
    },
  );
}
