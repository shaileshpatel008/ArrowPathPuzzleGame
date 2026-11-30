import 'direction.dart';
import 'puzzle.dart';
import 'seeded_random.dart';
import 'shape_mask.dart';

/// Builds shaped boards full of long arrows.
///
/// Each new arrow is only accepted when the path in front of its head is
/// empty at the moment it is placed. Arrows placed later never sit on an
/// earlier arrow's body, so removing them in reverse order always works:
/// every board is solvable by construction (and tests double-check it).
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
  }) {
    final rnd = SeededRandom(seed);
    final rows = mask.rows, cols = mask.cols;
    final occ = List<int>.filled(rows * cols, -1);
    // How many placed arrows would have to pass over each cell to escape.
    final onRays = List<int>.filled(rows * cols, 0);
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
          final weight = (d == last ? 4 : 1) * (onRays[ni] > 0 ? interlock : 1);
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
      }
      filled += body.length;
      snakes.add(
        Snake(id, dir, [for (final i in body) Cell(i ~/ cols, i % cols)]),
      );
    }

    return Puzzle(mask: mask, snakes: snakes, seed: seed, shapeId: shapeId);
  }
}
