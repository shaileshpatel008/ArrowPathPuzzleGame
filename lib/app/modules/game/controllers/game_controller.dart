import 'dart:async';

import 'package:get/get.dart';

import '../../../config/app_config.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/game/board_logic.dart';
import '../../../data/game/level_catalog.dart';
import '../../../data/game/puzzle.dart';
import '../../../data/game/shape_library.dart';
import '../../../data/models/level_result.dart';
import '../../../data/services/ads_service.dart';
import '../../../data/services/audio_service.dart';
import '../../../data/services/player_stats_service.dart';
import '../../../data/services/progress_service.dart';
import '../../../data/services/settings_service.dart';
import '../../../data/services/storage_service.dart';
import '../../../data/services/ghost_service.dart';
import '../../../data/models/challenge.dart';
import '../../../core/constants/storage_keys.dart';
import '../../../data/services/wallet_service.dart';
import '../../../routes/app_routes.dart';
import '../models/board_fx.dart';
import '../views/game_sheets.dart';
import '../../../data/services/analytics_service.dart';
import '../../../data/services/reminder_service.dart';

class GameController extends GetxController {
  final ProgressService progress = Get.find();
  final WalletService wallet = Get.find();
  final SettingsService settings = Get.find();
  final PlayerStatsService stats = Get.find();
  final AudioService _audio = Get.find();
  final AdsService ads = Get.find();

  late final GameArgs args;
  late final Puzzle puzzle;
  late final Map<int, Snake> byId;
  late final ShapeDef shape;

  final remaining = <int>{}.obs;
  final hearts = AppConfig.heartsPerLevel.obs;

  /// Aim mode: the first tap on an arrow previews its way out.
  final aim = false.obs;
  final aimedId = RxnInt();
  final aimRay = <Cell>[].obs;
  final aimBlocked = false.obs;
  final hintId = RxnInt();
  final flashIds = <int>{}.obs;
  final status = GameStatus.playing.obs;
  final elapsed = Duration.zero.obs;

  /// Bumped by the Zoom button; the board decides the next zoom level.
  final zoomRequests = 0.obs;

  /// Set by the board while it is zoomed in.
  final zoomed = false.obs;
  late final Rx<GameMessage> message;

  final _fx = StreamController<BoardFx>.broadcast();
  Stream<BoardFx> get fx => _fx.stream;

  /// Arrow ids in the order they left (the replay video uses it).
  final _history = <int>[];

  /// Undo stack: each move is an exit (the arrow plus any bomb blast) or
  /// an ice crack.
  final _moves = <({bool crack, List<int> ids})>[];

  /// Ice arrows whose ice is already cracked (one more tap sends them).
  final cracked = <int>{}.obs;

  /// When each arrow left (ms after the start), for the ghost race.
  final _exits = <GhostExit>[];

  /// The player's best run on this board, raced as a ghost.
  late final List<GhostExit>? ghost = GhostService.maybe?.best(boardKey);

  /// Arrows the ghost has cleared by now.
  final ghostCleared = 0.obs;

  String get boardKey => Challenge.boardKey(args);
  final _watch = Stopwatch();
  Timer? _clock;
  Timer? _flashTimer;
  int _taps = 0;
  int _crashes = 0;
  int _hintsUsed = 0;
  int _unflushedArrows = 0;
  bool _recorded = false;

  // ----- Setup ----------------------------------------------------------------

  @override
  void onReady() {
    super.onReady();
    _introduceArrowTypes();
  }

