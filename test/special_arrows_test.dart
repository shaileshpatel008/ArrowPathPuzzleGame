import 'package:arrowpathpuzzle/app/data/game/board_logic.dart';
import 'package:arrowpathpuzzle/app/data/game/level_catalog.dart';
import 'package:arrowpathpuzzle/app/data/game/puzzle.dart';
import 'package:flutter_test/flutter_test.dart';

/// Plays a board with the real rules: locked arrows wait for their key,
/// ice takes two taps, bombs clear the arrows touching their tail.
int play(Puzzle p) {
  final alive = {for (final s in p.snakes) s.id};
  final cracked = <int>{};
  var taps = 0;
  while (alive.isNotEmpty) {
    final id = BoardLogic.bestHint(p, alive);
    if (id == null) fail('stuck with ${alive.length} arrows left');
    expect(p.isLocked(id, alive), isFalse);
    taps++;
    if (p.frozen.contains(id) && cracked.add(id)) continue;
    alive.remove(id);
    if (p.bombs.contains(id)) alive.removeAll(BoardLogic.blast(p, id, alive));
    if (taps > 2000) fail('too many taps');
  }
  return taps;
}

void main() {
  test('special arrows start at their levels and keep roles apart', () {
    expect(LevelCatalog.level(LevelCatalog.iceFrom - 1).hasSpecials, isFalse);
    final p = LevelCatalog.level(160);
    expect(p.frozen, isNotEmpty);
    expect(p.locks, isNotEmpty);
    expect(p.bombs, isNotEmpty);
    final roles = [...p.frozen, ...p.locks.keys, ...p.keys, ...p.bombs];
    expect(roles.toSet().length, roles.length);
    for (final e in p.locks.entries) {
      expect(e.value, greaterThan(e.key), reason: 'key must leave first');
    }
  });

  test('every campaign level can be finished with the full rules', () {
    for (var l = 1; l <= LevelCatalog.totalLevels; l++) {
      play(LevelCatalog.level(l));
    }
  });

  test('daily, cup, endless, zen and timed boards can be finished', () {
    for (var d = 1; d <= 14; d++) {
      play(LevelCatalog.daily(DateTime(2026, 12, d)));
    }
    for (var b = 0; b < 5; b++) {
      play(LevelCatalog.weekly(2900, b));
    }
    for (var i = 0; i < 20; i++) {
      play(LevelCatalog.endless(i));
      play(LevelCatalog.zen(i));
      play(LevelCatalog.timed(i));
    }
  });

  test('a bomb clears the arrows touching its tail', () {
    final p = LevelCatalog.level(150);
    final bomb = p.bombs.first;
    final alive = {for (final s in p.snakes) s.id};
    final hit = BoardLogic.blast(p, bomb, alive);
    expect(hit.length, inInclusiveRange(2, 5));
    expect(hit, isNot(contains(bomb)));
  });
}
