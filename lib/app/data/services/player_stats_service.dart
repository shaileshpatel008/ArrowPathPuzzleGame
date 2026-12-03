import 'dart:async';
import 'dart:convert';

import 'package:get/get.dart';

import '../../core/constants/storage_keys.dart';
import '../../core/utils/day.dart';
import '../game/level_catalog.dart';
import '../game/shape_library.dart';
import '../models/achievement.dart';
import '../models/player_stats.dart';
import 'play_games_service.dart';
import 'progress_service.dart';
import 'storage_service.dart';
import 'analytics_service.dart';

/// What a finished board changed, for the cleared screen.
class BoardOutcome {
  const BoardOutcome({
    required this.newPicture,
    required this.albumCount,
    required this.unlocked,
  });

  /// True when the shape was added to the album just now.
  final bool newPicture;
  final int albumCount;

  /// Achievements earned by this board.
  final List<AchievementDef> unlocked;
}

/// The Shape Album, brain stats, mode records and achievements.
class PlayerStatsService extends GetxService {
  PlayerStatsService(this._storage, this._progress);

  final StorageService _storage;
  final ProgressService _progress;

  final data = PlayerStats().obs;

  PlayerStats get s => data.value;

  PlayerStatsService init() {
    final raw = _storage.readString(StorageKeys.player);
    data.value = PlayerStats.decode(raw);
    if (raw == null) _migrateFromV1();
    s.prune(thisWeek);
    return this;
  }

  /// First launch after updating from v1: give players the pictures for the
  /// levels they already cleared, so their album is not empty.
  void _migrateFromV1() {
    final cleared = _progress.highestCleared.value;
    if (cleared <= 0) return;
    for (var l = 1; l <= cleared; l++) {
      s.album.add(LevelCatalog.shapeFor(l).id);
    }
    s.boards = cleared;
    checkAchievements(save: false);
    unawaited(_storage.write(StorageKeys.player, s.encode()));
  }

  int get thisWeek => Day.weekIndex(DateTime.now());

  Future<void> _save() async {
    data.refresh();
    await _storage.write(StorageKeys.player, s.encode());
  }

  PlayGamesService? get _games => Get.isRegistered<PlayGamesService>()
      ? Get.find<PlayGamesService>()
      : null;

  // ----- Album ---------------------------------------------------------------

  int get albumTotal => ShapeLibrary.all.length;
  int get albumCount => s.album.length;
  bool isCollected(String shapeId) => s.album.contains(shapeId);

  /// The next campaign shape not in the album yet.
  ShapeDef? get nextClassicShape {
    for (final sh in ShapeLibrary.classic) {
      if (!isCollected(sh.id)) return sh;
    }
    return null;
  }

  /// Campaign level that first awards [shapeId].
  int levelFor(String shapeId) =>
      ShapeLibrary.classic.indexWhere((e) => e.id == shapeId) + 1;

  // ----- Taps and boards -----------------------------------------------------

  /// A tap that tried to move an arrow (aim previews do not count).
  void recordTap({required bool safe}) {
    s.totalTaps++;
    final w = s.week(thisWeek)..taps += 1;
    if (safe) {
      s.totalSafe++;
      w.safeTaps++;
      s.focusRun++;
      if (s.focusRun > s.focusBest) s.focusBest = s.focusRun;
    } else {
      s.focusRun = 0;
    }
  }

  /// Time spent on a board that was not finished (lost or left).
  Future<void> recordAbandoned(Duration played) async {
    s.week(thisWeek).playMs += played.inMilliseconds;
    await _save();
  }

  Future<BoardOutcome> recordBoard({
    required String shapeId,
    required int size,
    required int arrows,
    required Duration played,
    bool collect = true,
  }) async {
    s.week(thisWeek)
      ..playMs += played.inMilliseconds
      ..arrows += arrows
      ..boards += 1;
    s.boards++;
    if (size >= 20) s.bigBoards++;
    final fresh = collect && s.album.add(shapeId);
    final unlocked = checkAchievements(save: false);
    await _save();
    return BoardOutcome(
      newPicture: fresh,
      albumCount: albumCount,
      unlocked: unlocked,
    );
  }

  // ----- Modes ---------------------------------------------------------------

  Future<void> onEndlessWin() async {
    s.endlessNext++;
    s.endlessRun++;
    if (s.endlessRun > s.endlessBest) {
      s.endlessBest = s.endlessRun;
      unawaited(_games?.submitEndless(s.endlessBest));
    }
    await _save();
  }

  Future<void> onEndlessLost() async {
    s.endlessRun = 0;
    s.endlessNext++;
    await _save();
  }

  Future<void> onZenWin() async {
    s.zenNext++;
    s.zenCleared++;
    await _save();
  }

  Future<void> onTimedWin(Duration t) async {
    s.timedNext++;
    s.timedWins++;
    final ms = t.inMilliseconds;
    if (s.timedBestMs == 0 || ms < s.timedBestMs) s.timedBestMs = ms;
    await _save();
  }

