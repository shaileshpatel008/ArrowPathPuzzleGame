import 'dart:async';

import 'package:get/get.dart';

import '../../../config/app_config.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/game/level_catalog.dart';
import '../../../data/game/shape_library.dart';
import '../../../data/models/level_result.dart';
import '../../../data/services/ads_service.dart';
import '../../../data/services/audio_service.dart';
import '../../../data/services/platform_service.dart';
import '../../../data/services/player_stats_service.dart';
import '../../../data/services/progress_service.dart';
import '../../../data/services/wallet_service.dart';
import '../../../routes/app_routes.dart';
import '../../shell/controllers/shell_controller.dart';
import '../views/share_card.dart';
import '../../../data/models/challenge.dart';
import '../../../data/models/photo_puzzle.dart';
import '../../../data/services/photo_service.dart';
import '../../home/views/photo_flow.dart';

import 'package:share_plus/share_plus.dart';

import '../../../data/services/reminder_service.dart';
import '../../../data/services/analytics_service.dart';

class ResultController extends GetxController {
  final AdsService _ads = Get.find();
  final AudioService _audio = Get.find();
  final ProgressService progress = Get.find();
  final WalletService _wallet = Get.find();
  final PlatformService _platform = Get.find();
  final PlayerStatsService stats = Get.find();

  late final LevelResult result;
  late final ShapeDef shape;
  bool _leaving = false;

  @override
  void onInit() {
    super.onInit();
    result = Get.arguments as LevelResult;
    shape = result.args.shape;
  }

  @override
  void onReady() {
    super.onReady();
    for (var i = 0; i < result.stars; i++) {
      Future<void>.delayed(
        Duration(milliseconds: 1100 + i * 200),
        () => _audio.play(Sfx.star),
      );
    }
    for (final a in result.outcome.unlocked) {
      Future<void>.delayed(const Duration(milliseconds: 1600), () {
        AppToast.show(
          'achievement_toast'.trParams({'name': a.titleKey.tr}),
          tone: ToastTone.good,
        );
      });
    }
    // Ask for notification permission once, after the first few wins.
    Future<void>.delayed(const Duration(milliseconds: 2600), () {
      if (!isClosed) unawaited(ReminderService.maybe?.maybeAskAfterWin());
    });
    if (result.args.mode == GameMode.campaign &&
        progress.shouldAskForReview(result.args.level)) {
      Future<void>.delayed(
        const Duration(milliseconds: 2200),
        _platform.requestReview,
      );
    }
  }

  GameMode get mode => result.args.mode;
  bool get collects => result.args.collects;
  GameArgs? get nextArgs => result.args.next;

  bool get isChallenge => result.args.isChallenge;

  /// The player's photo when this was a Photo Puzzle.
  PhotoPuzzle? get photo => mode == GameMode.photo
      ? PhotoService.maybe?.byNumber(result.args.index)
      : null;

  /// A photo board can't be sent: the friend doesn't have the photo.
  bool get canChallenge => mode != GameMode.photo;

  bool get showAlbumLink => !isChallenge && mode != GameMode.photo;

  String get topLabel => isChallenge
      ? 'challenge_title'.tr
      : switch (mode) {
          GameMode.campaign => 'level_n_cleared'.trParams({
            'n': '${result.args.level}',
          }),
          GameMode.daily => 'daily_challenge'.tr,
          GameMode.endless => 'mode_endless'.tr,
          GameMode.zen => 'mode_zen'.tr,
          GameMode.timed => 'mode_timed'.tr,
          GameMode.weekly => 'weekly_cup'.tr,
          GameMode.event => 'event_label'.tr,
          GameMode.photo => 'photo_puzzle'.tr,
        };

  String get headline => isChallenge
      ? (result.beatChallenge ? 'challenge_won' : 'challenge_lost').tr
      : switch (mode) {
          GameMode.daily => 'daily_solved'.tr,
          GameMode.photo => 'photo_revealed'.tr,
          GameMode.weekly when result.cupTotal != null => 'cup_finished'.tr,
          GameMode.weekly => 'cup_board_done'.trParams({
            'n': '${result.args.index + 1}',
            'total': '${LevelCatalog.weeklyBoards}',
          }),
          _ => 'shape_complete'.trParams({'shape': shape.nameKey.tr}),
        };

  String get time => fmt(result.duration);

