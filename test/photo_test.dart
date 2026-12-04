// ignore_for_file: unawaited_futures
import 'dart:ui' as ui;

import 'package:arrowpathpuzzle/app/data/game/board_logic.dart';
import 'package:arrowpathpuzzle/app/data/models/photo_puzzle.dart';
import 'package:arrowpathpuzzle/app/data/services/photo_service.dart';
import 'package:arrowpathpuzzle/app/data/services/progress_service.dart';
import 'package:arrowpathpuzzle/app/modules/game/controllers/game_controller.dart';
import 'package:arrowpathpuzzle/app/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'helpers/sample_photo.dart';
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

  test('rows follow the photo shape, within limits', () {
    expect(PhotoPuzzle.rowsFor(300, 400), 21);
    expect(PhotoPuzzle.rowsFor(400, 400), 16);
    expect(PhotoPuzzle.rowsFor(800, 400), PhotoPuzzle.minRows);
    expect(PhotoPuzzle.rowsFor(100, 900), PhotoPuzzle.maxRows);
  });

  test('saving keeps only the tiny grid and reads it back', () {
    final p = samplePhoto(number: 3);
    final back = PhotoPuzzle.decode(p.encode())!;
    expect((back.number, back.cols, back.rows), (3, p.cols, p.rows));
    expect(back.colors, p.colors);
    expect(p.encode().length, lessThan(2100));
    expect(PhotoPuzzle.decode('3;16;20;abc'), isNull);
    expect(PhotoPuzzle.decode(null), isNull);
  });

  testWidgets('a photo is cropped and shrunk to the board grid', (t) async {
    await t.runAsync(() async {
      // 300×600: left half red, right half blue.
      final rec = ui.PictureRecorder();
      ui.Canvas(rec)
        ..drawRect(
          const Rect.fromLTWH(0, 0, 150, 600),
          Paint()..color = const Color(0xFFE03131),
        )
        ..drawRect(
          const Rect.fromLTWH(150, 0, 150, 600),
          Paint()..color = const Color(0xFF1C7ED6),
        );
      final img = await rec.endRecording().toImage(300, 600);
      final png = (await img.toByteData(format: ui.ImageByteFormat.png))!;
      final p = await PhotoPuzzle.fromImage(png.buffer.asUint8List(), 1);
      expect(p.cols, 16);
      expect(p.rows, PhotoPuzzle.maxRows);
      int red(int c) => (c >> 16) & 0xFF;
      int blue(int c) => c & 0xFF;
      final left = p.colors[5 * 16 + 1], right = p.colors[5 * 16 + 14];
      expect(red(left), greaterThan(blue(left)));
      expect(blue(right), greaterThan(red(right)));
    });
  });

  testWidgets('a photo board plays, reveals the photo, keeps progress', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844) * 3;
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await setupServices();
    final photo = await Get.find<PhotoService>().save(samplePhoto());
    final progress = Get.find<ProgressService>();
    final before = progress.highestCleared.value;
    await t.pumpWidget(app(Routes.shell));
    await pumpFor(t, const Duration(milliseconds: 500));

    Get.toNamed<void>(Routes.game, arguments: photo.args);
    await pumpFor(t, const Duration(seconds: 2));
    final c = Get.find<GameController>();
    expect(c.title, 'Photo Puzzle');
    expect((c.puzzle.cols, c.puzzle.rows), (photo.cols, photo.rows));
    var guard = 0;
    while (c.remaining.isNotEmpty && guard++ < 400) {
      c.tapArrow(BoardLogic.bestHint(c.puzzle, c.remaining)!);
      await t.pump(const Duration(milliseconds: 40));
    }
    await pumpFor(t, const Duration(seconds: 3));

    expect(progress.highestCleared.value, before);
    expect(find.text('Photo revealed!'), findsOneWidget);
    expect(find.text('Challenge'), findsNothing);
    expect(find.text('Try another photo'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await pumpFor(t, const Duration(seconds: 3));
  });
}
