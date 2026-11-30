import 'package:arrowpathpuzzle/app/data/game/board_logic.dart';
import 'package:arrowpathpuzzle/app/data/game/level_catalog.dart';
import 'package:arrowpathpuzzle/app/data/game/puzzle.dart';
import 'package:arrowpathpuzzle/app/data/game/seasonal_event.dart';
import 'package:arrowpathpuzzle/app/data/game/shape_library.dart';
import 'package:flutter_test/flutter_test.dart';

void _checkPuzzle(Puzzle p, String label) {
  expect(p.snakes, isNotEmpty, reason: '$label has arrows');
  expect(BoardLogic.isSolvable(p), isTrue, reason: '$label solvable');
  final seen = <Cell>{};
  for (final s in p.snakes) {
    for (var i = 0; i < s.cells.length; i++) {
      final c = s.cells[i];
      expect(p.mask.contains(c.row, c.col), isTrue, reason: '$label in mask');
      expect(seen.add(c), isTrue, reason: '$label no overlap');
      if (i > 0) {
        final prev = s.cells[i - 1];
        expect(
          (prev.row - c.row).abs() + (prev.col - c.col).abs(),
          1,
          reason: '$label body is connected',
        );
      }
    }
  }
}

void main() {
  test('every shape rasterises to a usable board', () {
    for (final s in ShapeLibrary.all) {
      for (final n in [7, 14, 24]) {
        final m = s.mask(n);
        expect(m.count, greaterThan(n * n * .2), reason: '${s.id}@$n');
      }
    }
    final ids = ShapeLibrary.all.map((s) => s.id).toSet();
    expect(ids.length, ShapeLibrary.all.length, reason: 'unique ids');
  });

  test('all campaign levels are solvable, shaped and ramp up', () {
    for (var l = 1; l <= LevelCatalog.totalLevels; l++) {
      final p = LevelCatalog.level(l);
      _checkPuzzle(p, 'level $l');
      expect(p.shapeId, LevelCatalog.shapeFor(l).id);
    }
    expect(LevelCatalog.level(1).size, lessThan(LevelCatalog.level(200).size));
    final late = LevelCatalog.level(180);
    final longest = late.snakes
        .map((s) => s.length)
        .reduce((a, b) => a > b ? a : b);
    expect(longest, greaterThanOrEqualTo(8));
  });

  test('generation is deterministic', () {
    final a = LevelCatalog.build(LevelCatalog.recipeFor(57));
    final b = LevelCatalog.build(LevelCatalog.recipeFor(57));
    expect(
      a.snakes.map((s) => '$s').toList(),
      b.snakes.map((s) => '$s').toList(),
    );
  });

  test('other modes are solvable', () {
    final day = DateTime(2026, 11, 30);
    for (var i = 0; i < 40; i++) {
      _checkPuzzle(LevelCatalog.daily(day.add(Duration(days: i))), 'daily $i');
      _checkPuzzle(LevelCatalog.endless(i), 'endless $i');
      _checkPuzzle(LevelCatalog.zen(i), 'zen $i');
      _checkPuzzle(LevelCatalog.timed(i), 'timed $i');
    }
    for (var b = 0; b < LevelCatalog.weeklyBoards; b++) {
      _checkPuzzle(LevelCatalog.weekly(2900, b), 'weekly $b');
    }
    for (final e in SeasonalEvents.all) {
      for (final s in e.shapes) {
        _checkPuzzle(LevelCatalog.event(s.id), 'event ${s.id}');
      }
    }
  });

  test('hint always points at an arrow that can leave', () {
    final p = LevelCatalog.level(90);
    final alive = p.snakes.map((s) => s.id).toSet();
    while (alive.isNotEmpty) {
      final h = BoardLogic.bestHint(p, alive);
      expect(h, isNotNull);
      final grid = BoardLogic.occupancy(p, alive);
      expect(BoardLogic.cast(p, p.snakes[h!], grid).isClear, isTrue);
      alive.remove(h);
    }
  });

  test('forgiving hit test finds the nearest arrow', () {
    final p = LevelCatalog.level(5);
    final s = p.snakes.first;
    final alive = p.snakes.map((e) => e.id);
    final hit = BoardLogic.hitTest(p, alive, s.head.col + .5, s.head.row + .5);
    expect(hit, s.id);
    expect(BoardLogic.hitTest(p, alive, -5, -5), isNull);
  });

  test('seasonal windows cover the whole year', () {
    expect(SeasonalEvents.live(DateTime(2026, 11, 30)), SeasonalEvents.lights);
    expect(SeasonalEvents.lights.daysLeft(DateTime(2026, 11, 30)), 1);
    expect(SeasonalEvents.live(DateTime(2026, 12)), SeasonalEvents.holiday);
    expect(SeasonalEvents.live(DateTime(2027, 1, 31)), SeasonalEvents.holiday);
    expect(SeasonalEvents.live(DateTime(2027, 2)), SeasonalEvents.love);
    expect(SeasonalEvents.live(DateTime(2028, 2, 29)), SeasonalEvents.love);
    expect(SeasonalEvents.live(DateTime(2027, 6, 14)), SeasonalEvents.ocean);
    expect(SeasonalEvents.live(DateTime(2027, 6, 15)), SeasonalEvents.sunshine);
    expect(SeasonalEvents.lights.unlockedCount(DateTime(2026, 11, 2)), 2);
    // Exactly one event is live on every day of a leap year.
    for (
      var d = DateTime(2028);
      d.year == 2028;
      d = d.add(const Duration(days: 1))
    ) {
      final liveCount = SeasonalEvents.all.where((e) => e.isLive(d)).length;
      expect(liveCount, 1, reason: '$d');
    }
    for (final e in SeasonalEvents.all) {
      expect(e.shapes.length, greaterThanOrEqualTo(6), reason: e.id);
    }
  });
}
