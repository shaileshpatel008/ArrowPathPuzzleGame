import 'dart:async';

import 'package:get/get.dart';

import '../../../core/utils/day.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/game/level_catalog.dart';
import '../../../data/models/achievement.dart';
import '../../../data/models/level_result.dart';
import '../../../data/services/play_games_service.dart';
import '../../../data/services/player_stats_service.dart';
import '../../../data/services/progress_service.dart';
import '../../../routes/app_routes.dart';

/// One tile of the brain stats grid.
class SkillStat {
  const SkillStat({
    required this.labelKey,
    required this.value,
    required this.ratio,
    required this.trend,
    required this.trendGood,
  });

  final String labelKey;
  final String value;
  final double ratio;
  final String trend;

  /// null = neutral.
  final bool? trendGood;
}

class ProfileController extends GetxController {
  final PlayerStatsService stats = Get.find();
  final ProgressService progress = Get.find();
  final PlayGamesService games = Get.find();

  /// 0 = Brain stats, 1 = Leaderboard.
  final section = 0.obs;
  final cup = Rxn<List<CupEntry>>();
  final loadingCup = false.obs;

  @override
  void onInit() {
    super.onInit();
    ever<int>(section, (s) {
      if (s == 1) unawaited(refreshCup());
    });
  }

  String get name => games.playerName.value ?? 'player'.tr;

  String get initial => name.isEmpty ? 'P' : name.substring(0, 1).toUpperCase();

  String get accountLine {
    if (!games.supported) return 'games_offline'.tr;
    if (!games.signedIn.value) return 'games_not_connected'.tr;
    return games.lastBackup == null
        ? 'games_connected'.tr
        : 'games_backed_up'.tr;
  }

  // ----- Brain stats ---------------------------------------------------------

  List<SkillStat> get skills {
    stats.data.value;
    final now = stats.weekNow, before = stats.weekBefore;
    final plan = stats.planning;
    final planBefore = before.planning;
    final speed = now.secondsPerArrow;
    final speedBefore = before.secondsPerArrow;
    final streak = progress.currentStreak;
    final best = progress.streakState.value.best;
    return [
      SkillStat(
        labelKey: 'skill_planning',
        value: plan == null ? '–' : '${(plan * 100).round()}%',
        ratio: plan ?? 0,
        trend: plan != null && planBefore != null
            ? _signed(((plan - planBefore) * 100).round(), '%')
            : '',
        trendGood: plan != null && planBefore != null
            ? plan >= planBefore
            : null,
      ),
      SkillStat(
        labelKey: 'skill_speed',
        value: speed == null ? '–' : '${speed.toStringAsFixed(1)} s',
        // 1 s per arrow fills the bar, 5 s leaves it nearly empty.
        ratio: speed == null ? 0 : (1 - (speed - 1) / 5).clamp(.05, 1),
        trend: speed != null && speedBefore != null
            ? '${speed <= speedBefore ? '-' : '+'}${(speed - speedBefore).abs().toStringAsFixed(1)} s'
            : '',
        trendGood: speed != null && speedBefore != null
            ? speed <= speedBefore
            : null,
      ),
      SkillStat(
        labelKey: 'skill_focus',
        value: 'n_days'.trParams({'n': '$streak'}),
        ratio: best == 0 ? 0 : streak / best,
        trend: 'best_n'.trParams({'n': '$best'}),
        trendGood: null,
      ),
      SkillStat(
        labelKey: 'skill_shapes',
        value: '${stats.s.boards}',
        ratio: (stats.albumCount / stats.albumTotal).clamp(0, 1),
        trend: now.boards > 0 ? '+${now.boards}' : '',
        trendGood: now.boards > 0 ? true : null,
      ),
    ];
  }

  static String _signed(int v, String unit) => '${v >= 0 ? '+' : ''}$v$unit';

  /// Headline card: the player's strongest skill.
  (String, String) get strongest {
    final plan = stats.planning;
    final speed = stats.weekNow.secondsPerArrow;
    if (plan != null && plan >= .8) {
      return (
        'strong_planning'.tr,
        'strong_planning_body'.trParams({'n': '${(plan * 100).round()}'}),
      );
    }
    if (speed != null && speed <= 2.5) {
      return (
        'strong_speed'.tr,
        'strong_speed_body'.trParams({'n': speed.toStringAsFixed(1)}),
      );
    }
    if (progress.currentStreak >= 3) {
      return (
        'strong_focus'.tr,
        'strong_focus_body'.trParams({'n': '${progress.currentStreak}'}),
      );
    }
    return ('strong_new'.tr, 'strong_new_body'.tr);
  }

  List<AchievementDef> get achievements => Achievements.all;

  // ----- Weekly Cup ----------------------------------------------------------

  String get cupEndsIn {
    final now = DateTime.now();
    final monday = Day.dateOnly(now).subtract(Duration(days: now.weekday - 1));
    final end = monday.add(const Duration(days: 7));
    final left = end.difference(now);
    return 'ends_in'.trParams({
      'd': '${left.inDays}',
      'h': '${left.inHours % 24}',
    });
  }

  int get cupBoard => stats.cup.board;
  int get cupBestMs => stats.cup.bestMs;
  bool get cupFinished => cupBoard >= LevelCatalog.weeklyBoards;

  Future<void> refreshCup() async {
    if (loadingCup.value) return;
    loadingCup.value = true;
    cup.value = await games.loadCup();
    loadingCup.value = false;
  }

  Future<void> playCup() async {
    if (cupFinished) await stats.restartCup();
    await Get.toNamed<void>(
      Routes.game,
      arguments: GameArgs.weekly(stats.thisWeek, stats.cup.board),
    );
    stats.data.refresh();
  }

  // ----- Play Games ----------------------------------------------------------

  Future<void> connect() async {
    final ok = await games.signIn();
    if (ok) {
      AppToast.show('games_signed_in'.tr, tone: ToastTone.good);
      unawaited(refreshCup());
    } else {
      AppToast.show('games_sign_in_failed'.tr);
    }
  }

  Future<void> backup() async {
    if (!games.signedIn.value && !await games.signIn()) {
      AppToast.show('games_sign_in_failed'.tr);
      return;
    }
    final ok = await games.backup(stats.exportBackup());
    AppToast.show(
      ok ? 'backup_done'.tr : 'backup_failed'.tr,
      tone: ok ? ToastTone.good : ToastTone.bad,
    );
  }

  Future<void> restore() async {
    if (!games.signedIn.value && !await games.signIn()) {
      AppToast.show('games_sign_in_failed'.tr);
      return;
    }
    final raw = await games.restore();
    final ok = raw != null && raw.isNotEmpty && await stats.importBackup(raw);
    AppToast.show(
      ok ? 'restore_done'.tr : 'restore_failed'.tr,
      tone: ok ? ToastTone.good : ToastTone.bad,
    );
  }

  void openSettings() => Get.toNamed<void>(Routes.settings);

  void showAchievements() => unawaited(games.showAchievements());

  void showFullLeaderboard() => unawaited(games.showCupLeaderboard());
}
