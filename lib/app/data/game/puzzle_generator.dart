import 'direction.dart';
import 'puzzle.dart';
import 'seeded_random.dart';
import 'shape_mask.dart';

/// Builds shaped boards full of long arrows.
///
/// Each new arrow is only accepted when the path in front of its head is
/// empty at the moment it is placed, so removing arrows in reverse order
/// always works: every board is solvable by construction (tests check it).
///
/// With [fill] on, the gaps are then filled: short arrows go into empty
/// spots, and arrow tails grow into leftover cells. A tail may only grow
/// into a cell that no *later* arrow needs as its way out, which keeps the
/// reverse-order solution valid.
abstract final class PuzzleGenerator {
  static const _dirs = Direction.values;

  static Puzzle generate({
    required ShapeMask mask,
    required int seed,
    required String shapeId,
    double coverage = .82,
    int minLength = 3,
    int maxLength = 12,
    int maxTries = 40000,
    int interlock = 3,
    int straightBias = 4,
    bool fill = false,
    Difficulty difficulty = Difficulty.normal,
  }) {
    final rnd = SeededRandom(seed);
    final rows = mask.rows, cols = mask.cols;
    final occ = List<int>.filled(rows * cols, -1);
    // How many placed arrows would have to pass over each cell to escape.
    final onRays = List<int>.filled(rows * cols, 0);
    // Highest arrow id whose way out crosses each cell (-1 = none).
    final rayOwner = List<int>.filled(rows * cols, -1);
    final inside = <int>[
      for (var i = 0; i < rows * cols; i++)
        if (mask.containsIndex(i)) i,
    ];
    final target = inside.length * coverage;
    final snakes = <Snake>[];
    var filled = 0;
    var tries = 0;

    bool inBounds(int r, int c) => r >= 0 && r < rows && c >= 0 && c < cols;

    while (filled < target && tries < maxTries && inside.isNotEmpty) {
      tries++;
      final headIdx = inside[rnd.nextInt(inside.length)];
      if (occ[headIdx] >= 0) continue;
      final hr = headIdx ~/ cols, hc = headIdx % cols;
      final dir = _dirs[rnd.nextInt(4)];

      // The way out must be empty right now.
      final ray = <int>{};
      var r = hr + dir.dRow, c = hc + dir.dCol;
      var blocked = false;
      while (inBounds(r, c)) {
        final i = r * cols + c;
        if (occ[i] >= 0) {
          blocked = true;
          break;
        }
        ray.add(i);
        r += dir.dRow;
        c += dir.dCol;
      }
      if (blocked) continue;

      // Grow the body backwards with a random walk that likes going straight.
      // Mostly short and medium arrows, with the odd very long one.
      final t = rnd.nextDouble();
      final want = minLength + (t * t * (maxLength - minLength + 1)).floor();
      final body = <int>[headIdx];
      final used = <int>{headIdx};
      var cur = headIdx;
      var last = dir.opposite;
      while (body.length < want) {
        final options = <(int, Direction)>[];
        final cr = cur ~/ cols, cc = cur % cols;
        for (final d in _dirs) {
          final nr = cr + d.dRow, nc = cc + d.dCol;
          if (!mask.contains(nr, nc)) continue;
          final ni = nr * cols + nc;
          if (occ[ni] >= 0 || ray.contains(ni) || used.contains(ni)) continue;
          // Lying across another arrow's way out creates the chains that
          // make a board interesting.
          final weight =
              (d == last ? straightBias : 1) * (onRays[ni] > 0 ? interlock : 1);
          for (var k = 0; k < weight; k++) {
            options.add((ni, d));
          }
        }
        if (options.isEmpty) break;
        final pick = options[rnd.nextInt(options.length)];
        body.add(pick.$1);
        used.add(pick.$1);
        cur = pick.$1;
        last = pick.$2;
      }
      if (body.length < minLength) continue;

      final id = snakes.length;
      for (final i in body) {
        occ[i] = id;
      }
      for (final i in ray) {
        onRays[i]++;
        rayOwner[i] = id;
      }
      filled += body.length;
      snakes.add(
        Snake(id, dir, [for (final i in body) Cell(i ~/ cols, i % cols)]),
      );
    }

    if (fill) {
      final bodies = [
        for (final s in snakes) [for (final c in s.cells) c.row * cols + c.col],
      ];
      final dirs = [for (final s in snakes) s.direction];
      _fill(
        mask: mask,
        rnd: rnd,
        maxLength: maxLength + 3,
        occ: occ,
        rayOwner: rayOwner,
        bodies: bodies,
        dirs: dirs,
      );
      snakes
        ..clear()
        ..addAll([
          for (var id = 0; id < bodies.length; id++)
            Snake(id, dirs[id], [
              for (final i in bodies[id]) Cell(i ~/ cols, i % cols),
            ]),
        ]);
    }

    return Puzzle(
      mask: mask,
      snakes: snakes,
      seed: seed,
      shapeId: shapeId,
      difficulty: difficulty,
    );
  }

