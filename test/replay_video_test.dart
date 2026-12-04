import 'dart:io';
import 'dart:ui' as ui;

import 'package:arrowpathpuzzle/app/data/game/board_logic.dart';
import 'package:arrowpathpuzzle/app/data/game/level_catalog.dart';
import 'package:arrowpathpuzzle/app/data/game/puzzle.dart';
import 'package:arrowpathpuzzle/app/data/game/shape_library.dart';
import 'package:arrowpathpuzzle/app/modules/result/replay_video.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/test_app.dart';

List<int> solve(Puzzle p) {
  final alive = {for (final s in p.snakes) s.id};
  final order = <int>[];
  while (alive.isNotEmpty) {
    final id = BoardLogic.bestHint(p, alive)!;
    alive.remove(id);
    order.add(id);
  }
  return order;
}

ReplayScene scene(Puzzle p) => ReplayScene(
  puzzle: p,
  order: solve(p),
  shape: ShapeLibrary.byId(p.shapeId),
  title: 'Level 112',
  subtitle: 'Hard · Heart',
  duration: const Duration(minutes: 1, seconds: 23),
  stars: 2,
  clearedLabel: 'Cleared',
  solvedLabel: 'Solved in 1:23',
  challenge: 'Can you beat my time?',
  storeBadge: 'Free on Google Play',
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadFonts();
  });

  test('replay timeline covers every arrow and ends on the picture', () {
    final s = scene(LevelCatalog.level(112));
    expect(s.order.length, s.puzzle.snakes.length);
    expect(s.clearedAt(0), 0);
    expect(s.clearedAt(s.clearEnd), s.order.length);
    expect(s.length, inInclusiveRange(5, 12));
  });

  testWidgets('frames are full-size RGBA', (t) async {
    final s = scene(LevelCatalog.daily(DateTime(2026, 12, 4)));
    await t.runAsync(() async {
      final dir = Platform.environment['REPLAY_FRAMES'];
      for (final at in [0.0, s.clearEnd * .5, s.clearEnd + .7, s.length]) {
        final bytes = await ReplayVideo.renderFrame(s, at);
        expect(bytes.length, ReplayVideo.width * ReplayVideo.height * 4);
        if (dir == null) continue;
        // Optional: REPLAY_FRAMES=/some/dir saves PNGs to look at.
        final recorder = ui.PictureRecorder();
        ReplayVideo.paintFrame(Canvas(recorder), s, at);
        final image = await recorder.endRecording().toImage(
          ReplayVideo.width,
          ReplayVideo.height,
        );
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          '$dir/frame_${at.toStringAsFixed(1)}.png',
        ).writeAsBytesSync(png!.buffer.asUint8List());
      }
    });
  });
}
