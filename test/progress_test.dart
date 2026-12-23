import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:bloom_flow/grove.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bloom_flow/main.dart';
import 'package:bloom_flow/menus.dart' show chapters;
import 'package:bloom_flow/pond.dart';
import 'package:bloom_flow/progress.dart';

void main() {
  test('Prize boundaries, skipping a day and going back in time', () {
    final p = Progress();
    for (int i = 0; i < 7; i++) {
      p.claimDaily(i);
      p.claimDaily(i);
      p.claimDaily(i - 1);
    }
    expect(p.coins, dailyPrizes.reduce((a, b) => a + b));
    expect(p.claims, 7);
    p.claimDaily(7);
    expect(p.day, 1);
    p.claimDaily(8);
    expect(p.day, 2);
    p.claimDaily(10);
    expect(p.day, 1);
  });
  test('Best scores, rewards and owned themes survive a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = await SharedPreferences.getInstance();
    final p = Progress.read(storage);
    final par = groves[5].par;
    expect(p.unlocked(6), isFalse);
    expect(p.finish(5, par + 3), 15);
    expect(p.unlocked(6), isTrue);
    expect(p.finish(5, par), 10);
    expect(p.finish(5, par + 1), 0);
    p.collect(0);
    p.collect(0);
    p.useTheme(1);
    expect(p.theme, 0);
    p.collect(1);
    p.useTheme(1);
    p.useTheme(0);
    p.useTheme(1);
    expect(p.coins, 0);
    p.claimDaily(1);
    p.claimDaily(2);
    p.buyGuide();
    await p.save();
    await storage.reload();
    final saved = Progress.read(storage);
    expect(saved.best, {5: par});
    expect(saved.collected, {0, 1});
    expect(saved.theme, 1);
    expect(saved.owned, {0, 1});
    expect(saved.guides, 1);
    expect(saved.coins, 20);
    expect(saved.available(2), isFalse);
  });
  test('Help limits stars until the grove is solved without it', () {
    final p = Progress();
    final par = groves[0].par;
    p.assisted = true;
    expect(p.finish(0, par), 20);
    expect(p.stars(0), 2);
    expect(p.assisted, isFalse);
    p.assisted = true;
    expect(p.finish(0, par), 0);
    expect(p.finish(0, par + 1), 0);
    expect(p.stars(0), 2);
    expect(p.finish(0, par), 5);
    expect(p.stars(0), 3);
    p.assisted = true;
    expect(p.finish(0, par), 0);
    expect(p.stars(0), 3);
  });
  test(
    'Old campaign is archived, keeps rewards and refunds an active guide',
    () async {
      SharedPreferences.setMockInitialValues({
        Progress.key: jsonEncode({
          'coins': 50,
          'guides': 1,
          'theme': 0,
          'day': 2,
          'claims': 2,
          'lastDay': 9,
          'active': 4,
          'guided': true,
          'actions': [0, 3],
          'owned': [0],
          'collected': [0],
          // Old positions: Forked river, Silver cascade, Parallel springs.
          'best': {'2': 8, '3': 9, '5': 7},
        }),
      });
      final storage = await SharedPreferences.getInstance();
      final p = Progress.read(storage);
      expect(p.best, isEmpty);
      expect(p.active, isNull);
      expect(p.actions, isEmpty);
      expect(p.next, 0);
      expect(p.guides, 2);
      expect(p.coins, 50);
      expect(p.collected, {0});
      final raw = storage.getString(Progress.key);
      await p.save();
      expect(storage.getString('${Progress.key}.previousCampaign'), raw);
      final again = Progress.read(storage);
      expect(again.best, p.best);
      expect(again.active, p.active);
    },
  );
  test('Chapter 12 saves resume and unlock the expansion', () async {
    const oldFinal = 71, newFirst = 72;
    SharedPreferences.setMockInitialValues({
      Progress.key: jsonEncode({
        'version': Progress.version,
        'coins': 135,
        'guides': 3,
        'active': 'Starlit crown',
        'actions': [4, 6],
        'assisted': true,
        'best': {'Bramble crown': 18},
        'hinted': ['Bramble crown'],
      }),
    });
    final storage = await SharedPreferences.getInstance();
    final p = Progress.read(storage);
    expect(p.coins, 135);
    expect(p.guides, 3);
    expect(p.active, oldFinal);
    expect(p.next, oldFinal);
    expect(p.actions, [4, 6]);
    expect(p.assisted, isTrue);
    expect(p.stars(oldFinal - 1), 2);
    expect(p.unlocked(oldFinal), isTrue);
    expect(p.unlocked(newFirst), isFalse);
    p.finish(oldFinal, groves[oldFinal].par);
    expect(p.unlocked(newFirst), isTrue);
    expect(p.unlocked(newFirst + 1), isFalse);
    p.active = newFirst;
    p.actions.add(0);
    expect(await p.save(), isTrue);
    final again = Progress.read(storage);
    expect(again.active, newFirst);
    expect(again.actions, [0]);
    expect(again.unlocked(newFirst), isTrue);
    expect(again.stars(oldFinal), 2);
  });
  test('An unreadable save starts fresh and is kept aside', () async {
    SharedPreferences.setMockInitialValues({Progress.key: '{"coins": oops'});
    final storage = await SharedPreferences.getInstance();
    final p = Progress.read(storage);
    expect(p.coins, 0);
    expect(storage.getString('${Progress.key}.unreadable'), '{"coins": oops');
    SharedPreferences.setMockInitialValues({
      Progress.key: jsonEncode({
        'version': 2,
        'coins': 'many',
        'theme': 3,
        'day': 40,
        'active': 'No such grove',
        'actions': [1],
        'best': {'First light': 4, 'Gone': 3},
      }),
    });
    final odd = Progress.read(await SharedPreferences.getInstance());
    expect(odd.coins, 0);
    expect(odd.theme, 0);
    expect(odd.day, dailyPrizes.length);
    expect(odd.active, isNull);
    expect(odd.actions, isEmpty);
    expect(odd.best, isEmpty);
  });
  testWidgets('Small phone menu, claim prizes, shop, guided play and resume', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final p = Progress()..finish(0, groves.first.par);
    await t.pumpWidget(BloomFlow(progress: p));
    await t.pump(Opening.duration);
    Future<void> tap(Finder finder) async {
      await t.ensureVisible(finder);
      await t.pump();
      await t.tap(finder);
      await t.pump();
      await t.pump(const Duration(milliseconds: 550));
      await t.pump();
      expect(t.takeException(), isNull);
    }

    Future<void> close() => tap(find.byType(CloseButton));
    await tap(find.text('Daily prizes'));
    await tap(find.text('Claim 20 coins'));
    expect(p.coins, 45);
    await close();
    await tap(find.text('Achievements'));
    await tap(find.text('Claim 20'));
    expect(p.coins, 65);
    await close();
    await tap(find.text('Shop'));
    await tap(find.text('Buy').last);
    expect(p.guides, 1);
    await close();
    await tap(find.text('Levels'));
    // Swiping left shows the next chapter, swiping right the previous one.
    await t.fling(
      find.byKey(const ValueKey('level3')),
      const Offset(-200, 0),
      800,
    );
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('CHAPTER 2 / ${chapters.length}'), findsOneWidget);
    await t.fling(
      find.byKey(const ValueKey('level9')),
      const Offset(200, 0),
      800,
    );
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('CHAPTER 1 / ${chapters.length}'), findsOneWidget);
    await tap(find.byTooltip('Next chapter'));
    expect(find.text('Finish level 6 to unlock level 7'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('level6')));
    await t.pump();
    // A locked tile does nothing, so the picker stays open.
    expect(find.byKey(const ValueKey('level6')), findsOneWidget);
    await tap(find.byTooltip('Jump to chapter'));
    await tap(find.text('Chapter ${chapters.length} · ${chapters.last}'));
    expect(
      find.text('CHAPTER ${chapters.length} / ${chapters.length}'),
      findsOneWidget,
    );
    await tap(find.byTooltip('Jump to chapter'));
    await tap(find.text('Chapter 1 · ${chapters.first}'));
    expect(find.text('Moon lilies'), findsNothing);
    await tap(find.byKey(const ValueKey('level1')));
    await tap(find.text('Guide 1'));
    await tap(find.byKey(const ValueKey('tile0')));
    await tap(find.byTooltip('Main menu'));
    await tap(find.text('Continue'));
    expect(find.text('Moves'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Guided'), findsOneWidget);
    expect(p.guides, 0);
  });
}
