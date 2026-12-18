import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bloom_flow/main.dart';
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
    expect(p.unlocked(6), isFalse);
    expect(p.finish(5, 12), 15);
    expect(p.unlocked(6), isTrue);
    expect(p.finish(5, 7), 10);
    expect(p.finish(5, 10), 0);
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
    expect(saved.best, {5: 7});
    expect(saved.collected, {0, 1});
    expect(saved.theme, 1);
    expect(saved.owned, {0, 1});
    expect(saved.guides, 1);
    expect(saved.coins, 20);
    expect(saved.available(2), isFalse);
  });
  testWidgets('Small phone menu, claim prizes, shop, guided play and resume', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final p = Progress()..finish(0, 4);
    await t.pumpWidget(BloomFlow(progress: p));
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
    await tap(find.byTooltip('Next chapter'));
    expect(find.text('Finish level 6 to unlock'), findsOneWidget);
    await tap(find.byTooltip('Previous chapter'));
    await tap(find.text('Moon lilies').last);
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
