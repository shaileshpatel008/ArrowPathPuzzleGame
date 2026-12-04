import 'board_logic.dart';
import 'puzzle.dart';
import 'puzzle_generator.dart';
import 'seeded_random.dart';
import 'shape_library.dart';
import 'shape_mask.dart';

/// A group of levels that ramps board size and arrow length together.
class Chapter {
  const Chapter({
    required this.number,
    required this.firstLevel,
    required this.lastLevel,
    required this.sizeFrom,
    required this.sizeTo,
    required this.lengthFrom,
    required this.lengthTo,
  });

  final int number;
  final int firstLevel;
  final int lastLevel;
  final int sizeFrom;
  final int sizeTo;
  final int lengthFrom;
  final int lengthTo;

  String get titleKey => 'ch${number}_title';
  String get subtitleKey => 'ch${number}_sub';

  int get levelCount => lastLevel - firstLevel + 1;
  bool contains(int level) => level >= firstLevel && level <= lastLevel;

  double progressOf(int level) =>
      levelCount <= 1 ? 0 : (level - firstLevel) / (levelCount - 1);
}

/// How a board should be generated.
class BoardRecipe {
  BoardRecipe({
    required this.shape,
    required this.size,
    required this.seed,
    this.difficulty = Difficulty.normal,
    int? rows,
    int? cols,
    double? coverage,
    this.minLength = 3,
    this.maxLength = 8,
    this.minDepth = 2,
    this.ice = 0,
    this.locks = 0,
    this.bombs = 0,
  }) : rows = rows ?? size,
       cols = cols ?? size,
       coverage = coverage ?? LevelCatalog.coverageFor(difficulty);

  final ShapeDef shape;
  final int size;
  final int rows;
  final int cols;
  final int seed;
  final Difficulty difficulty;
  final double coverage;
  final int minLength;
  final int maxLength;

  /// Boards that clear in fewer rounds are regenerated with the next seed.
  final int minDepth;

  /// How many special arrows to add: ice, lock-and-key pairs and bombs.
  final int ice;
  final int locks;
  final int bombs;

  /// A plain rectangle filling the screen (Daily, Weekly Cup).
  bool get isRectangle => shape.id == ShapeLibrary.board.id;
}

/// Every board in the game, generated on demand and cached. Generation is
/// deterministic, so every player gets the same boards on every version.
abstract final class LevelCatalog {
  static const chapters = <Chapter>[
    Chapter(
      number: 1,
      firstLevel: 1,
      lastLevel: 10,
      sizeFrom: 7,
      sizeTo: 10,
      lengthFrom: 3,
      lengthTo: 5,
    ),
    Chapter(
      number: 2,
      firstLevel: 11,
      lastLevel: 20,
      sizeFrom: 10,
      sizeTo: 12,
      lengthFrom: 5,
      lengthTo: 6,
    ),
    Chapter(
      number: 3,
      firstLevel: 21,
      lastLevel: 35,
      sizeFrom: 12,
      sizeTo: 13,
      lengthFrom: 6,
      lengthTo: 7,
    ),
    Chapter(
      number: 4,
      firstLevel: 36,
      lastLevel: 55,
      sizeFrom: 13,
      sizeTo: 15,
      lengthFrom: 7,
      lengthTo: 8,
    ),
    Chapter(
      number: 5,
      firstLevel: 56,
      lastLevel: 80,
      sizeFrom: 15,
      sizeTo: 17,
      lengthFrom: 8,
      lengthTo: 9,
    ),
    Chapter(
      number: 6,
      firstLevel: 81,
      lastLevel: 110,
      sizeFrom: 17,
      sizeTo: 19,
      lengthFrom: 9,
      lengthTo: 10,
    ),
    Chapter(
      number: 7,
      firstLevel: 111,
      lastLevel: 150,
      sizeFrom: 19,
      sizeTo: 22,
      lengthFrom: 10,
      lengthTo: 12,
    ),
    Chapter(
      number: 8,
      firstLevel: 151,
      lastLevel: 200,
      sizeFrom: 22,
      sizeTo: 24,
      lengthFrom: 12,
      lengthTo: 14,
    ),
  ];

