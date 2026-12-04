import 'dart:typed_data';

import 'puzzle.dart';

/// Result of looking ahead of an arrow's head.
class RayResult {
  const RayResult(this.cells, this.blockerId);

  /// Free cells in front of the head, up to the edge or the blocker.
  final List<Cell> cells;

  /// Id of the first arrow in the way, or null when the path is clear.
  final int? blockerId;

  bool get isClear => blockerId == null;
}

/// Pure rules of the game. No Flutter, no state: easy to unit test.
abstract final class BoardLogic {
  /// Grid of snake ids (or -1) for the snakes in [alive].
  static Int32List occupancy(Puzzle p, Iterable<int> alive) {
    final grid = Int32List(p.rows * p.cols)..fillRange(0, p.rows * p.cols, -1);
    final byId = {for (final s in p.snakes) s.id: s};
    for (final id in alive) {
      for (final c in byId[id]!.cells) {
        grid[c.row * p.cols + c.col] = id;
      }
    }
    return grid;
  }

  /// Walks from the head of [s] to the edge of the board.
  static RayResult cast(Puzzle p, Snake s, Int32List grid) {
    final cells = <Cell>[];
    var c = s.head.step(s.direction);
    while (p.inBounds(c)) {
      final who = grid[c.row * p.cols + c.col];
      if (who >= 0 && who != s.id) return RayResult(cells, who);
      cells.add(c);
      c = c.step(s.direction);
    }
    return RayResult(cells, null);
  }

  /// Ids of the arrows that can leave right now (way out clear and not
  /// locked). Ice only needs an extra tap, so it counts as free.
  static List<int> freeIds(Puzzle p, Iterable<int> alive) {
    final set = alive.toSet();
    final grid = occupancy(p, set);
    final byId = {for (final s in p.snakes) s.id: s};
    return [
      for (final id in set)
        if (!p.isLocked(id, set) && cast(p, byId[id]!, grid).isClear) id,
    ];
  }

  /// Arrows that go with bomb [bombId]: every arrow in [alive] with a cell
  /// next to (or diagonal to) the bomb's tail.
  static List<int> blast(Puzzle p, int bombId, Iterable<int> alive) {
    final byId = {for (final s in p.snakes) s.id: s};
    final tail = byId[bombId]!.cells.last;
    final hit = <int>[];
    for (final id in alive) {
      if (id == bombId) continue;
      final near = byId[id]!.cells.any(
        (c) => (c.row - tail.row).abs() <= 1 && (c.col - tail.col).abs() <= 1,
      );
      if (near) hit.add(id);
    }
    hit.sort();
    return hit;
  }

  /// Number of rounds needed when every free arrow leaves each round, or -1
  /// when the board gets stuck. A rough difficulty signal.
  static int solveDepth(Puzzle p, [Iterable<int>? alive]) {
    final left = {...alive ?? p.snakes.map((s) => s.id)};
    var depth = 0;
    while (left.isNotEmpty) {
      final free = freeIds(p, left);
      if (free.isEmpty) return -1;
      left.removeAll(free);
      depth++;
    }
    return depth;
  }

  static bool isSolvable(Puzzle p, [Iterable<int>? alive]) =>
      solveDepth(p, alive) >= 0;

  /// The best arrow to suggest: free, and blocking as many others as
  /// possible (so the hint actually opens the board up).
  static int? bestHint(Puzzle p, Iterable<int> alive) {
    final ids = alive.toList();
    final set = ids.toSet();
    final grid = occupancy(p, ids);
    final byId = {for (final s in p.snakes) s.id: s};
    final blocks = <int, int>{};
    final free = <int>[];
    for (final id in ids) {
      if (p.isLocked(id, set)) {
        final key = p.locks[id]!;
        blocks[key] = (blocks[key] ?? 0) + 1;
        continue;
      }
      final r = cast(p, byId[id]!, grid);
      if (r.isClear) {
        free.add(id);
      } else {
        blocks[r.blockerId!] = (blocks[r.blockerId!] ?? 0) + 1;
      }
    }
    if (free.isEmpty) return null;
    free.sort((a, b) {
      final d = (blocks[b] ?? 0).compareTo(blocks[a] ?? 0);
      return d != 0 ? d : a.compareTo(b);
    });
    return free.first;
  }

  /// Snake whose body is nearest to a tap at fractional grid position
  /// ([x] = column, [y] = row). Taps a little off the line still count.
  static int? hitTest(
    Puzzle p,
    Iterable<int> alive,
    double x,
    double y, {
    double radius = 0.85,
  }) {
    final byId = {for (final s in p.snakes) s.id: s};
    int? best;
    var bestD = radius * radius;
    for (final id in alive) {
      final cells = byId[id]!.cells;
      for (var i = 0; i < cells.length; i++) {
        // Distance to the segment between consecutive cell centres.
        final a = cells[i];
        final b = i + 1 < cells.length ? cells[i + 1] : a;
        final d = _segDist2(
          x,
          y,
          a.col + .5,
          a.row + .5,
          b.col + .5,
          b.row + .5,
        );
        if (d < bestD) {
          bestD = d;
          best = id;
        }
      }
    }
    return best;
  }

  static double _segDist2(
    double px,
    double py,
    double ax,
    double ay,
    double bx,
    double by,
  ) {
    final dx = bx - ax, dy = by - ay;
    final len = dx * dx + dy * dy;
    var t = len == 0 ? 0.0 : ((px - ax) * dx + (py - ay) * dy) / len;
    t = t.clamp(0.0, 1.0);
    final cx = ax + dx * t - px, cy = ay + dy * t - py;
    return cx * cx + cy * cy;
  }
}
