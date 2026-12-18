import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bloom_flow/main.dart';
import 'package:bloom_flow/pond.dart';
import 'package:bloom_flow/progress.dart';

void main() {
  Future<void> phone(WidgetTester t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
  }

  double opacity(WidgetTester t, String text) {
    final fade = find.ancestor(
      of: find.text(text),
      matching: find.byType(Opacity),
    );
    return fade.evaluate().isEmpty ? 1 : t.widget<Opacity>(fade.first).opacity;
  }

  testWidgets('The opening plays at launch and a tap hurries it', (t) async {
    await phone(t);
    final p = Progress()..taught = true;
    await t.pumpWidget(BloomFlow(progress: p));
    // The menu starts hidden and rises in.
    expect(opacity(t, 'Bloom Flow'), 0);
    await t.pump(const Duration(milliseconds: 1200));
    expect(opacity(t, 'Bloom Flow'), 0);
    await t.pump(const Duration(milliseconds: 1200));
    expect(opacity(t, 'Bloom Flow'), allOf(greaterThan(0), lessThan(1)));
    // A tap before the buttons show only hurries the opening along.
    await t.tap(find.byKey(const ValueKey('play')), warnIfMissed: false);
    await t.pump();
    expect(find.text('Level 1'), findsNothing);
    await t.pump(const Duration(milliseconds: 500));
    expect(opacity(t, 'Bloom Flow'), 1);
    expect(opacity(t, 'Play level 1'), 1);
    await t.tap(find.byKey(const ValueKey('play')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.text('Level 1'), findsOneWidget);
    // Coming back to the menu does not replay it.
    await t.tap(find.byTooltip('Main menu'));
    await t.pump();
    expect(opacity(t, 'Bloom Flow'), 1);
    expect(opacity(t, 'Continue'), 1);
  });

  testWidgets('Reduced motion skips the opening', (t) async {
    await phone(t);
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await t.pumpWidget(BloomFlow(progress: Progress()..taught = true));
    await t.pump();
    expect(opacity(t, 'Bloom Flow'), 1);
    expect(opacity(t, 'Play level 1'), 1);
  });

  test('The opening ends on the finished scene', () {
    expect(Opening.at(1, .2, .6), 1);
    expect(Opening.at(0, .2, .6), 0);
    expect(Opening.at(.4, .2, .6), allOf(greaterThan(0), lessThan(1)));
  });
}
