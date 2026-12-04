// ignore_for_file: unawaited_futures
import 'package:arrowpathpuzzle/app/config/iap_config.dart';
import 'package:arrowpathpuzzle/app/data/game/board_logic.dart';
import 'package:arrowpathpuzzle/app/core/constants/storage_keys.dart';
import 'package:arrowpathpuzzle/app/data/game/level_catalog.dart';
import 'package:arrowpathpuzzle/app/data/game/puzzle.dart';
import 'package:arrowpathpuzzle/app/data/models/level_result.dart';
import 'package:arrowpathpuzzle/app/data/services/ads_service.dart';
import 'package:arrowpathpuzzle/app/data/services/iap_service.dart';
import 'package:arrowpathpuzzle/app/data/services/settings_service.dart';
import 'package:arrowpathpuzzle/app/data/services/wallet_service.dart';
import 'package:arrowpathpuzzle/app/modules/game/controllers/game_controller.dart';
import 'package:arrowpathpuzzle/app/modules/game/views/board_view.dart';
import 'package:arrowpathpuzzle/app/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'helpers/test_app.dart';

void main() {
  tearDown(Get.reset);

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadFonts();
  });

  Future<void> pumpFor(WidgetTester t, Duration d) async {
    for (var i = 0; i < d.inMilliseconds ~/ 100; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(390, 844) * 3;
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  test('difficulty rises with the level', () {
    expect(LevelCatalog.tierFor(5), Difficulty.easy);
    expect(LevelCatalog.tierFor(40), Difficulty.normal);
    expect(LevelCatalog.tierFor(100), Difficulty.hard);
    expect(LevelCatalog.tierFor(180), Difficulty.expert);
    final daily = LevelCatalog.daily(DateTime(2026, 12, 4));
    expect(daily.difficulty, Difficulty.expert);
    expect(
      (daily.cols, daily.rows),
      (LevelCatalog.dailyCols, LevelCatalog.dailyRows),
    );
  });

  test('line thickness: auto follows difficulty, a choice overrides it', () {
    expect(
      strokeFor(Difficulty.expert, 0),
      lessThan(strokeFor(Difficulty.easy, 0)),
    );
    expect(strokeFor(Difficulty.easy, 1), strokeFor(Difficulty.expert, 1));
    expect(dotAlphaFor(Difficulty.expert, 3), greaterThan(0));
  });

  test('Remove Ads stops forced ads but keeps optional rewarded ads', () async {
    await setupServices();
    final wallet = Get.find<WalletService>();
    final ads = Get.find<AdsService>();
    final iap = Get.find<IapService>();
    expect(ads.forcedEligible, isTrue);
    expect(iap.isOwned(IapConfig.removeAds), isFalse);

    await wallet.setRemoveAds(true);
    expect(wallet.adFree, isTrue);
    expect(ads.forcedEligible, isFalse);
    expect(ads.eligible, isTrue);
    expect(iap.isOwned(IapConfig.removeAds), isTrue);
  });

  test('Remove Ads is remembered across restarts', () async {
    await setupServices(tweak: (s) => s.m[StorageKeys.removeAds] = true);
    expect(Get.find<WalletService>().removeAds.value, isTrue);
    expect(Get.find<AdsService>().forcedEligible, isFalse);
  });

  testWidgets('out of hints with an ad ready shows the AD badge', (t) async {
    phone(t);
    await setupServices(tweak: (s) => s.m[StorageKeys.hints] = 0);
    Get.find<AdsService>().rewardedReady.value = true;
    await t.pumpWidget(app(Routes.shell));
    await pumpFor(t, const Duration(milliseconds: 500));
    Get.toNamed<void>(Routes.game, arguments: const GameArgs.campaign(24));
    await pumpFor(t, const Duration(seconds: 2));
    expect(Get.find<GameController>().adHintReady, isTrue);
    expect(find.text('AD'), findsOneWidget);
    expect(find.text('Aim'), findsOneWidget);

    Get.find<AdsService>().rewardedReady.value = false;
    await pumpFor(t, const Duration(milliseconds: 500));
    expect(find.text('AD'), findsNothing);
    expect(find.text('+'), findsOneWidget);

    Get.find<SettingsService>().lineThickness.value = 3;
    await t.pump();
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await pumpFor(t, const Duration(seconds: 3));
  });

  testWidgets('locks wait for their key, ice cracks first, undo restores', (
    t,
  ) async {
    phone(t);
    await setupServices();
    await t.pumpWidget(app(Routes.shell));
    await pumpFor(t, const Duration(milliseconds: 500));
    Get.toNamed<void>(Routes.game, arguments: const GameArgs.campaign(160));
    await pumpFor(t, const Duration(seconds: 2));
    final c = Get.find<GameController>();
    final p = c.puzzle;

    final locked = p.locks.keys.first;
    final hearts = c.hearts.value;
    c.tapArrow(locked);
    await pumpFor(t, const Duration(milliseconds: 300));
    expect(c.remaining, contains(locked));
    expect(c.hearts.value, hearts, reason: 'a lock costs no heart');
    expect(c.message.value.text, contains('Locked'));

    // Play with hints until an ice arrow is cracked, then undo it.
    var guard = 0;
    while (c.cracked.isEmpty && guard++ < 200) {
      c.tapArrow(BoardLogic.bestHint(p, c.remaining)!);
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(c.cracked, isNotEmpty);
    final ice = c.cracked.first;
    expect(c.remaining, contains(ice));
    c.undo();
    expect(c.cracked, isEmpty);
    expect(c.remaining, contains(ice));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await pumpFor(t, const Duration(seconds: 3));
  });
}
