import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bloom_flow/grove.dart';
import 'package:bloom_flow/main.dart';
import 'package:bloom_flow/pond.dart';
import 'package:bloom_flow/progress.dart';
import 'package:bloom_flow/tutorial.dart';

void main() {
  test('Every practice board is solvable at par from every position', () {
    for (final lesson in lessons) {
      final l = lesson.grove;
      if (l == null) continue;
      expect(l.won(l.start), isFalse, reason: lesson.title);
      expect(l.solve(l.start)!.length, l.par, reason: lesson.title);
      // Walk every reachable position: none may be a dead end.
      final seen = {l.start};
      final queue = [l.start];
      while (queue.isNotEmpty) {
        final s = queue.removeLast();
        expect(l.solve(s), isNotNull, reason: lesson.title);
        for (var i = 0; i < l.totalActions; i++) {
          final next = l.play(s, i);
          if (seen.add(next)) queue.add(next);
        }
      }
    }
    expect(lessons.last.grove, isNull);
  });

  Future<void> phone(WidgetTester t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
  }

  Future<void> tap(WidgetTester t, Finder button) async {
    await t.tap(button);
    await t.pump();
    await t.pump(const Duration(milliseconds: 1500));
    expect(t.takeException(), isNull);
  }

  testWidgets('A new player plays through the tutorial before level 1', (
    t,
  ) async {
    await phone(t);
    final p = Progress();
    await t.pumpWidget(BloomFlow(progress: p));
    await t.pump(Opening.duration);
    await tap(t, find.byKey(const ValueKey('play')));
    for (final (page, lesson) in lessons.indexed) {
      expect(find.text(lesson.title), findsOneWidget);
      expect(find.text('${page + 1} / ${lessons.length}'), findsOneWidget);
      final l = lesson.grove;
      if (l != null) {
        // Only the first page shows its move before the player waits.
        expect(
          find.textContaining('Tap the glowing'),
          page == 0 ? findsOneWidget : findsNothing,
        );
        for (final move in l.solve(l.start)!) {
          await tap(
            t,
            find.byKey(
              ValueKey(move == l.phase ? 'practiceSky' : 'practice$move'),
            ),
          );
        }
        expect(find.text('Lovely! Tap Next.'), findsOneWidget);
      }
      await tap(t, find.byKey(const ValueKey('tutorialNext')));
    }
    expect(find.text('Level 1'), findsOneWidget);
    expect(p.taught, isTrue);
    // It does not come back on the next visit.
    await tap(t, find.byTooltip('Main menu'));
    await tap(t, find.byKey(const ValueKey('play')));
    expect(find.text('Level 1'), findsOneWidget);
  });

  testWidgets('A stuck player sees the next move and can try again', (t) async {
    await phone(t);
    await t.pumpWidget(MaterialApp(home: Tutorial(palette: palettes.first)));
    await tap(t, find.byKey(const ValueKey('tutorialNext')));
    await tap(t, find.byKey(const ValueKey('tutorialNext')));
    expect(find.text('Open flowers'), findsOneWidget);
    expect(find.textContaining('Tap the glowing'), findsNothing);
    // The wrong valve: water stops short of the bud.
    await tap(t, find.byKey(const ValueKey('practice1')));
    await t.pump(const Duration(seconds: 3));
    expect(find.text('Tap the glowing valve.'), findsOneWidget);
    await tap(t, find.byTooltip('Try again'));
    expect(find.byTooltip('Try again'), findsNothing);
  });

  testWidgets('Returning players go straight to their grove', (t) async {
    await phone(t);
    final p = Progress()..finish(0, groves[0].par);
    await t.pumpWidget(BloomFlow(progress: p));
    await t.pump(Opening.duration);
    await tap(t, find.byKey(const ValueKey('play')));
    expect(find.text('Level 2'), findsOneWidget);
    // The question mark still opens it.
    await tap(t, find.byTooltip('Main menu'));
    await tap(t, find.byTooltip('How to play'));
    expect(find.text('Bend the light'), findsOneWidget);
  });
}
