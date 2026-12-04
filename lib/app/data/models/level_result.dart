import '../game/level_catalog.dart';
import '../game/puzzle.dart';
import '../game/shape_library.dart';
import '../services/player_stats_service.dart';

/// Which kind of puzzle is being played.
enum GameMode { campaign, daily, endless, zen, timed, weekly, event, photo }

/// Arguments for the game screen.
class GameArgs {
  const GameArgs.campaign(this.level)
    : mode = GameMode.campaign,
      date = null,
      index = 0,
      shapeId = null,
      challengeSeconds = null;
  const GameArgs.daily(DateTime this.date)
    : mode = GameMode.daily,
      level = 0,
      index = 0,
      shapeId = null,
      challengeSeconds = null;
  const GameArgs.endless(this.index)
    : mode = GameMode.endless,
      level = 0,
      date = null,
      shapeId = null,
      challengeSeconds = null;
  const GameArgs.zen(this.index)
    : mode = GameMode.zen,
      level = 0,
      date = null,
      shapeId = null,
      challengeSeconds = null;
  const GameArgs.timed(this.index)
    : mode = GameMode.timed,
      level = 0,
      date = null,
      shapeId = null,
      challengeSeconds = null;

  /// [week] is the ISO week index, [board] 0..4.
  const GameArgs.weekly(int week, int board)
    : mode = GameMode.weekly,
      level = week,
      index = board,
      date = null,
      shapeId = null,
      challengeSeconds = null;
  const GameArgs.event(String this.shapeId)
    : mode = GameMode.event,
      level = 0,
      index = 0,
      date = null,
      challengeSeconds = null;

  /// The player's photo [number], on a [cols]×[rows] board.
  const GameArgs.photo(int number, int cols, int rows)
    : mode = GameMode.photo,
      index = number,
      level = cols * 100 + rows,
      date = null,
      shapeId = null,
      challengeSeconds = null;

  const GameArgs._(
    this.mode,
    this.level,
    this.date,
    this.index,
    this.shapeId,
    this.challengeSeconds,
  );

  /// The same board as a friend's challenge: beat [seconds].
  GameArgs asChallenge(int seconds) =>
      GameArgs._(mode, level, date, index, shapeId, seconds);

  /// The same board as a normal game (no target time).
  GameArgs get plain => GameArgs._(mode, level, date, index, shapeId, null);

  /// Time to beat when this board is a friend's challenge.
  final int? challengeSeconds;
  bool get isChallenge => challengeSeconds != null;

  final GameMode mode;

  /// Campaign level, or the week for the Weekly Cup.
  final int level;
  final DateTime? date;

  /// Board number in endless, zen, timed and weekly modes.
  final int index;
  final String? shapeId;

  Puzzle get puzzle => switch (mode) {
    GameMode.campaign => LevelCatalog.level(level),
    GameMode.daily => LevelCatalog.daily(date!),
    GameMode.endless => LevelCatalog.endless(index),
    GameMode.zen => LevelCatalog.zen(index),
    GameMode.timed => LevelCatalog.timed(index),
    GameMode.weekly => LevelCatalog.weekly(level, index),
    GameMode.event => LevelCatalog.event(shapeId!),
    GameMode.photo => LevelCatalog.photo(index, level ~/ 100, level % 100),
  };

  /// Zen is the only mode without hearts.
  bool get hasHearts => mode != GameMode.zen;

  /// Shows a running clock.
  bool get showsClock =>
      isChallenge || mode == GameMode.timed || mode == GameMode.weekly;

  /// Campaign and event pictures go into the Shape Album.
  bool get collects =>
      !isChallenge && (mode == GameMode.campaign || mode == GameMode.event);

  /// The board after this one in the same mode.
  GameArgs? get next => isChallenge
      ? null
      : switch (mode) {
          GameMode.campaign =>
            level < LevelCatalog.totalLevels
                ? GameArgs.campaign(level + 1)
                : null,
          GameMode.endless => GameArgs.endless(index + 1),
          GameMode.zen => GameArgs.zen(index + 1),
          GameMode.timed => GameArgs.timed(index + 1),
          GameMode.weekly =>
            index + 1 < LevelCatalog.weeklyBoards
                ? GameArgs.weekly(level, index + 1)
                : null,
          GameMode.daily || GameMode.event || GameMode.photo => null,
        };

  ShapeDef get shape => ShapeLibrary.byId(puzzle.shapeId);
}

/// Summary of a finished puzzle, shown on the cleared screen.
class LevelResult {
  const LevelResult({
    required this.args,
    required this.stars,
    required this.taps,
    required this.crashes,
    required this.heartsLeft,
    required this.hintsUsed,
    required this.duration,
    required this.earnedHint,
    required this.firstClear,
    required this.streak,
    required this.arrows,
    required this.outcome,
    this.cupTotal,
    this.puzzle,
    this.clearOrder = const [],
    this.previousBestMs,
  });

  final GameArgs args;
  final int stars;
  final int taps;
  final int crashes;
  final int heartsLeft;
  final int hintsUsed;
  final Duration duration;
  final bool earnedHint;
  final bool firstClear;

  /// Daily streak after solving (daily mode only).
  final int streak;

  /// Number of arrows on the board.
  final int arrows;
  final BoardOutcome outcome;

  /// Weekly Cup total once all five boards are done.
  final Duration? cupTotal;

  /// The solved board and the order its arrows left in, for the replay
  /// video. Null for results that were not played (tests, screenshots).
  final Puzzle? puzzle;
  final List<int> clearOrder;

  /// Best time on this board before this run (ms), for the ghost race.
  final int? previousBestMs;

  /// Seconds faster (positive) or slower than the previous best.
  int? get ghostDelta => previousBestMs == null
      ? null
      : ((previousBestMs! - duration.inMilliseconds) / 1000).round();

  /// Friend's challenge: did this run beat the target time?
  bool get beatChallenge =>
      args.isChallenge && duration.inSeconds < args.challengeSeconds!;

  bool get canReplay => puzzle != null && clearOrder.isNotEmpty;

  bool get perfect => crashes == 0 && hintsUsed == 0;

  static int starsFor(int crashes) => switch (crashes) {
    0 => 3,
    1 => 2,
    _ => 1,
  };
}
