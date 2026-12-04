// ignore_for_file: unawaited_futures
import 'package:arrowpathpuzzle/app/data/game/board_logic.dart';
import 'package:arrowpathpuzzle/app/data/models/challenge.dart';
import 'package:arrowpathpuzzle/app/data/models/level_result.dart';
import 'package:arrowpathpuzzle/app/data/services/audio_service.dart';
import 'package:arrowpathpuzzle/app/data/services/ghost_service.dart';
import 'package:arrowpathpuzzle/app/data/services/progress_service.dart';
import 'package:arrowpathpuzzle/app/modules/game/controllers/game_controller.dart';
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

  group('challenge codes', () {
    test('every mode survives a round trip', () {
      final boards = [
        const GameArgs.campaign(112),
        GameArgs.daily(DateTime(2026, 12, 4)),
        const GameArgs.endless(7),
        const GameArgs.zen(3),
        const GameArgs.timed(9),
        const GameArgs.weekly(2900, 2),
      ];
      for (final b in boards) {
        final code = Challenge(b, 83).code;
        final back = Challenge.parse(code)!;
        expect(back.code, code);
        expect(back.seconds, 83);
        expect(back.args.isChallenge, isTrue);
        expect(Challenge.boardKey(back.args), Challenge.boardKey(b));
        expect(back.args.puzzle.snakes.length, b.puzzle.snakes.length);
      }
      expect(const Challenge(GameArgs.campaign(112), 83).code, 'L112.83');
    });

    test('links and pasted text are read, bad codes are refused', () {
      expect(Challenge.parse('arrowpath://challenge/L5.40')?.code, 'L5.40');
      expect(
        Challenge.parse(const Challenge(GameArgs.campaign(5), 40).link)?.code,
        'L5.40',
      );
      expect(Challenge.parse('  L5.40 ')?.code, 'L5.40');
      for (final bad in [
        '',
        'hello',
        'L0.40',
        'L99999.40',
        'L5.0',
        'D20261341.30',
        'W12-9.30',
        'Snot_a_shape.30',
        'X5.40',
      ]) {
        expect(Challenge.parse(bad), isNull, reason: bad);
      }
    });

    test('a challenge never advances and never collects', () {
      final a = const GameArgs.campaign(30).asChallenge(60);
      expect(a.next, isNull);
      expect(a.collects, isFalse);
      expect(a.showsClock, isTrue);
      expect(a.plain.isChallenge, isFalse);
    });
  });

  test('musical boards climb the scale and end on the top note', () {
    for (final total in [1, 2, 7, 23, 60, 140]) {
      final notes = [
        for (var c = 1; c <= total; c++) AudioService.noteFor(c, total),
      ];
      expect(notes.last, AudioService.noteCount - 1, reason: '$total');
      expect(notes.every((n) => n >= 0 && n < AudioService.noteCount), isTrue);
      if (total > 6) {
        expect(notes[total - 2], greaterThan(notes.first), reason: '$total');
      }
    }
  });

  testWidgets('ghost keeps only the faster run', (t) async {
    await setupServices();
    final g = Get.find<GhostService>();
    expect(await g.offer('L1', [(id: 1, ms: 500), (id: 0, ms: 900)]), isNull);
    expect(g.best('L1')!.last.ms, 900);
    expect(await g.offer('L1', [(id: 1, ms: 700), (id: 0, ms: 1200)]), 900);
    expect(g.best('L1')!.last.ms, 900, reason: 'slower run is not saved');
    expect(await g.offer('L1', [(id: 1, ms: 300), (id: 0, ms: 600)]), 900);
    expect(g.best('L1')!.last.ms, 600);
  });

  testWidgets('winning a challenge leaves progress alone, saves a ghost', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844) * 3;
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await setupServices();
    final progress = Get.find<ProgressService>();
    final before = progress.highestCleared.value;
    await t.pumpWidget(app(Routes.shell));
    await pumpFor(t, const Duration(milliseconds: 500));

    final level = before + 1;
    final ch = Challenge.parse('L$level.600')!;
    Get.toNamed<void>(Routes.game, arguments: ch.args);
    await pumpFor(t, const Duration(seconds: 2));
    final c = Get.find<GameController>();
    expect(c.title, 'Friend\'s challenge');
    var guard = 0;
    while (c.remaining.isNotEmpty && guard++ < 300) {
      c.tapArrow(BoardLogic.bestHint(c.puzzle, c.remaining)!);
      await t.pump(const Duration(milliseconds: 60));
    }
    await pumpFor(t, const Duration(seconds: 3));

    expect(progress.highestCleared.value, before);
    expect(Get.find<GhostService>().best('L$level'), isNotNull);
    expect(find.text('You beat it!'), findsOneWidget);
    expect(find.text('Challenge'), findsOneWidget);
    expect(find.text('View album'), findsNothing);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await pumpFor(t, const Duration(seconds: 3));
  });
}
