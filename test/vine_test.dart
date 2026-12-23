import 'package:bloom_flow/grove.dart';
import 'package:bloom_flow/main.dart';
import 'package:bloom_flow/pond.dart';
import 'package:bloom_flow/progress.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> open(WidgetTester t, int index) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final p = Progress()..taught = true;
    if (index > 0) p.finish(index - 1, groves[index - 1].par);
    p.active = index;
    await t.pumpWidget(BloomFlow(progress: p));
    await t.pump(Opening.duration);
    await t.tap(find.byKey(const ValueKey('play')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 700));
    expect(find.text('Level ${index + 1}'), findsOneWidget);
  }

  Finder badge(int i) => find.byKey(ValueKey('tileVine$i'));
  Finder tile(int i) => find.byKey(ValueKey('tile$i'));
  Color color(WidgetTester t, Finder f) =>
      (t.widget<DecoratedBox>(f).decoration as BoxDecoration).color!;

  testWidgets(
    'Three vine pairs have distinct, matching tags and remain tappable',
    (t) async {
      final index = groves.indexWhere(
        (l) => l.links.length == 3 && l.moon != 0 && l.hazards.isEmpty,
      );
      final l = groves[index];
      await open(t, index);

      final colors = <Color>{};
      for (final (n, (a, b)) in l.links.indexed) {
        final first = color(t, badge(a));
        expect(color(t, badge(b)), first);
        colors.add(first);
        for (final i in [a, b]) {
          expect(
            find.descendant(of: badge(i), matching: find.text('${n + 1}')),
            findsOneWidget,
          );
          final rect = t.getRect(tile(i)), tag = t.getRect(badge(i));
          expect(rect.contains(tag.center), isTrue);
          expect(tag.contains(rect.center), isFalse);
          final other = i == a ? b : a;
          expect(
            find.bySemanticsLabel(
              RegExp(
                'at row ${l.controls[i] ~/ 10}, column ${l.controls[i] % 10},.*'
                'vine ${n + 1}, paired with the .* '
                'at row ${l.controls[other] ~/ 10}, column ${l.controls[other] % 10}',
              ),
            ),
            findsOneWidget,
          );
        }
      }
      expect(colors.length, l.links.length);
      for (var i = 0; i < l.controls.length; i++) {
        if (l.partner(i) == null) expect(badge(i), findsNothing);
      }

      final (a, b) = l.links.first;
      final before = t.getRect(badge(a)), tint = color(t, badge(a));
      final beforeSlant = l.start.bits >> b & 1 == 1 ? 'down' : 'up';
      await t.tapAt(before.center);
      await t.pump();
      await t.pump(const Duration(milliseconds: 700));
      expect(
        find.bySemanticsLabel(
          RegExp(
            'at row ${l.controls[b] ~/ 10}, column ${l.controls[b] % 10}, '
            'slanting ${beforeSlant == "down" ? "up" : "down"}',
          ),
        ),
        findsOneWidget,
      );
      expect(t.getRect(badge(a)), before);
      expect(color(t, badge(b)), tint);

      await t.tap(find.byKey(const ValueKey('sky')));
      await t.pump();
      expect(color(t, badge(a)), tint);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('Unlinked introductory dials have no vine tags', (t) async {
    await open(t, 0);
    for (var i = 0; i < groves.first.controls.length; i++) {
      expect(tile(i), findsOneWidget);
      expect(badge(i), findsNothing);
    }
  });
}