  static String fmt(Duration d) {
    final s = d.inSeconds;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  String get subline {
    final base = 'result_line'.trParams({
      'arrows': '${result.arrows}',
      'crashes': '${result.crashes}',
      'time': time,
    });
    final lines = [base];
    if (isChallenge) {
      lines.add(
        'challenge_target'.trParams({
          'time': fmt(Duration(seconds: result.args.challengeSeconds!)),
        }),
      );
    }
    final delta = result.ghostDelta;
    if (delta != null) {
      lines.add(
        delta > 0
            ? 'ghost_faster'.trParams({'n': '$delta'})
            : 'ghost_best_was'.trParams({
                'time': fmt(Duration(milliseconds: result.previousBestMs!)),
              }),
      );
    }
    if (lines.length > 1) return lines.join('\n');
    if (result.cupTotal != null) {
      return '$base\n${'cup_total'.trParams({'time': fmt(result.cupTotal!)})}';
    }
    if (mode == GameMode.daily) {
      return '$base\n${'streak_days'.trParams({'n': '${result.streak}'})}';
    }
    return base;
  }

  String get primaryLabel => switch (mode) {
    GameMode.campaign when nextArgs != null => 'next_shape'.tr,
    GameMode.weekly when nextArgs != null => 'next_board'.tr,
    GameMode.endless || GameMode.zen || GameMode.timed => 'next_board'.tr,
    GameMode.event => 'view_album'.tr,
    GameMode.photo => 'photo_new'.tr,
    _ => 'back_home'.tr,
  };

  Future<void> next() async {
    if (!_begin()) return;
    await _beforeLeavingWin();
    final n = nextArgs;
    if (mode == GameMode.event) {
      await _toShell(ShellTab.album);
    } else if (mode == GameMode.photo) {
      await _toShell(ShellTab.home);
      await PhotoFlow.start(pickNew: true);
    } else if (n != null) {
      await Get.offNamed<void>(Routes.game, arguments: n);
    } else {
      await _toShell(ShellTab.home);
    }
  }

  Future<void> openAlbum() async {
    if (!_begin()) return;
    await _beforeLeavingWin();
    await _toShell(ShellTab.album);
  }

  Future<void> close() async {
    if (!_begin()) return;
    await _beforeLeavingWin();
    await _toShell(mode == GameMode.campaign ? ShellTab.levels : ShellTab.home);
  }

  Future<void> share() => ShareCardSheet.show(this);

  /// The challenge a friend gets: this board, beat my time.
  Challenge get myChallenge => Challenge(
    result.args.plain,
    (result.duration.inMilliseconds / 1000).ceil().clamp(1, 99999),
  );

  /// Shares "beat my time" with a link that opens this board in the app.
  Future<void> challengeFriend() async {
    final ch = myChallenge;
    unawaited(
      AnalyticsService.maybe?.event('challenge_sent', {'mode': mode.name}),
    );
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: 'challenge_share_text'.trParams({
            'time': fmt(Duration(seconds: ch.seconds)),
            'link': ch.link,
            'code': ch.code,
          }),
        ),
      );
    } catch (_) {
      AppToast.show('share_failed'.tr);
    }
  }

  /// "Double your reward": a perfect clear earned a hint; an optional video
  /// gives one more. Offered once per result.
  final doubled = false.obs;

  bool get canDouble =>
      result.earnedHint &&
      !doubled.value &&
      _ads.eligible &&
      _ads.rewardedReady.value;

  Future<void> doubleReward() async {
    if (!canDouble) return;
    final ok = await _ads.showRewarded();
    if (!ok) {
      AppToast.show('ad_not_ready'.tr);
      return;
    }
    doubled.value = true;
    _wallet.addHints(1);
    _audio.play(Sfx.reward);
    unawaited(AnalyticsService.maybe?.hintEarned('double_reward', 1));
    AppToast.show('hint_earned_toast'.tr, tone: ToastTone.good);
  }

  /// Small "Remove ads" link for players who see interstitials.
  bool get showRemoveAds => _ads.forcedEligible;

  void openRemoveAds() => Get.toNamed<void>(Routes.store);

  bool _begin() {
    if (_leaving) return false;
    _leaving = true;
    return true;
  }

  /// Natural break after a win: maybe the one-time Plus offer, otherwise
  /// maybe an interstitial (frequency-capped inside AdsService).
  Future<void> _beforeLeavingWin() async {
    final level = progress.highestCleared.value;
    if (level >= AppConfig.plusOfferAfterLevel &&
        !progress.plusOfferShown.value &&
        !_wallet.isPlus.value) {
      await progress.markPlusOfferShown();
      await Get.toNamed<void>(Routes.plus, arguments: 'offer');
      return;
    }
    await _ads.onLevelWon();
  }

  Future<void> _toShell(ShellTab tab) async {
    if (Get.isRegistered<ShellController>()) {
      Get.find<ShellController>().select(tab);
    }
    Get.until((route) => route.settings.name == Routes.shell || route.isFirst);
  }
}