  /// The first board with ice, locks or bombs explains them once.
  void _introduceArrowTypes() {
    final storage = Get.find<StorageService>();
    final seen = storage.readStringList(StorageKeys.seenArrowTypes).toSet();
    final kinds = [
      if (puzzle.frozen.isNotEmpty) 'ice',
      if (puzzle.locks.isNotEmpty) 'lock',
      if (puzzle.bombs.isNotEmpty) 'bomb',
    ].where((k) => !seen.contains(k)).toList();
    if (kinds.isEmpty) return;
    unawaited(storage.write(StorageKeys.seenArrowTypes, [...seen, ...kinds]));
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (!isClosed && status.value == GameStatus.playing) {
        unawaited(GameSheets.newArrows(kinds));
      }
    });
  }

  @override
  void onInit() {
    super.onInit();
    final a = Get.arguments;
    args = a is GameArgs ? a : GameArgs.campaign(progress.nextLevel);
    puzzle = args.puzzle;
    shape = ShapeLibrary.byId(puzzle.shapeId);
    byId = {for (final s in puzzle.snakes) s.id: s};
    aim.value = settings.aimByDefault.value;
    message = GameMessage(_startMessage, MsgTone.info).obs;
    _reset(initial: true);
    unawaited(
      AnalyticsService.maybe?.levelStart(
        mode: args.mode.name,
        level: levelName,
        shape: puzzle.shapeId,
        size: puzzle.size,
        arrows: total,
      ),
    );
  }

  /// Stable name for analytics, e.g. "shapes_87" or "daily_2026-12-02".
  String get levelName => args.isChallenge
      ? 'challenge_$boardKey'
      : switch (args.mode) {
          GameMode.campaign => 'shapes_${args.level}',
          GameMode.daily =>
            'daily_${args.date!.year}-${args.date!.month}-${args.date!.day}',
          GameMode.weekly => 'cup_${args.level}_${args.index + 1}',
          GameMode.event => 'event_${args.shapeId}',
          _ => '${args.mode.name}_${args.index}',
        };

  void _logEnd({required bool success, int stars = 0}) => unawaited(
    AnalyticsService.maybe?.levelEnd(
      mode: args.mode.name,
      level: levelName,
      success: success,
      seconds: _watch.elapsed.inSeconds,
      crashes: _crashes,
      hints: _hintsUsed,
      stars: stars,
    ),
  );

  String get _startMessage {
    if (args.isChallenge) {
      return 'challenge_beat'.trParams({'time': _fmt(args.challengeSeconds!)});
    }
    if (args.mode == GameMode.campaign && args.level == 1) {
      return 'msg_first_level'.tr;
    }
    return switch (args.mode) {
      GameMode.zen => 'msg_zen'.tr,
      GameMode.photo => 'msg_photo'.tr,
      GameMode.timed => 'msg_timed'.trParams({'n': '$timeLimit'}),
      GameMode.weekly => 'msg_weekly'.trParams({'n': '${args.index + 1}'}),
      _ => 'msg_start'.tr,
    };
  }

  int get total => puzzle.snakes.length;
  int get cleared => total - remaining.length;
  bool get isDaily => args.mode == GameMode.daily;

  /// Zen has no hearts, and neither do the first campaign levels.
  bool get hasHearts =>
      args.hasHearts &&
      !(args.mode == GameMode.campaign &&
          args.level <= AppConfig.noHeartsUntilLevel);

  /// No hearts because this is a warm-up level (not Zen).
  bool get warmUp => args.hasHearts && !hasHearts;
  bool get showsClock => args.showsClock;

  /// Seconds allowed in timed mode.
  int get timeLimit => LevelCatalog.timeLimitFor(puzzle);

  int get secondsLeft =>
      (timeLimit - elapsed.value.inSeconds).clamp(0, timeLimit);

  String get title => args.isChallenge
      ? 'challenge_title'.tr
      : switch (args.mode) {
          GameMode.campaign => 'level_n'.trParams({'n': '${args.level}'}),
          GameMode.daily => 'daily_challenge'.tr,
          GameMode.endless => 'mode_endless'.tr,
          GameMode.zen => 'mode_zen'.tr,
          GameMode.timed => 'mode_timed'.tr,
          GameMode.weekly => 'weekly_cup'.tr,
          GameMode.event => shape.nameKey.tr,
          GameMode.photo => 'photo_puzzle'.tr,
        };

  /// "Hard · Heart · 19×19", "Expert · 18×26", "Normal · Board 3 of 5".
  String get subtitle {
    final size = puzzle.dims;
    final name = shape.nameKey.tr;
    final level = puzzle.difficulty.nameKey.tr;
    final detail = switch (args.mode) {
      GameMode.campaign => 'game_sub_shape'.trParams({
        'shape': puzzle.size >= 20
            ? 'big_shape'.trParams({'shape': name})
            : name,
        'size': size,
      }),
      GameMode.endless => 'game_sub_endless'.trParams({
        'n': '${stats.s.endlessRun + 1}',
        'size': size,
      }),
      GameMode.weekly => 'game_sub_weekly'.trParams({
        'n': '${args.index + 1}',
        'total': '${LevelCatalog.weeklyBoards}',
      }),
      GameMode.daily => size,
      GameMode.photo => 'photo_sub'.trParams({
        'n': '${args.index}',
        'size': size,
      }),
      _ => 'game_sub_shape'.trParams({'shape': name, 'size': size}),
    };
    if (args.isChallenge) {
      return '$level · ${'challenge_beat'.trParams({'time': _fmt(args.challengeSeconds!)})}';
    }
    return '$level · $detail';
  }

  static String _fmt(int s) =>
      '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

  void _reset({bool initial = false}) {
    remaining
      ..clear()
      ..addAll(puzzle.snakes.map((s) => s.id));
    _history.clear();
    _exits.clear();
    ghostCleared.value = 0;
    _moves.clear();
    cracked.clear();
    hearts.value = AppConfig.heartsPerLevel;
    _taps = 0;
    _crashes = 0;
    _hintsUsed = 0;
    status.value = GameStatus.playing;
    _clearHighlights();
    _fx.add(const IntroFx());
    _watch
      ..reset()
      ..start();
    elapsed.value = Duration.zero;
    _clock?.cancel();
    _clock = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
    if (!initial) _say('msg_restart'.tr, MsgTone.info);
  }

  void _tick() {
    if (status.value != GameStatus.playing) return;
    final e = _watch.elapsed;
    if (e.inSeconds != elapsed.value.inSeconds) elapsed.value = e;
    final g = ghost;
    if (g != null) {
      var n = 0;
      while (n < g.length && g[n].ms <= e.inMilliseconds) {
        n++;
      }
      if (n != ghostCleared.value) ghostCleared.value = n;
    }
    if (args.mode == GameMode.timed && e.inSeconds >= timeLimit) _timeUp();
  }

  // ----- Rules ----------------------------------------------------------------

  RayResult _ray(int id) => BoardLogic.cast(
    puzzle,
    byId[id]!,
    BoardLogic.occupancy(puzzle, remaining),
  );

  /// A tap at fractional grid coordinates (x = column, y = row).
  void tapAt(double x, double y) {
    final id = BoardLogic.hitTest(puzzle, remaining, x, y);
    if (id != null) tapArrow(id);
  }

  /// Press and hold: preview where the arrow would go.
  void previewAt(double x, double y) {
    if (status.value != GameStatus.playing) return;
    final id = BoardLogic.hitTest(puzzle, remaining, x, y);
    if (id == null) return;
    _showAim(id);
  }

  void endPreview() {
    if (aim.value) return;
    aimedId.value = null;
    aimRay.clear();
    flashIds.clear();
  }

  void _showAim(int id) {
    if (puzzle.isLocked(id, remaining)) {
      _showLocked(id);
      return;
    }
    final ray = _ray(id);
    aimedId.value = id;
    aimRay.assignAll(ray.cells);
    aimBlocked.value = !ray.isClear;
    flashIds.assignAll([if (!ray.isClear) ray.blockerId!]);
    _say(
      ray.isClear ? 'msg_aim_clear'.tr : 'msg_aim_blocked'.tr,
      ray.isClear ? MsgTone.info : MsgTone.warn,
    );
    _audio.play(Sfx.tap);
    settings.tick();
  }

  void tapArrow(int id) {
    if (status.value != GameStatus.playing || !remaining.contains(id)) return;
    hintId.value = null;

    if (aim.value && aimedId.value != id) {
      _showAim(id);
      return;
    }

    _taps++;
    aimedId.value = null;
    aimRay.clear();
    if (puzzle.isLocked(id, remaining)) {
      _showLocked(id);
      return;
    }
    final ray = _ray(id);
    stats.recordTap(safe: ray.isClear);
    if (!ray.isClear) {
      _crash(id, ray);
    } else if (puzzle.frozen.contains(id) && !cracked.contains(id)) {
      _crack(id);
    } else {
      _clear(id, ray);
    }
  }

  /// A locked arrow can't move yet: no penalty, just show its key.
  void _showLocked(int id) {
    final key = puzzle.locks[id]!;
    _fx.add(BumpFx(id, 0, key));
    flashIds.assignAll([key]);
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(milliseconds: 900), flashIds.clear);
    _audio.play(Sfx.tap);
    settings.tick();
    _say('msg_locked'.tr, MsgTone.warn);
  }

  /// First clear tap on an ice arrow cracks the ice.
  void _crack(int id) {
    cracked.add(id);
    _moves.add((crack: true, ids: [id]));
    _audio.play(Sfx.tap);
    settings.lightImpact();
    _say('msg_ice_cracked'.tr, MsgTone.info);
  }

  void _clear(int id, RayResult ray) {
    remaining.remove(id);
    _history.add(id);
    _exits.add((id: id, ms: _watch.elapsedMilliseconds));
    _unflushedArrows++;
    _fx.add(ExitFx(id, ray.cells.length + 1));
    final gone = [id];
    if (puzzle.bombs.contains(id)) {
      for (final other in BoardLogic.blast(puzzle, id, remaining)) {
        remaining.remove(other);
        _history.add(other);
        _exits.add((id: other, ms: _watch.elapsedMilliseconds));
        _unflushedArrows++;
        _fx.add(PopFx(other));
        gone.add(other);
      }
      settings.heavyImpact();
      _audio.play(Sfx.crash);
    }
    _moves.add((crack: false, ids: gone));
    flashIds.clear();
    if (settings.musical.value) {
      _audio
        ..playNote(AudioService.noteFor(cleared, total))
        ..playAt(Sfx.whoosh, 0.22);
    } else {
      _audio.play(Sfx.whoosh);
    }
    settings.lightImpact();
    if (remaining.isEmpty) {
      unawaited(_win());
    } else if (gone.length > 1) {
      _say('msg_bomb'.trParams({'n': '${gone.length - 1}'}), MsgTone.good);
    } else {
      _say('msg_nice'.trParams({'n': '${remaining.length}'}), MsgTone.good);
    }
  }

  void _crash(int id, RayResult ray) {
    _crashes++;
    _fx.add(BumpFx(id, ray.cells.length, ray.blockerId!));
    flashIds.assignAll([id, ray.blockerId!]);
    _audio.play(Sfx.crash);
    settings.heavyImpact();
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(milliseconds: 900), flashIds.clear);
    if (!hasHearts) {
      _say(warmUp ? 'msg_warmup_crash'.tr : 'msg_zen_crash'.tr, MsgTone.warn);
      return;
    }
    hearts.value--;
    if (hearts.value <= 0) {
      status.value = GameStatus.lost;
      _watch.stop();
      _say('msg_out_of_hearts'.tr, MsgTone.bad);
      unawaited(_flushArrows());
      Future<void>.delayed(const Duration(milliseconds: 650), () {
        if (status.value == GameStatus.lost && !isClosed) {
          unawaited(GameSheets.outOfHearts(this));
        }
      });
    } else {
      _say(
        args.mode == GameMode.weekly ? 'msg_crash_penalty'.tr : 'msg_crash'.tr,
        MsgTone.bad,
      );
    }
  }

  void _timeUp() {
    if (status.value != GameStatus.playing) return;
    status.value = GameStatus.lost;
    _watch.stop();
    _say('msg_time_up'.tr, MsgTone.bad);
    _audio.play(Sfx.crash);
    unawaited(_flushArrows());
    unawaited(_recordLoss());
    unawaited(GameSheets.timeUp(this));
  }

  Future<void> _recordLoss() async {
    if (_recorded) return;
    _recorded = true;
    _logEnd(success: false);
    await progress.resetWinsInRow();
    await stats.recordAbandoned(_watch.elapsed);
    switch (args.mode) {
      case GameMode.endless:
        await stats.onEndlessLost();
      case GameMode.timed:
        await stats.onTimedLost();
      default:
        break;
    }
  }

  Future<void> _win() async {
    status.value = GameStatus.won;
    _watch.stop();
    _clock?.cancel();
    _recorded = true;
    _say('msg_cleared'.tr, MsgTone.good);
    await _flushArrows();
    final stars = LevelResult.starsFor(_crashes);
    var earnedHint = false;
    var firstClear = false;
    var streak = 0;
    Duration? cupTotal;
    // A friend's challenge never changes progress, streaks or the Cup.
    if (!args.isChallenge) {
      switch (args.mode) {
        case GameMode.campaign:
          final o = await progress.recordLevelClear(
            level: args.level,
            starCount: stars,
            usedHint: _hintsUsed > 0,
          );
          earnedHint = o.earnedHint;
          firstClear = o.firstClear;
          if (earnedHint) {
            wallet.addHints(1);
            unawaited(AnalyticsService.maybe?.hintEarned('perfect_clear', 1));
          }
        case GameMode.daily:
          streak = await progress.recordDailySolve(args.date!);
          unawaited(
            AnalyticsService.maybe?.event('daily_solved', {'streak': streak}),
          );
          unawaited(ReminderService.maybe?.reschedule());
        case GameMode.endless:
          await stats.onEndlessWin();
        case GameMode.zen:
          await stats.onZenWin();
        case GameMode.timed:
          await stats.onTimedWin(_watch.elapsed);
        case GameMode.weekly:
          final t = await stats.onCupBoard(_watch.elapsed, crashes: _crashes);
          if (t != null) {
            cupTotal = Duration(milliseconds: t);
            unawaited(
              AnalyticsService.maybe?.event('post_score', {
                'score': t,
                'level_name': 'weekly_cup_${args.level}',
              }),
            );
          }
        case GameMode.event:
          break;
        case GameMode.photo:
          unawaited(
            AnalyticsService.maybe?.event('photo_solved', {'n': args.index}),
          );
      }
    }
    _logEnd(success: true, stars: stars);
    await progress.recordWinInRow();
    final previousBest = await GhostService.maybe?.offer(
      boardKey,
      List.of(_exits),
    );
    final outcome = await stats.recordBoard(
      shapeId: puzzle.shapeId,
      size: puzzle.size,
      arrows: total,
      played: _watch.elapsed,
      collect: args.collects,
    );
    _audio.play(Sfx.win);
    settings.success();
    await Future<void>.delayed(const Duration(milliseconds: 750));
    if (isClosed) return;
    await Get.offNamed<void>(
      Routes.result,
      arguments: LevelResult(
        args: args,
        stars: stars,
        taps: _taps,
        crashes: _crashes,
        heartsLeft: hearts.value,
        hintsUsed: _hintsUsed,
        duration: _watch.elapsed,
        earnedHint: earnedHint,
        firstClear: firstClear,
        streak: streak,
        arrows: total,
        outcome: outcome,
        cupTotal: cupTotal,
        puzzle: puzzle,
        clearOrder: List.unmodifiable(_history),
        previousBestMs: previousBest,
      ),
    );
  }

  // ----- Tools ----------------------------------------------------------------

  void undo() {
    if (status.value != GameStatus.playing) return;
    if (_moves.isEmpty) {
      _say('msg_nothing_undo'.tr, MsgTone.info);
      return;
    }
    final move = _moves.removeLast();
    if (move.crack) {
      cracked.remove(move.ids.first);
    } else {
      for (final id in move.ids) {
        remaining.add(id);
        _history.remove(id);
        _exits.removeWhere((e) => e.id == id);
      }
      _unflushedArrows = (_unflushedArrows - move.ids.length).clamp(0, 1 << 30);
      final id = move.ids.first;
      _fx.add(ReturnFx(id, _ray(id).cells.length + 1));
      for (final other in move.ids.skip(1)) {
        _fx.add(ReturnFx(other, 0));
      }
    }
    _clearHighlights();
    _audio.play(Sfx.tap);
    _say('msg_undone'.tr, MsgTone.info);
  }

  /// Out of hints but a rewarded ad is loaded: the hint button shows an
  /// "AD" badge and one tap plays the ad and uses the earned hint.
  bool get adHintReady =>
      wallet.hints.value <= 0 && ads.eligible && ads.rewardedReady.value;

  bool _watchingAd = false;

  void useHint() {
    if (status.value != GameStatus.playing || _watchingAd) return;
    if (wallet.hints.value <= 0) {
      if (adHintReady) {
        unawaited(_hintFromAd());
      } else {
        unawaited(GameSheets.outOfHints(this));
      }
      return;
    }
    final pick = BoardLogic.bestHint(puzzle, remaining);
    if (pick == null) return;
    wallet.spendHint();
    _hintsUsed++;
    unawaited(progress.addHintUsed());
    unawaited(AnalyticsService.maybe?.hintSpent('hint'));
    aimedId.value = null;
    aimRay.clear();
    flashIds.clear();
    hintId.value = pick;
    _audio.play(Sfx.hint);
    settings.tick();
    _say('msg_hint'.tr, MsgTone.warn);
  }

  Future<void> _hintFromAd() async {
    _watchingAd = true;
    final running = _watch.isRunning;
    _watch.stop();
    try {
      final ok = await ads.showRewarded();
      if (running && status.value == GameStatus.playing) _watch.start();
      if (!ok) {
        AppToast.show('ad_not_ready'.tr);
        return;
      }
      wallet.addHints(1);
      unawaited(AnalyticsService.maybe?.hintEarned('rewarded_ad_tap', 1));
    } finally {
      _watchingAd = false;
    }
    useHint();
  }

  void toggleAim() {
    aim.toggle();
    _clearHighlights();
    _audio.play(Sfx.tap);
    _say(aim.value ? 'msg_aim_on'.tr : 'msg_aim_off'.tr, MsgTone.info);
  }

  void cycleZoom() {
    zoomRequests.value++;
    _audio.play(Sfx.tap);
    settings.tick();
  }

  void setColourMode(bool on) {
    if (settings.colourByDirection.value == on) return;
    settings.colourByDirection.value = on;
    _audio.play(Sfx.tap);
    settings.tick();
  }

  void restart() {
    _audio.play(Sfx.tap);
    if (status.value == GameStatus.lost) unawaited(_recordLoss());
    unawaited(_flushArrows());
    _recorded = false;
    _reset();
  }

  /// Out of hearts: continue with one heart after a rewarded ad.
  Future<void> reviveWithAd() async {
    final ok = await ads.showRewarded();
    if (ok) {
      _revive();
    } else {
      AppToast.show('ad_not_ready'.tr);
    }
  }

  /// Out of hearts: continue with one heart for one hint.
  bool reviveWithHint() {
    if (!wallet.spendHint()) return false;
    _hintsUsed++;
    unawaited(AnalyticsService.maybe?.hintSpent('revive'));
    _revive();
    return true;
  }

  void _revive() {
    hearts.value = 1;
    status.value = GameStatus.playing;
    _watch.start();
    _audio.play(Sfx.reward);
    _say('msg_revived'.tr, MsgTone.good);
  }

  Future<void> earnHintWithAd() async {
    final ok = await ads.showRewarded();
    if (ok) {
      wallet.addHints(1);
      unawaited(AnalyticsService.maybe?.hintEarned('rewarded_ad', 1));
      _audio.play(Sfx.reward);
      AppToast.show('hint_earned_toast'.tr, tone: ToastTone.good);
    } else {
      AppToast.show('ad_not_ready'.tr);
    }
  }

  Future<void> pause() async {
    final wasRunning = _watch.isRunning;
    _watch.stop();
    await GameSheets.pause(this);
    if (wasRunning && status.value == GameStatus.playing && !isClosed) {
      _watch.start();
    }
  }

  void exitToLevels() {
    Get.back<void>();
  }

  // ----- Helpers --------------------------------------------------------------

  void _clearHighlights() {
    hintId.value = null;
    aimedId.value = null;
    aimRay.clear();
    flashIds.clear();
  }

  void _say(String text, MsgTone tone) =>
      message.value = GameMessage(text, tone);

  Future<void> _flushArrows() async {
    final n = _unflushedArrows;
    _unflushedArrows = 0;
    await progress.addArrows(n);
  }

  @override
  void onClose() {
    _clock?.cancel();
    _flashTimer?.cancel();
    if (!_recorded && _taps > 0) unawaited(_recordLoss());
    unawaited(_flushArrows());
    unawaited(_fx.close());
    super.onClose();
  }
}
