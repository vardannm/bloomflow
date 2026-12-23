import 'package:bloom_flow/grove.dart';
import 'package:bloom_flow/main.dart';
import 'package:bloom_flow/menus.dart';
import 'package:bloom_flow/pond.dart';
import 'package:bloom_flow/progress.dart';
import 'package:bloom_flow/tutorial.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'New mechanics start on their own boards and unlock the matching lessons',
    () {
      expect(groves.length, chapters.length * 6);
      expect(groves.map((l) => l.name).toSet().length, groves.length);
      for (final (i, l) in groves.indexed) {
        expect(l.resolve(l.start), l.start, reason: l.name);
        expect(l.needsWater, i >= 30);
        expect(l.controls.length > l.mirrors, i >= 30);
        expect(l.moon != 0, i >= 55);
        expect(l.moonFlowers != 0, i >= 55);
        if (i < 30) expect(l.trace(l.start, true).paths, isEmpty);
        final cells = [
          ...l.controls,
          ...l.rocks,
          ...l.flowers,
          for (final (p, _) in l.hazards) p,
        ];
        expect(cells.toSet().length, cells.length, reason: l.name);
        for (final q in cells) {
          expect(q % 10, inInclusiveRange(1, l.n));
          expect(q ~/ 10, inInclusiveRange(1, l.n));
        }
      }
      expect(groves.indexWhere((g) => g.frost.isNotEmpty), 6);
      expect(groves.indexWhere((g) => g.poison != 0), 36);
      expect(groves.indexWhere((g) => g.butterfly != 0), 42);
      for (final lesson in lessons) {
        if (lesson.from > 1)
          expect(lessonsFor(lesson.from - 1), isNot(contains(lesson)));
        expect(lessonsFor(lesson.from), contains(lesson));
      }
    },
  );

  test('No move cap, and a split ray can spoil the final bloom', () {
    final l = groves.first;
    var s = l.start;
    for (var i = 0; i < 200; i++) {
      s = l.play(s, 0);
    }
    expect(s, l.start);
    expect(l.won(l.solve(s)!.fold(s, l.play)), isTrue);
    const trap = Grove(
      'Split',
      3,
      2,
      0,
      0,
      [21],
      1,
      [11],
      0,
      [],
      1,
      1,
      frost: [13],
    );
    final lost = trap.play(trap.start, 0);
    expect(lost.grown, 1);
    expect(trap.won(lost), isFalse);
    expect(trap.failure(lost), Hazard.frost);
    expect(trap.solve(trap.start), isNull);
  });

  test('A butterfly remembers sunlight until moonlight reaches its tile', () {
    const l = Grove(
      'Wings',
      3,
      3,
      2,
      3,
      [32, 23],
      1,
      [11],
      0,
      [],
      1,
      1,
      butterfly: 22,
    );
    final awake = l.play(l.start, 0);
    expect(awake.awake, isTrue);
    final resting = l.play(awake, 0);
    expect(resting.awake, isTrue);
    expect(l.play(resting, l.phase).awake, isFalse);
    final wet = l.play(resting, 1);
    expect(wet.failed, 0);
    expect(l.failure(l.play(wet, l.phase)), Hazard.butterfly);
    expect(l.failure(l.play(l.start, 1)), Hazard.butterfly);
  });

  for (final (level, hazard) in [
    (7, Hazard.frost),
    (37, Hazard.poison),
    (43, Hazard.butterfly),
  ]) {
    testWidgets('Level $level loses, blocks input, then retries for free', (
      t,
    ) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final index = level - 1, l = groves[index];
      final p = Progress()
        ..taught = true
        ..active = index
        ..coins = 20
        ..guides = 1;
      p.best[index - 1] = groves[index - 1].par;
      await t.pumpWidget(BloomFlow(progress: p));
      await t.pump(Opening.duration);
      Future<void> tap(Finder f) async {
        await t.ensureVisible(f);
        await t.tap(f);
        await t.pump();
        await t.pump(const Duration(milliseconds: 800));
      }

      await tap(find.byKey(const ValueKey('play')));
      final action = List.generate(
        l.phase,
        (i) => i,
      ).firstWhere((i) => l.failure(l.play(l.start, i)) == hazard);
      final lost = l.play(l.start, action);
      expect(l.play(lost, 0), lost);
      expect(l.solve(lost), isNull);
      await tap(find.byKey(ValueKey('tile$action')));
      expect(find.text('Garden withered'), findsOneWidget);
      expect(find.text(hazard.reason), findsOneWidget);
      expect(find.byKey(const ValueKey('tile0')), findsNothing);
      expect(find.text('Hint'), findsNothing);
      expect(p.actions, isEmpty);
      expect(p.coins, 20);
      expect(p.guides, 1);
      expect(p.unlocked(index + 1), isFalse);
      await tap(find.text('Try again'));
      expect(find.text('Level $level'), findsOneWidget);
      expect(find.text('Garden withered'), findsNothing);
      for (final move in l.solve(l.start)!) {
        await tap(find.byKey(ValueKey('tile$move')));
      }
      expect(p.stars(index), 3);
      expect(p.coins, 45);
      expect(p.unlocked(index + 1), isTrue);
    });
  }
}
