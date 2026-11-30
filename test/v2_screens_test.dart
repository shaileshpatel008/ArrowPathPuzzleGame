// ignore_for_file: unawaited_futures
import 'package:arrowpathpuzzle/app/data/game/board_logic.dart';
import 'package:arrowpathpuzzle/app/data/models/level_result.dart';
import 'package:arrowpathpuzzle/app/data/services/player_stats_service.dart';
import 'package:arrowpathpuzzle/app/modules/album/views/album_view.dart';
import 'package:arrowpathpuzzle/app/modules/game/controllers/game_controller.dart';
import 'package:arrowpathpuzzle/app/modules/game/views/game_view.dart';
import 'package:arrowpathpuzzle/app/modules/profile/views/profile_view.dart';
import 'package:arrowpathpuzzle/app/modules/result/views/result_view.dart';
import 'package:arrowpathpuzzle/app/modules/shell/controllers/shell_controller.dart';
import 'package:arrowpathpuzzle/app/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'helpers/test_app.dart';

void main() {
  tearDown(Get.reset);

  Future<void> pumpFor(WidgetTester t, Duration d) async {
    for (var i = 0; i < d.inMilliseconds ~/ 100; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> cleanUp(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await pumpFor(t, const Duration(seconds: 3));
  }

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadFonts();
  });

  void phone(WidgetTester t, {Size size = const Size(390, 844)}) {
    t.view.physicalSize = size * 3;
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  testWidgets('every tab renders', (t) async {
    phone(t);
    await setupServices();
    await t.pumpWidget(app(Routes.shell));
    await pumpFor(t, const Duration(seconds: 1));
    final shell = Get.find<ShellController>();
    for (final tab in ShellTab.values) {
      shell.select(tab);
      await pumpFor(t, const Duration(seconds: 1));
      expect(t.takeException(), isNull, reason: '$tab');
    }
    shell.select(ShellTab.album);
    await pumpFor(t, const Duration(milliseconds: 600));
    expect(find.byType(AlbumView), findsOneWidget);
    expect(find.text('Shape Album'), findsOneWidget);
    shell.select(ShellTab.profile);
    await pumpFor(t, const Duration(milliseconds: 600));
    expect(find.byType(ProfileView), findsOneWidget);
    expect(find.text('Brain stats'), findsOneWidget);
    await t.tap(find.text('Leaderboard'));
    await pumpFor(t, const Duration(milliseconds: 600));
    expect(t.takeException(), isNull);
    await cleanUp(t);
  });

  testWidgets('tablet shell uses a side rail', (t) async {
    phone(t, size: const Size(1280, 800));
    await setupServices();
    await t.pumpWidget(app(Routes.shell));
    await pumpFor(t, const Duration(seconds: 1));
    expect(t.takeException(), isNull);
    expect(find.text('Album'), findsWidgets);
    await cleanUp(t);
  });

  for (final size in [const Size(390, 844), const Size(1280, 800)]) {
    testWidgets('game: tapping a free arrow clears it (${size.width})', (
      t,
    ) async {
      phone(t, size: size);
      await setupServices();
      await t.pumpWidget(app(Routes.shell));
      await pumpFor(t, const Duration(milliseconds: 500));
      Get.toNamed<void>(Routes.game, arguments: const GameArgs.campaign(24));
      await pumpFor(t, const Duration(seconds: 2));
      expect(find.byType(GameView), findsOneWidget);
      final c = Get.find<GameController>();
      final before = c.remaining.length;
      final free = BoardLogic.freeIds(c.puzzle, c.remaining).first;
      final head = c.byId[free]!.head;
      c.tapAt(head.col + .5, head.row + .5);
      await pumpFor(t, const Duration(seconds: 1));
      expect(c.remaining.length, before - 1);
      c.undo();
      await pumpFor(t, const Duration(seconds: 1));
      expect(c.remaining.length, before);
      await t.tap(find.text('Zoom'));
      await pumpFor(t, const Duration(seconds: 1));
      expect(c.zoomed.value, isTrue);
      expect(t.takeException(), isNull);
      await cleanUp(t);
    });
  }

  testWidgets('clearing a board shows the picture and fills the album', (
    t,
  ) async {
    phone(t);
    await setupServices();
    await t.pumpWidget(app(Routes.shell));
    await pumpFor(t, const Duration(milliseconds: 500));
    Get.toNamed<void>(Routes.game, arguments: const GameArgs.campaign(24));
    await pumpFor(t, const Duration(seconds: 2));
    final c = Get.find<GameController>();
    final stats = Get.find<PlayerStatsService>();
    final albumBefore = stats.albumCount;
    var guard = 0;
    while (c.remaining.isNotEmpty && guard++ < 200) {
      final id = BoardLogic.bestHint(c.puzzle, c.remaining)!;
      c.tapArrow(id);
      await t.pump(const Duration(milliseconds: 50));
    }
    await pumpFor(t, const Duration(seconds: 3));
    expect(find.byType(ResultView), findsOneWidget);
    expect(find.textContaining('complete!'), findsOneWidget);
    expect(stats.albumCount, albumBefore + 1);
    expect(t.takeException(), isNull);
    await cleanUp(t);
  });

  testWidgets('zen and timed boards open', (t) async {
    phone(t);
    await setupServices();
    await t.pumpWidget(app(Routes.shell));
    await pumpFor(t, const Duration(milliseconds: 500));
    for (final a in const [
      GameArgs.zen(0),
      GameArgs.timed(0),
      GameArgs.weekly(2900, 0),
      GameArgs.event('diya'),
    ]) {
      Get.toNamed<void>(Routes.game, arguments: a);
      await pumpFor(t, const Duration(seconds: 1));
      expect(find.byType(GameView), findsOneWidget, reason: '${a.mode}');
      expect(t.takeException(), isNull, reason: '${a.mode}');
      Get.back<void>();
      await pumpFor(t, const Duration(seconds: 1));
    }
    await cleanUp(t);
  });
}
