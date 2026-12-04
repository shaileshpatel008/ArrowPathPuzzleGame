import 'direction.dart';
import 'shape_mask.dart';

/// A cell position on the board.
class Cell {
  const Cell(this.row, this.col);

  final int row;
  final int col;

  Cell step(Direction d) => Cell(row + d.dRow, col + d.dCol);

  @override
  bool operator ==(Object other) =>
      other is Cell && other.row == row && other.col == col;

  @override
  int get hashCode => row * 1031 + col;

  @override
  String toString() => '($row,$col)';
}

/// A long, bendy arrow. [cells] are listed head first: the head points in
/// [direction] and the body trails behind it along the path.
///
/// When tapped, the whole arrow slides forward along its own path and out of
/// the board, so only the cells in front of the head matter.
class Snake {
  const Snake(this.id, this.direction, this.cells)
    : assert(cells.length > 0, 'a snake needs at least one cell');

  final int id;
  final Direction direction;
  final List<Cell> cells;

  Cell get head => cells.first;
  int get length => cells.length;

  @override
  String toString() =>
      '${direction.code}${cells.map((c) => '${c.row}.${c.col}').join(' ')}';
}

/// How hard a board looks and plays. Harder tiers pack the board fuller,
/// with wigglier arrows drawn in thinner lines.
enum Difficulty {
  easy,
  normal,
  hard,
  expert;

  String get nameKey => 'diff_$name';
}

/// A complete puzzle: a shaped board covered by long arrows.
class Puzzle {
  const Puzzle({
    required this.mask,
    required this.snakes,
    required this.seed,
    required this.shapeId,
    this.difficulty = Difficulty.normal,
    this.frozen = const {},
    this.locks = const {},
    this.bombs = const {},
  });

  final ShapeMask mask;
  final List<Snake> snakes;
  final int seed;

  /// Id of the picture the board is shaped like (see `ShapeLibrary`).
  final String shapeId;

  final Difficulty difficulty;

  /// Ice arrows: the first clear tap only cracks the ice, the second one
  /// sends the arrow out.
  final Set<int> frozen;

  /// Locked arrow id → key arrow id. A locked arrow can't move while its
  /// key is still on the board. Keys always have a higher id than the
  /// arrow they open (they leave first in the built-in solution), so
  /// boards stay solvable.
  final Map<int, int> locks;

  /// Bomb arrows: when one leaves, arrows touching its tail go too.
  final Set<int> bombs;

  /// Arrow ids that are keys.
  Set<int> get keys => locks.values.toSet();

  bool get hasSpecials =>
      frozen.isNotEmpty || locks.isNotEmpty || bombs.isNotEmpty;

  /// True while [id] is locked (its key is in [alive]).
  bool isLocked(int id, Set<int> alive) {
    final key = locks[id];
    return key != null && alive.contains(key);
  }

  Puzzle withSpecials({
    Set<int> frozen = const {},
    Map<int, int> locks = const {},
    Set<int> bombs = const {},
  }) => Puzzle(
    mask: mask,
    snakes: snakes,
    seed: seed,
    shapeId: shapeId,
    difficulty: difficulty,
    frozen: frozen,
    locks: locks,
    bombs: bombs,
  );

  /// "16×22" (columns × rows).
  String get dims => '$cols×$rows';

  int get rows => mask.rows;
  int get cols => mask.cols;

  /// Largest side, used for "14×14" labels and difficulty.
  int get size => rows > cols ? rows : cols;

  int get arrowCells => snakes.fold(0, (sum, s) => sum + s.length);

  bool inBounds(Cell c) =>
      c.row >= 0 && c.row < rows && c.col >= 0 && c.col < cols;
}
