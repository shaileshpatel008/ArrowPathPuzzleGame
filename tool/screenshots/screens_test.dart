// ignore_for_file: unawaited_futures
// Renders every screen to PNG, for design review and Play Store screenshots.
//
//   flutter test tool/screenshots/screens_test.dart --update-goldens
//
// Output: tool/screenshots/out/<size>/<screen>.png
// Any layout overflow makes the run fail, so this doubles as a UI smoke test.

import 'package:arrowpathpuzzle/app/core/constants/storage_keys.dart';
import 'package:arrowpathpuzzle/app/core/utils/day.dart';
import 'package:arrowpathpuzzle/app/data/game/board_logic.dart';
import 'package:arrowpathpuzzle/app/data/game/seasonal_event.dart';
import 'package:arrowpathpuzzle/app/data/game/shape_library.dart';
import 'package:arrowpathpuzzle/app/data/models/level_result.dart';
import 'package:arrowpathpuzzle/app/data/models/player_stats.dart';
import 'package:arrowpathpuzzle/app/data/services/player_stats_service.dart';
import 'package:arrowpathpuzzle/app/modules/game/controllers/game_controller.dart';
import 'package:arrowpathpuzzle/app/modules/shell/controllers/shell_controller.dart';
import 'package:arrowpathpuzzle/app/modules/profile/views/weekly_report_sheet.dart';
import 'package:arrowpathpuzzle/app/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../test/helpers/sample_photo.dart';
import '../../test/helpers/test_app.dart';

import 'package:arrowpathpuzzle/app/data/services/photo_service.dart';

// ----- Shots ------------------------------------------------------------------

typedef Shot = ({
  String name,
  String route,
  String skin,
  void Function(MemoryStorage)? tweak,
  Future<void> Function(WidgetTester t)? act,
});

