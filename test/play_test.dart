import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:bloom_flow/main.dart';
import 'package:bloom_flow/menus.dart' show chapters;
import 'package:bloom_flow/pond.dart';
import 'package:bloom_flow/grove.dart';

void main() {
  testWidgets(
    'Phone playthrough, including hint, reset, results and phase changes',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(const BloomFlow());
      await t.pump(Opening.duration);
      Future<void> tap(Finder button) async {
        await t.ensureVisible(button);
        await t.tap(button);
        await t.pump();
        await t.pump(const Duration(milliseconds: 660));
        expect(t.takeException(), isNull);
      }

      // A new player gets the tutorial first and can close it.
      await tap(find.byKey(const ValueKey('play')));
      expect(find.text('Bend the light'), findsOneWidget);
      await tap(find.byTooltip('Close tutorial'));
      expect(find.text('Level 1'), findsOneWidget);
      expect(find.text('Undo'), findsNothing);
      expect(t.getTopRight(find.text('Par')).dx, closeTo(368, 1));
      expect(
        t.getTopRight(find.text('Moves')).dy,
        t.getTopRight(find.text('Par')).dy,
      );
      await tap(find.byTooltip('Settings'));
      await tap(find.text('Music'));
      expect(
        t.widget<SwitchListTile>(find.byType(SwitchListTile).first).value,
        isFalse,
      );
      expect(
        t.widget<SwitchListTile>(find.byType(SwitchListTile).last).value,
        isTrue,
      );
      await tap(find.byType(CloseButton));
      await tap(find.text('Hint'));
      expect(find.textContaining('highlighted'), findsOneWidget);
      await tap(find.byKey(const ValueKey('tile0')));
      await tap(find.text('Reset'));
      for (final (i, l) in groves.indexed) {
        expect(find.text('Level ${i + 1}'), findsOneWidget);
        expect(find.text(l.name), findsNothing);
        for (final i in l.solve(l.start)!) {
          await tap(find.byKey(ValueKey(i == l.phase ? 'sky' : 'tile$i')));
        }
        expect(
          find.text(l == groves.last ? 'Garden complete!' : 'Perfect bloom!'),
          findsOneWidget,
        );
        await t.pump(const Duration(milliseconds: 1800));
        expect(t.takeException(), isNull);
        if (l != groves.last) await tap(find.text('Next grove'));
      }
      await tap(find.text('Choose a grove'));
      expect(find.text('Levels'), findsOneWidget);
      expect(
        find.text('CHAPTER ${chapters.length} / ${chapters.length}'),
        findsOneWidget,
      );
      await tap(find.byKey(ValueKey('level${groves.length - 1}')));
      expect(find.text('Reset'), findsOneWidget);
    },
  );
}
