import 'board_logic.dart';
import 'puzzle.dart';
import 'puzzle_generator.dart';
import 'seeded_random.dart';
import 'shape_library.dart';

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
  const BoardRecipe({
    required this.shape,
    required this.size,
    required this.seed,
    this.coverage = .84,
    this.minLength = 3,
    this.maxLength = 8,
    this.minDepth = 2,
  });

  final ShapeDef shape;
  final int size;
  final int seed;
  final double coverage;
  final int minLength;
  final int maxLength;

  /// Boards that clear in fewer rounds are regenerated with the next seed.
  final int minDepth;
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

  static const dailySize = 14;
  static const weeklyBoards = 5;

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
    return BoardRecipe(
      shape: shapeFor(level),
      size: sizeFor(level),
      seed: SeededRandom.hash(level * 7919 + 104729),
      coverage: level <= 3 ? .62 : .74 + .14 * overall,
      minLength: level <= 3 ? 2 : 3,
      maxLength: level <= 3
          ? 3
          : (ch.lengthFrom + (ch.lengthTo - ch.lengthFrom) * t).round(),
      minDepth: level <= 3 ? 1 : (level < 20 ? 2 : 3),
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
        shape: _pickShape(seed),
        size: dailySize,
        seed: seed,
        coverage: .86,
        maxLength: 9,
        minDepth: 3,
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
        maxLength: 6 + (index ~/ 4).clamp(0, 6),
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
        coverage: .8,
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
        maxLength: 7,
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
    return _cached(
      'W$weekIndex.$board',
      () => BoardRecipe(
        shape: _pickShape(seed),
        size: 10 + board * 2,
        seed: seed,
        maxLength: 6 + board,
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
      () => BoardRecipe(shape: shape, size: 16, seed: seed, maxLength: 10),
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
    final mask = r.shape.mask(r.size);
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
      );
      final depth = BoardLogic.solveDepth(p);
      if (depth < 0 || p.snakes.length < 3) continue;
      // Intro levels want the gentlest candidate, later ones the deepest.
      final score = r.minDepth <= 1
          ? (100 - depth) * 1000 + p.snakes.length
          : depth * 1000 + p.snakes.length;
      if (score > bestScore) {
        best = p;
        bestScore = score;
      }
      if (attempt >= 3 && depth >= r.minDepth && best != null) break;
    }
    return best ??
        PuzzleGenerator.generate(mask: mask, seed: r.seed, shapeId: r.shape.id);
  }
}