  static int get totalLevels => chapters.last.lastLevel;

  /// First campaign levels with ice arrows, locks and bombs.
  static const iceFrom = 25;
  static const locksFrom = 45;
  static const bombsFrom = 70;

  static const weeklyBoards = 5;

  /// Daily board: a full-screen portrait rectangle (columns × rows).
  static const dailyCols = 18;
  static const dailyRows = 26;

  // ----- Difficulty tiers ----------------------------------------------------

  /// Levels 1-20 easy, 21-60 normal, 61-140 hard, then expert.
  static Difficulty tierFor(int level) => level <= 20
      ? Difficulty.easy
      : level <= 60
      ? Difficulty.normal
      : level <= 140
      ? Difficulty.hard
      : Difficulty.expert;

  static double coverageFor(Difficulty d) => switch (d) {
    Difficulty.easy => .72,
    Difficulty.normal => .84,
    Difficulty.hard => .93,
    Difficulty.expert => .97,
  };

  /// How much arrows prefer going straight (lower = wigglier).
  static int straightBiasFor(Difficulty d) => switch (d) {
    Difficulty.easy => 4,
    Difficulty.normal => 3,
    Difficulty.hard => 2,
    Difficulty.expert => 1,
  };

  /// Hard and expert boards are filled edge to edge.
  static bool fillsFor(Difficulty d) => d.index >= Difficulty.hard.index;

  static final _cache = <String, Puzzle>{};

  static Chapter chapterOf(int level) => chapters.firstWhere(
    (c) => c.contains(level),
    orElse: () => chapters.last,
  );

  // ----- Campaign ------------------------------------------------------------

  /// Campaign levels walk through the classic shapes in order, then come
  /// back to them on bigger boards.
  static ShapeDef shapeFor(int level) =>
      ShapeLibrary.classic[(level - 1) % ShapeLibrary.classic.length];

  static int sizeFor(int level) {
    final ch = chapterOf(level);
    return (ch.sizeFrom + (ch.sizeTo - ch.sizeFrom) * ch.progressOf(level))
        .round();
  }

  static BoardRecipe recipeFor(int level) {
    final ch = chapterOf(level);
    final t = ch.progressOf(level);
    final overall = (level - 1) / (totalLevels - 1);
    final tier = tierFor(level);
    return BoardRecipe(
      shape: shapeFor(level),
      size: sizeFor(level),
      seed: SeededRandom.hash(level * 7919 + 104729),
      difficulty: tier,
      // Levels 1-10 are quick wins: a light board of a few longer arrows.
      coverage: level <= 3
          ? .5
          : level <= 10
          ? .58
          : (coverageFor(tier) + .04 * overall).clamp(0, .98),
      minLength: level <= 3 ? 2 : 3,
      // Hard tiers get many medium arrows rather than a few huge ones.
      maxLength: level <= 3
          ? 4
          : (ch.lengthFrom + (ch.lengthTo - ch.lengthFrom) * t).round().clamp(
              3,
              tier.index >= Difficulty.hard.index ? 9 : 14,
            ),
      minDepth: level <= 3 ? 1 : (level < 20 ? 2 : 3),
      ice: level < iceFrom ? 0 : (1 + (level - iceFrom) ~/ 40).clamp(1, 4),
      locks: level < locksFrom ? 0 : (level >= 120 ? 2 : 1),
      bombs: level < bombsFrom ? 0 : (level >= 150 ? 2 : 1),
    );
  }

  static Puzzle level(int level) =>
      _cached('L$level', () => recipeFor(level.clamp(1, totalLevels)));

  // ----- Other modes ---------------------------------------------------------