  /// Fills leftover cells: first short new arrows wherever a way out is
  /// free, then by growing existing tails (only where it stays solvable).
  static void _fill({
    required ShapeMask mask,
    required SeededRandom rnd,
    required int maxLength,
    required List<int> occ,
    required List<int> rayOwner,
    required List<List<int>> bodies,
    required List<Direction> dirs,
  }) {
    final rows = mask.rows, cols = mask.cols;
    bool inBounds(int r, int c) => r >= 0 && r < rows && c >= 0 && c < cols;

    List<int> empties() {
      final list = <int>[
        for (var i = 0; i < rows * cols; i++)
          if (mask.containsIndex(i) && occ[i] < 0) i,
      ];
      // Deterministic shuffle.
      for (var i = list.length - 1; i > 0; i--) {
        final j = rnd.nextInt(i + 1);
        final t = list[i];
        list[i] = list[j];
        list[j] = t;
      }
      return list;
    }

    /// Highest id of an arrow whose way out crosses [cell] (-1 = none).
    int maxRayId(int cell, {int exclude = -1}) {
      final r = cell ~/ cols, c = cell % cols;
      var best = -1;
      for (var k = bodies.length - 1; k > best; k--) {
        if (k == exclude) continue;
        final h = bodies[k].first;
        final hr = h ~/ cols, hc = h % cols;
        final d = dirs[k];
        final ahead = d.dRow != 0
            ? hc == c && (r - hr) * d.dRow > 0
            : hr == r && (c - hc) * d.dCol > 0;
        if (ahead) best = k;
      }
      return best;
    }

    for (var round = 0; round < 4; round++) {
      // 1) New short arrows (2-4 cells) where a way out is free.
      for (final head in empties()) {
        if (occ[head] >= 0) continue;
        final hr = head ~/ cols, hc = head % cols;
        final order = [...Direction.values];
        for (var i = order.length - 1; i > 0; i--) {
          final j = rnd.nextInt(i + 1);
          final t = order[i];
          order[i] = order[j];
          order[j] = t;
        }
        for (final dir in order) {
          final ray = <int>{};
          var r = hr + dir.dRow, c = hc + dir.dCol;
          var blocked = false;
          while (inBounds(r, c)) {
            final i = r * cols + c;
            if (occ[i] >= 0) {
              blocked = true;
              break;
            }
            ray.add(i);
            r += dir.dRow;
            c += dir.dCol;
          }
          if (blocked) continue;
          final body = <int>[head];
          var cur = head;
          final want = 2 + rnd.nextInt(3);
          while (body.length < want) {
            final cr = cur ~/ cols, cc = cur % cols;
            final next = <int>[];
            for (final d in Direction.values) {
              final nr = cr + d.dRow, nc = cc + d.dCol;
              if (!mask.contains(nr, nc)) continue;
              final ni = nr * cols + nc;
              if (occ[ni] >= 0 || ray.contains(ni) || body.contains(ni)) {
                continue;
              }
              next.add(ni);
            }
            if (next.isEmpty) break;
            cur = next[rnd.nextInt(next.length)];
            body.add(cur);
          }
          if (body.length < 2) continue;
          final id = bodies.length;
          for (final i in body) {
            occ[i] = id;
          }
          for (final i in ray) {
            rayOwner[i] = id;
          }
          bodies.add(body);
          dirs.add(dir);
          break;
        }
      }

      // 2) Pockets: from each empty cell, search through neighbouring empty
      //    cells for one with a free way out, and lay a short arrow from
      //    there back to the pocket. New arrows leave first, so they may
      //    sit on older arrows' ways out.
      for (final start in empties()) {
        if (occ[start] >= 0) continue;
        final prev = <int, int>{start: -1};
        final queue = [start];
        int? head;
        Direction? headDir;
        for (var q = 0; q < queue.length && head == null; q++) {
          final cur = queue[q];
          // Path from cur back to the pocket.
          final path = <int>{};
          for (var k = cur; k >= 0; k = prev[k]!) {
            path.add(k);
          }
          if (path.length > maxLength) continue;
          final cr = cur ~/ cols, cc = cur % cols;
          for (final dir in Direction.values) {
            var r = cr + dir.dRow, c = cc + dir.dCol;
            var clear = true;
            while (inBounds(r, c)) {
              final i = r * cols + c;
              if (occ[i] >= 0 || path.contains(i)) {
                clear = false;
                break;
              }
              r += dir.dRow;
              c += dir.dCol;
            }
            if (clear) {
              head = cur;
              headDir = dir;
              break;
            }
          }
          if (head != null) break;
          for (final d in Direction.values) {
            final nr = cr + d.dRow, nc = cc + d.dCol;
            if (!mask.contains(nr, nc)) continue;
            final ni = nr * cols + nc;
            if (occ[ni] >= 0 || prev.containsKey(ni)) continue;
            prev[ni] = cur;
            queue.add(ni);
          }
        }
        if (head == null || headDir == null) continue;
        final body = <int>[];
        for (var k = head; k >= 0; k = prev[k]!) {
          body.add(k);
        }
        // A lone arrowhead gets one more cell when there is room.
        if (body.length == 1) {
          final ray = <int>{};
          var r = head ~/ cols + headDir.dRow, c = head % cols + headDir.dCol;
          while (inBounds(r, c)) {
            ray.add(r * cols + c);
            r += headDir.dRow;
            c += headDir.dCol;
          }
          final hr = head ~/ cols, hc = head % cols;
          for (final d in Direction.values) {
            final nr = hr + d.dRow, nc = hc + d.dCol;
            if (!mask.contains(nr, nc)) continue;
            final ni = nr * cols + nc;
            if (occ[ni] < 0 && !ray.contains(ni)) {
              body.add(ni);
              break;
            }
          }
        }
        final id = bodies.length;
        for (final i in body) {
          occ[i] = id;
        }
        var r = head ~/ cols + headDir.dRow, c = head % cols + headDir.dCol;
        while (inBounds(r, c)) {
          rayOwner[r * cols + c] = id;
          r += headDir.dRow;
          c += headDir.dCol;
        }
        bodies.add(body);
        dirs.add(headDir);
      }

      // 3) Heads step forward into their own empty way out, as long as no
      //    arrow that leaves earlier (higher id) needs that cell.
      for (var id = bodies.length - 1; id >= 0; id--) {
        final d = dirs[id];
        while (bodies[id].length < maxLength) {
          final h = bodies[id].first;
          final nr = h ~/ cols + d.dRow, nc = h % cols + d.dCol;
          if (!mask.contains(nr, nc)) break;
          final next = nr * cols + nc;
          if (occ[next] >= 0 || maxRayId(next, exclude: id) > id) break;
          bodies[id].insert(0, next);
          occ[next] = id;
        }
      }

      // 4) Detours: an arrow running past two empty neighbouring cells
      //    bends out through them (a-b becomes a-e1-e2-b). Allowed only
      //    where no arrow that leaves before it needs those cells.
      for (final e1 in empties()) {
        if (occ[e1] >= 0) continue;
        final r1 = e1 ~/ cols, c1 = e1 % cols;
        var done = false;
        for (final d in Direction.values) {
          if (done) break;
          final r2 = r1 + d.dRow, c2 = c1 + d.dCol;
          if (!mask.contains(r2, c2)) continue;
          final e2 = r2 * cols + c2;
          if (occ[e2] >= 0) continue;
          // Body cells beside the pair, on either side.
          for (final side in Direction.values) {
            if (side == d || side == d.opposite) continue;
            final ar = r1 + side.dRow, ac = c1 + side.dCol;
            final br = r2 + side.dRow, bc = c2 + side.dCol;
            if (!inBounds(ar, ac) || !inBounds(br, bc)) continue;
            final a = ar * cols + ac, b = br * cols + bc;
            final id = occ[a];
            if (id < 0 || occ[b] != id) continue;
            final body = bodies[id];
            if (body.length + 2 > maxLength) continue;
            final ia = body.indexOf(a), ib = body.indexOf(b);
            if ((ia - ib).abs() != 1) continue;
            if (maxRayId(e1) >= id || maxRayId(e2) >= id) continue;
            if (ia < ib) {
              body.insertAll(ib, [e1, e2]);
            } else {
              body.insertAll(ia, [e2, e1]);
            }
            occ[e1] = id;
            occ[e2] = id;
            done = true;
            break;
          }
        }
      }

      // 5) Grow tails into the cells that are still empty.
      var grew = true;
      while (grew) {
        grew = false;
        for (final cell in empties()) {
          if (occ[cell] >= 0) continue;
          final cr = cell ~/ cols, cc = cell % cols;
          for (final d in Direction.values) {
            final nr = cr + d.dRow, nc = cc + d.dCol;
            if (!inBounds(nr, nc)) continue;
            final id = occ[nr * cols + nc];
            if (id < 0 || bodies[id].last != nr * cols + nc) continue;
            if (bodies[id].length >= maxLength) continue;
            // No later arrow (and not this one) may need this cell.
            if (rayOwner[cell] >= id && maxRayId(cell) >= id) continue;
            bodies[id].add(cell);
            occ[cell] = id;
            grew = true;
            break;
          }
        }
      }
    }
  }
}
