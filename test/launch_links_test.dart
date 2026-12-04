// ignore_for_file: unawaited_futures
import 'package:arrowpathpuzzle/app/data/models/challenge.dart';
import 'package:arrowpathpuzzle/app/data/models/level_result.dart';
import 'package:arrowpathpuzzle/app/data/services/link_service.dart';
import 'package:arrowpathpuzzle/app/modules/game/controllers/game_controller.dart';
import 'package:arrowpathpuzzle/app/routes/app_routes.dart';
import 'package:arrowpathpuzzle/app/core/constants/storage_keys.dart';
import 'package:arrowpathpuzzle/app/core/utils/day.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'helpers/test_app.dart';

/// Opening the app cold from the home-screen widget or a challenge link:
/// the splash runs, Home appears, then the link is acted on — no crash.
void main() {
  tearDown(Get.reset);

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadFonts();
  });

  Future<void> pumpFor(WidgetTester t, Duration d) async {
    for (var i = 0; i < d.inMilliseconds ~/ 50; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(390, 844) * 3;
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  testWidgets('widget tap on a cold start opens the daily puzzle', (t) async {
    phone(t);
    await setupServices();
    Get.put(LinkService(), permanent: true).openDaily.value = true;
    await t.pumpWidget(app(Routes.splash));
    await pumpFor(t, const Duration(seconds: 5));
    expect(t.takeException(), isNull);
    expect(Get.currentRoute, Routes.game);
    expect(Get.find<GameController>().isDaily, isTrue);
    await t.pumpWidget(const SizedBox());
    await pumpFor(t, const Duration(seconds: 3));
  });

  testWidgets('cold start for a new player: daily shows the arrow intro', (
    t,
  ) async {
    phone(t);
    await setupServices(
      tweak: (s) {
        s.m.remove(StorageKeys.seenArrowTypes);
        s.m[StorageKeys.highestCleared] = 5;
      },
    );
    Get.put(LinkService(), permanent: true).openDaily.value = true;
    await t.pumpWidget(app(Routes.splash));
    await pumpFor(t, const Duration(seconds: 6));
    expect(t.takeException(), isNull);
    expect(Get.currentRoute, Routes.game);
    expect(find.text('New arrows!'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await pumpFor(t, const Duration(seconds: 3));
  });

  testWidgets('widget tap on a cold start after today is solved', (t) async {
    phone(t);
    await setupServices(
      tweak: (s) => s.m[StorageKeys.dailySolved] = [Day.todayKey()],
    );
    final links = Get.put(LinkService(), permanent: true);
    await t.pumpWidget(app(Routes.splash));
    // The link arrives a moment later, while Home is appearing.
    await pumpFor(t, const Duration(milliseconds: 1800));
    links.openDaily.value = true;
    await pumpFor(t, const Duration(seconds: 4));
    expect(t.takeException(), isNull);
    expect(Get.currentRoute, Routes.daily);
    await t.pumpWidget(const SizedBox());
    await pumpFor(t, const Duration(seconds: 3));
  });

  testWidgets('challenge link on a cold start shows the challenge', (t) async {
    phone(t);
    await setupServices();
    Get.put(LinkService(), permanent: true).pending.value = Challenge.parse(
      'L5.40',
    );
    await t.pumpWidget(app(Routes.splash));
    await pumpFor(t, const Duration(seconds: 5));
    expect(t.takeException(), isNull);
    expect(find.text('A friend challenged you!'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await pumpFor(t, const Duration(seconds: 3));
  });

  testWidgets('widget tap while a game is open goes to the daily', (t) async {
    phone(t);
    await setupServices();
    final links = Get.put(LinkService(), permanent: true);
    await t.pumpWidget(app(Routes.splash));
    await pumpFor(t, const Duration(seconds: 3));
    Get.toNamed<void>(Routes.game, arguments: const GameArgs.campaign(3));
    await pumpFor(t, const Duration(seconds: 2));
    links.openDaily.value = true;
    await pumpFor(t, const Duration(seconds: 3));
    expect(t.takeException(), isNull);
    expect(Get.find<GameController>().isDaily, isTrue);
    await t.pumpWidget(const SizedBox());
    await pumpFor(t, const Duration(seconds: 3));
  });
}