  static int _dateKey(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

  static ShapeDef _pickShape(int seed) =>
      ShapeLibrary.classic[SeededRandom(seed)
          .nextInt(ShapeLibrary.classic.length)];

  /// The daily puzzle for a date, identical for every player.
  static Puzzle daily(DateTime date) {
    final key = _dateKey(date);
    final seed = SeededRandom.hash(key * 31 + 0xA11CE);
    return _cached(
      'D$key',
      () => BoardRecipe(
        shape: ShapeLibrary.board,
        size: dailyRows,
        rows: dailyRows,
        cols: dailyCols,
        seed: seed,
        difficulty: Difficulty.expert,
        minDepth: 3,
        ice: 3,
        locks: 2,
        bombs: 1,
      ),
    );
  }

  /// Endless mode: boards slowly grow as the run gets longer.
  static Puzzle endless(int index) {
    final seed = SeededRandom.hash(index * 2654435 + 0xE0D1E55);
    return _cached(
      'E$index',
      () => BoardRecipe(
        shape: _pickShape(seed),
        size: 10 + (index ~/ 3).clamp(0, 10),
        seed: seed,
        difficulty: index < 6
            ? Difficulty.normal
            : (index < 15 ? Difficulty.hard : Difficulty.expert),
        maxLength: 6 + (index ~/ 4).clamp(0, 6),
        ice: index < 4 ? 0 : 2,
        locks: index < 8 ? 0 : 1,
        bombs: index < 12 ? 0 : 1,
      ),
    );
  }

  /// Zen mode: relaxed mid-size boards, no hearts.
  static Puzzle zen(int index) {
    final seed = SeededRandom.hash(index * 40503 + 0x2E7);
    return _cached(
      'Z$index',
      () => BoardRecipe(
        shape: _pickShape(seed),
        size: 12 + SeededRandom(seed ^ 0x55).nextInt(5),
        seed: seed,
        ice: 2,
        bombs: 1,
      ),
    );
  }

  /// Timed mode: compact boards against the clock.
  static Puzzle timed(int index) {
    final seed = SeededRandom.hash(index * 92821 + 0x71AED);
    return _cached(
      'T$index',
      () => BoardRecipe(
        shape: _pickShape(seed),
        size: 11 + (index ~/ 5).clamp(0, 3),
        seed: seed,
        difficulty: index < 10 ? Difficulty.normal : Difficulty.hard,
        maxLength: 7,
        ice: index < 5 ? 0 : 1,
      ),
    );
  }

  /// Seconds allowed for a timed board.
  static int timeLimitFor(Puzzle p) {
    final s = p.snakes.length * 3 + 10;
    return s < 40 ? 40 : s;
  }

  /// The five Weekly Cup boards, identical for every player that week.
  static Puzzle weekly(int weekIndex, int board) {
    final seed = SeededRandom.hash(weekIndex * 7307 + board * 131 + 0xC0FFEE);
    return _cached('W$weekIndex.$board', () {
      const sizes = [(11, 15), (12, 17), (13, 18), (14, 20), (16, 22)];
      final (cols, rows) = sizes[board.clamp(0, sizes.length - 1)];
      return BoardRecipe(
        shape: ShapeLibrary.board,
        size: rows,
        rows: rows,
        cols: cols,
        seed: seed,
        difficulty: board < 2 ? Difficulty.hard : Difficulty.expert,
        maxLength: 6 + board ~/ 2,
        ice: 1 + board ~/ 2,
        locks: board == 0 ? 0 : 1,
        bombs: board < 2 ? 0 : 1,
      );
    });
  }

  /// A Photo Puzzle board: a full rectangle the shape of the photo.
  static Puzzle photo(int number, int cols, int rows) {
    final seed = SeededRandom.hash(number * 7919 + cols * 131 + rows + 0xF070);
    return _cached(
      'P$number-$cols-$rows',
      () => BoardRecipe(
        shape: ShapeLibrary.board,
        size: rows,
        rows: rows,
        cols: cols,
        seed: seed,
        ice: number < 3 ? 0 : 1,
      ),
    );
  }

  /// A seasonal event picture.
  static Puzzle event(String shapeId) {
    final shape = ShapeLibrary.byId(shapeId);
    final seed = SeededRandom.hash(
      shapeId.codeUnits.fold(7, (h, c) => h * 31 + c),
    );
    return _cached(
      'S$shapeId',
      () => BoardRecipe(
        shape: shape,
        size: 16,
        seed: seed,
        difficulty: Difficulty.hard,
        maxLength: 10,
      ),
    );
  }

  // ----- Generation ----------------------------------------------------------

  static Puzzle _cached(String key, BoardRecipe Function() recipe) {
    final hit = _cache[key];
    if (hit != null) return hit;
    if (_cache.length > 48) _cache.remove(_cache.keys.first);
    return _cache[key] = build(recipe());
  }

  /// Builds a board for [r]: the most layered of a few candidates.
  static Puzzle build(BoardRecipe r) {
    final mask = r.isRectangle
        ? ShapeMask.build(r.rows, r.cols, (_, _) => true)
        : r.shape.mask(r.size);
    Puzzle? best;
    var bestScore = -1;
    for (var attempt = 0; attempt < 8; attempt++) {
      final p = PuzzleGenerator.generate(
        mask: mask,
        seed: SeededRandom.hash(r.seed + attempt * 977),
        shapeId: r.shape.id,
        coverage: r.coverage,
        minLength: r.minLength,
        maxLength: r.maxLength,
        straightBias: straightBiasFor(r.difficulty),
        fill: fillsFor(r.difficulty),
        difficulty: r.difficulty,
      );
      final depth = BoardLogic.solveDepth(p);
      if (depth < 0 || p.snakes.length < 3) continue;
      // Intro levels want the gentlest candidate, later ones the deepest;
      // filled boards the fullest one that is deep enough.
      final score = r.minDepth <= 1
          ? (100 - depth) * 1000 + p.snakes.length
          : fillsFor(r.difficulty)
          ? (depth >= r.minDepth ? 1000000 : 0) + p.arrowCells * 100 + depth
          : depth * 1000 + p.snakes.length;
      if (score > bestScore) {
        best = p;
        bestScore = score;
      }
      if (attempt >= 3 && depth >= r.minDepth && best != null) break;
    }
    final board =
        best ??
        PuzzleGenerator.generate(
          mask: mask,
          seed: r.seed,
          shapeId: r.shape.id,
          difficulty: r.difficulty,
        );
    return decorate(board, r);
  }

  /// Turns a few arrows into ice, lock-and-key pairs and bombs, always the
  /// same ones for the same board. Every arrow gets at most one role.
  static Puzzle decorate(Puzzle p, BoardRecipe r) {
    if (r.ice + r.locks + r.bombs == 0 || p.snakes.length < 8) return p;
    final rnd = SeededRandom(SeededRandom.hash(r.seed ^ 0x5EC1A1));
    final n = p.snakes.length;
    final taken = <int>{};
    final ids = [for (var i = 0; i < n; i++) i];
    for (var i = n - 1; i > 0; i--) {
      final j = rnd.nextInt(i + 1);
      final t = ids[i];
      ids[i] = ids[j];
      ids[j] = t;
    }

    // Bombs: a tail touching 2-5 other arrows makes a satisfying blast.
    final bombs = <int>{};
    for (final id in ids) {
      if (bombs.length >= r.bombs) break;
      if (p.snakes[id].length < 3) continue;
      final hit = BoardLogic.blast(p, id, ids).length;
      if (hit < 2 || hit > 5) continue;
      bombs.add(id);
      taken.add(id);
    }

    // Locks: the key must leave first in the built-in solution, so it gets
    // a higher id than the arrow it locks. Prefer some distance between.
    final locks = <int, int>{};
    for (final x in ids) {
      if (locks.length >= r.locks) break;
      if (taken.contains(x) || x > n * .6 || p.snakes[x].length < 3) continue;
      final keys = [
        for (final k in ids)
          if (k > x + n ~/ 6 && !taken.contains(k) && p.snakes[k].length >= 3)
            k,
      ];
      if (keys.isEmpty) continue;
      final k = keys.first;
      locks[x] = k;
      taken
        ..add(x)
        ..add(k);
    }

    final frozen = <int>{};
    for (final id in ids) {
      if (frozen.length >= r.ice) break;
      if (taken.contains(id) || p.snakes[id].length < 2) continue;
      frozen.add(id);
      taken.add(id);
    }
    return p.withSpecials(frozen: frozen, locks: locks, bombs: bombs);
  }
}