  Future<void> onTimedLost() async {
    s.timedNext++;
    await _save();
  }

  // ----- Weekly Cup ----------------------------------------------------------

  CupRun get cup => s.cupFor(thisWeek);

  /// Records one cup board and returns the finished total once all five
  /// boards are done (null while the run continues).
  Future<int?> onCupBoard(Duration t, {required int crashes}) async {
    final run = cup;
    run
      ..ms += t.inMilliseconds + crashes * 5000
      ..board += 1;
    int? total;
    if (run.board >= LevelCatalog.weeklyBoards) {
      total = run.ms;
      if (run.bestMs == 0 || total < run.bestMs) run.bestMs = total;
      unawaited(_games?.submitCup(run.bestMs));
    }
    await _save();
    return total;
  }

  /// Starts the five boards again (keeps the best time).
  Future<void> restartCup() async {
    cup
      ..board = 0
      ..ms = 0;
    await _save();
  }

  // ----- Brain stats ---------------------------------------------------------

  WeekStats get weekNow => s.week(thisWeek);
  WeekStats get weekBefore => s.week(thisWeek - 1);

  double? get planning => weekNow.planning ?? _overallPlanning;

  double? get _overallPlanning =>
      s.totalTaps < 5 ? null : s.totalSafe / s.totalTaps;

  // ----- Achievements --------------------------------------------------------

  int progressOf(AchievementDef a) => switch (a.id) {
    'first_picture' => albumCount,
    'flawless_10' => _progress.perfectClears.value,
    'week_streak' => _progress.streakState.value.best,
    'zen_master' => s.zenCleared,
    'speedster' => s.timedWins,
    'collector' => albumCount,
    'century' => _progress.highestCleared.value,
    'big_board' => s.bigBoards,
    _ => 0,
  };

  bool isUnlocked(AchievementDef a) => s.achievements.contains(a.id);

  /// Unlocks every achievement whose goal is met; returns the new ones.
  List<AchievementDef> checkAchievements({bool save = true}) {
    final fresh = <AchievementDef>[];
    for (final a in Achievements.all) {
      if (!isUnlocked(a) && progressOf(a) >= a.target) {
        s.achievements.add(a.id);
        fresh.add(a);
        unawaited(
          AnalyticsService.maybe?.event('unlock_achievement', {
            'achievement_id': a.id,
          }),
        );
        unawaited(_games?.unlock(a.id));
      }
    }
    if (fresh.isNotEmpty && save) unawaited(_save());
    return fresh;
  }

  /// Sends what was earned offline to Play Games after signing in.
  Future<void> syncToGames() async {
    final g = _games;
    if (g == null || !g.signedIn.value) return;
    checkAchievements();
    for (final id in s.achievements) {
      await g.unlock(id);
    }
    if (s.endlessBest > 0) await g.submitEndless(s.endlessBest);
    if (cup.bestMs > 0) await g.submitCup(cup.bestMs);
  }

  // ----- Cloud backup --------------------------------------------------------

  /// Everything worth backing up, as JSON.
  String exportBackup() => jsonEncode({
    'v': 2,
    'player': s.encode(),
    'highest': _progress.highestCleared.value,
    'stars': _progress.stars.map((k, v) => MapEntry('$k', v)),
    'daily': _progress.dailySolved.toList(),
  });

  /// Merges a backup into local progress, keeping the best of both.
  Future<bool> importBackup(String raw) async {
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final other = PlayerStats.decode(j['player'] as String?);
      s.album.addAll(other.album);
      s.achievements.addAll(other.achievements);
      s
        ..totalTaps = _max(s.totalTaps, other.totalTaps)
        ..totalSafe = _max(s.totalSafe, other.totalSafe)
        ..focusBest = _max(s.focusBest, other.focusBest)
        ..boards = _max(s.boards, other.boards)
        ..bigBoards = _max(s.bigBoards, other.bigBoards)
        ..endlessBest = _max(s.endlessBest, other.endlessBest)
        ..endlessNext = _max(s.endlessNext, other.endlessNext)
        ..zenCleared = _max(s.zenCleared, other.zenCleared)
        ..zenNext = _max(s.zenNext, other.zenNext)
        ..timedWins = _max(s.timedWins, other.timedWins)
        ..timedNext = _max(s.timedNext, other.timedNext);
      await _save();
      final stars = (j['stars'] as Map? ?? const {}).map(
        (k, v) => MapEntry(int.parse('$k'), (v as num).toInt()),
      );
      await _progress.mergeBackup(
        highest: (j['highest'] as num?)?.toInt() ?? 0,
        stars: stars,
        daily: (j['daily'] as List? ?? const []).map((e) => '$e').toList(),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  static int _max(int a, int b) => a > b ? a : b;

  Future<void> resetAll() async {
    data.value = PlayerStats();
    await _storage.remove(StorageKeys.player);
    data.refresh();
  }
}