Future<void> settle(WidgetTester t, [int ms = 1600]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// A mid-game player for v2: twelve pictures, brain stats, a cup run.
void seedV2(MemoryStorage s) {
  final st = PlayerStats();
  st.album.addAll(ShapeLibrary.classic.take(12).map((e) => e.id));
  st.album.add('icecream');
  st.achievements.addAll(['first_picture', 'flawless_10', 'week_streak']);
  st
    ..totalTaps = 940
    ..totalSafe = 865
    ..focusBest = 41
    ..boards = 87
    ..zenCleared = 9
    ..timedWins = 4;
  final week = Day.weekIndex(DateTime.now());
  st.weeks[week] = WeekStats(
    taps: 210,
    safeTaps: 193,
    playMs: 252000,
    arrows: 140,
    boards: 11,
  );
  st.weeks[week - 1] = WeekStats(
    taps: 300,
    safeTaps: 264,
    playMs: 430000,
    arrows: 200,
    boards: 14,
  );
  st.cupFor(week)
    ..board = 2
    ..ms = 151000;
  s.m[StorageKeys.player] = st.encode();
  s.m[StorageKeys.highestCleared] = 86;
  s.m[StorageKeys.stars] = {
    for (var l = 1; l <= 86; l++) '$l': l % 6 == 0 ? 2 : 3,
  };
}

Future<GameController> openGame(WidgetTester t, GameArgs args) async {
  Get.toNamed<void>(Routes.game, arguments: args);
  await settle(t);
  return Get.find<GameController>();
}

final shots = <Shot>[
  (
    name: '01_splash',
    route: Routes.splash,
    skin: 'daylight',
    tweak: null,
    act: null,
  ),
  (
    name: '02_onboarding',
    route: Routes.onboarding,
    skin: 'daylight',
    tweak: null,
    act: null,
  ),
  (
    name: '03_home',
    route: Routes.shell,
    skin: 'daylight',
    tweak: seedV2,
    act: null,
  ),
  (
    name: '04_game',
    route: Routes.shell,
    skin: 'daylight',
    tweak: seedV2,
    act: (t) async {
      final c = await openGame(t, const GameArgs.campaign(112));
      for (var i = 0; i < 6; i++) {
        c.tapArrow(BoardLogic.bestHint(c.puzzle, c.remaining)!);
        await settle(t, 200);
      }
      c.useHint();
    },
  ),
  (
    name: '05_game_colour',
    route: Routes.shell,
    skin: 'daylight',
    tweak: (s) {
      seedV2(s);
      s.m[StorageKeys.colourByDirection] = true;
    },
    act: (t) async {
      final c = await openGame(t, const GameArgs.campaign(140));
      for (var i = 0; i < 9; i++) {
        c.tapArrow(BoardLogic.bestHint(c.puzzle, c.remaining)!);
        await settle(t, 150);
      }
    },
  ),
  (
    name: '06_game_crash',
    route: Routes.shell,
    skin: 'daylight',
    tweak: seedV2,
    act: (t) async {
      final c = await openGame(t, const GameArgs.campaign(87));
      final free = BoardLogic.freeIds(c.puzzle, c.remaining).toSet();
      final blocked = c.remaining.firstWhere((id) => !free.contains(id));
      c.tapArrow(blocked);
      await settle(t, 120);
    },
  ),
  (
    name: '07_game_zoom',
    route: Routes.shell,
    skin: 'daylight',
    tweak: seedV2,
    act: (t) async {
      final c = await openGame(t, const GameArgs.campaign(200));
      c.cycleZoom();
      await settle(t, 600);
      c.cycleZoom();
    },
  ),
  (
    name: '08_cleared',
    route: Routes.shell,
    skin: 'daylight',
    tweak: seedV2,
    act: (t) async {
      Get.toNamed<void>(
        Routes.result,
        arguments: const LevelResult(
          args: GameArgs.campaign(87),
          stars: 3,
          taps: 26,
          crashes: 0,
          heartsLeft: 3,
          hintsUsed: 0,
          duration: Duration(seconds: 72),
          earnedHint: false,
          firstClear: true,
          streak: 0,
          arrows: 26,
          outcome: BoardOutcome(newPicture: true, albumCount: 13, unlocked: []),
        ),
      );
      await settle(t, 2400);
    },
  ),
  (
    name: '09_album',
    route: Routes.shell,
    skin: 'daylight',
    tweak: seedV2,
    act: (t) async => Get.find<ShellController>().select(ShellTab.album),
  ),
  (
    name: '10_profile',
    route: Routes.shell,
    skin: 'daylight',
    tweak: seedV2,
    act: (t) async => Get.find<ShellController>().select(ShellTab.profile),
  ),
  (
    name: '11_levels',
    route: Routes.shell,
    skin: 'daylight',
    tweak: seedV2,
    act: (t) async => Get.find<ShellController>().select(ShellTab.levels),
  ),
  (
    name: '12_daily',
    route: Routes.daily,
    skin: 'daylight',
    tweak: seedV2,
    act: null,
  ),
  (
    name: '13_zen',
    route: Routes.shell,
    skin: 'daylight',
    tweak: seedV2,
    act: (t) async => openGame(t, const GameArgs.zen(3)),
  ),
  (
    name: '14_timed',
    route: Routes.shell,
    skin: 'daylight',
    tweak: seedV2,
    act: (t) async => openGame(t, const GameArgs.timed(2)),
  ),
  (
    name: '15_out_of_hints',
    route: Routes.shell,
    skin: 'daylight',
    tweak: (s) {
      seedV2(s);
      s.m[StorageKeys.hints] = 0;
    },
    act: (t) async =>
        (await openGame(t, const GameArgs.campaign(24))).useHint(),
  ),
  (
    name: '16_themes',
    route: Routes.themes,
    skin: 'daylight',
    tweak: seedV2,
    act: null,
  ),
  (
    name: '17_settings',
    route: Routes.settings,
    skin: 'daylight',
    tweak: seedV2,
    act: null,
  ),
  (
    name: '18_shop',
    route: Routes.store,
    skin: 'daylight',
    tweak: seedV2,
    act: null,
  ),
  (
    name: '19_plus',
    route: Routes.plus,
    skin: 'daylight',
    tweak: seedV2,
    act: null,
  ),
  (
    name: '20_home_midnight',
    route: Routes.shell,
    skin: 'midnight',
    tweak: seedV2,
    act: null,
  ),
  (
    name: '21_game_neon',
    route: Routes.shell,
    skin: 'neon',
    tweak: seedV2,
    act: (t) async => openGame(t, const GameArgs.campaign(60)),
  ),
  (
    name: '22_special_arrows',
    route: Routes.shell,
    skin: 'daylight',
    tweak: seedV2,
    act: (t) async {
      final c = await openGame(t, const GameArgs.campaign(160));
      // Crack one ice arrow so both looks show.
      final ice = c.puzzle.frozen.first;
      c.cracked.add(ice);
      await settle(t, 200);
    },
  ),
  (
    name: '23_challenge_won',
    route: Routes.shell,
    skin: 'daylight',
    tweak: seedV2,
    act: (t) async {
      Get.toNamed<void>(
        Routes.result,
        arguments: LevelResult(
          args: const GameArgs.campaign(112).asChallenge(95),
          stars: 3,
          taps: 41,
          crashes: 0,
          heartsLeft: 3,
          hintsUsed: 0,
          duration: const Duration(seconds: 83),
          earnedHint: false,
          firstClear: false,
          streak: 0,
          arrows: 41,
          outcome: const BoardOutcome(
            newPicture: false,
            albumCount: 13,
            unlocked: [],
          ),
          previousBestMs: 91000,
        ),
      );
      await settle(t, 2400);
    },
  ),
  (
    name: '24_challenge_ghost',
    route: Routes.shell,
    skin: 'daylight',
    tweak: (s) {
      seedV2(s);
      s.m['ghost.L87'] = [for (var i = 0; i < 60; i++) '$i:${600 + i * 900}']
          .join(',');
    },
    act: (t) async {
      final c = await openGame(t, const GameArgs.campaign(87).asChallenge(70));
      for (var i = 0; i < 5; i++) {
        c.tapArrow(BoardLogic.bestHint(c.puzzle, c.remaining)!);
        await settle(t, 300);
      }
    },
  ),
  (
    name: '25_photo_game',
    route: Routes.shell,
    skin: 'daylight',
    tweak: seedV2,
    act: (t) async {
      final p = await Get.find<PhotoService>().save(samplePhoto());
      final c = await openGame(t, p.args);
      for (var i = 0; i < 4; i++) {
        c.tapArrow(BoardLogic.bestHint(c.puzzle, c.remaining)!);
        await settle(t, 300);
      }
    },
  ),
  (
    name: '26_photo_revealed',
    route: Routes.shell,
    skin: 'daylight',
    tweak: seedV2,
    act: (t) async {
      final p = await Get.find<PhotoService>().save(samplePhoto());
      Get.toNamed<void>(
        Routes.result,
        arguments: LevelResult(
          args: p.args,
          stars: 3,
          taps: 38,
          crashes: 0,
          heartsLeft: 3,
          hintsUsed: 0,
          duration: const Duration(seconds: 96),
          earnedHint: false,
          firstClear: false,
          streak: 0,
          arrows: 38,
          outcome: const BoardOutcome(
            newPicture: false,
            albumCount: 13,
            unlocked: [],
          ),
        ),
      );
      await settle(t, 2400);
    },
  ),
  (
    name: '27_weekly_report',
    route: Routes.shell,
    skin: 'daylight',
    tweak: seedV2,
    act: (t) async {
      Get.find<ShellController>().select(ShellTab.profile);
      await settle(t, 600);
      WeeklyReportSheet.show();
    },
  ),
];

void main() {
  const sizes = {
    // Matches the design mockups.
    'review_390x844': (Size(390, 844), 2.0),
    // Small phone + Play-compliant 1:2 ratio (1080x2160).
    'store_1080x2160': (Size(360, 720), 3.0),
    // 10-inch tablet, landscape (Play tablet screenshots).
    'tablet_1280x800': (Size(1280, 800), 2.0),
  };

  setUpAll(() async {
    await loadFonts();
    // Store images show a pack mid-season, not "last day".
    SeasonalEvents.clock = () => DateTime(2027, 6, 24);
  });

  for (final entry in sizes.entries) {
    for (final shot in shots) {
      testWidgets('${entry.key}/${shot.name}', (t) async {
        final (size, dpr) = entry.value;
        t.view.physicalSize = size * dpr;
        t.view.devicePixelRatio = dpr;
        addTearDown(t.view.reset);

        await setupServices(skin: shot.skin, tweak: shot.tweak);
        await t.pumpWidget(app(shot.route));
        await settle(t, shot.route == Routes.splash ? 1200 : 900);
        if (shot.act != null) {
          await shot.act!(t);
          await settle(t);
        }
        await expectLater(
          find.byType(GetMaterialApp),
          matchesGoldenFile('out/${entry.key}/${shot.name}.png'),
        );
        // Let pending timers (splash redirect, toasts) finish, then clean up.
        await settle(t, 2500);
        await t.pumpWidget(const SizedBox());
        await settle(t, 3000);
        Get.reset();
      });
    }
  }
}
