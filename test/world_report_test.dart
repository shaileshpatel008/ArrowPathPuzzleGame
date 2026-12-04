// ignore_for_file: unawaited_futures
import 'package:arrowpathpuzzle/app/data/models/player_stats.dart';
import 'package:arrowpathpuzzle/app/data/models/weekly_report.dart';
import 'package:arrowpathpuzzle/app/modules/album/views/picture_world.dart';
import 'package:arrowpathpuzzle/app/core/constants/storage_keys.dart';
import 'package:arrowpathpuzzle/app/data/services/progress_service.dart';
import 'package:arrowpathpuzzle/app/data/services/widget_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'helpers/test_app.dart';

void main() {
  test('every picture has its own place inside the world', () {
    final seen = <String>{};
    for (var i = 0; i < WorldPainter.shapes.length; i++) {
      final (foot, side) = WorldPainter.slot(i);
      expect(foot.dx - side / 2, greaterThanOrEqualTo(0));
      expect(foot.dx + side / 2, lessThanOrEqualTo(WorldPainter.width));
      expect(foot.dy - side, greaterThan(0));
      expect(foot.dy, lessThan(WorldPainter.height));
      expect(seen.add('${foot.dx.round()}:${foot.dy.round()}'), isTrue);
    }
    // The first pictures stand on the nearest hill.
    expect(
      WorldPainter.slot(0).$1.dy,
      greaterThan(WorldPainter.slot(80).$1.dy),
    );
  });

  test('weekly report compares with last week and picks a tip', () {
    final r = WeeklyReport(
      WeekStats(
        taps: 200,
        safeTaps: 150,
        playMs: 600000,
        arrows: 150,
        boards: 10,
      ),
      WeekStats(taps: 100, safeTaps: 90, playMs: 300000, arrows: 80, boards: 6),
    );
    final lines = {for (final l in r.lines) l.key: l};
    expect(lines['report_boards']!.change, 4);
    expect(lines['report_time']!.value, '10 min');
    expect(lines['report_time']!.change, 5);
    expect(lines['skill_planning']!.value, '75%');
    expect(lines['skill_planning']!.change, -15);
    expect(r.tipKey, 'tip_planning');

    final fast = WeeklyReport(
      WeekStats(taps: 100, safeTaps: 95, playMs: 100000, arrows: 90, boards: 8),
      WeekStats(),
    );
    expect(fast.tipKey, 'tip_great');
    expect(
      {for (final l in fast.lines) l.key: l}['report_boards']!.change,
      isNull,
    );
    expect(WeeklyReport(WeekStats(), WeekStats()).tipKey, 'tip_start');
    expect(WeeklyReport.minutes(5400000), '1 h 30 min');
  });

  testWidgets('widget gets the latest solved day, streak and texts', (t) async {
    await setupServices(
      tweak: (s) => s.m[StorageKeys.dailySolved] = [
        '2026-12-01',
        '2026-12-03',
        '2026-11-30',
      ],
    );
    final w = WidgetService(Get.find<ProgressService>());
    final data = w.payload;
    expect(data['solved'], '2026-12-03');
    expect(data['streak'], isA<int>());
    expect(data.keys, containsAll(['title', 'ready', 'done', 'streakText']));
    Get.reset();
  });
}
