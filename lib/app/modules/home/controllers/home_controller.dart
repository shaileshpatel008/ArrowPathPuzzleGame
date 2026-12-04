import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../config/app_config.dart';
import '../../../data/game/level_catalog.dart';
import '../../../data/game/puzzle.dart';
import '../../../data/game/seasonal_event.dart';
import '../../../data/game/shape_library.dart';
import '../../../data/models/level_result.dart';
import '../../../data/services/player_stats_service.dart';
import '../../../data/services/progress_service.dart';
import '../../../data/services/settings_service.dart';
import '../../../data/services/wallet_service.dart';
import '../../../routes/app_routes.dart';
import '../../shell/controllers/shell_controller.dart';
import '../../../data/models/challenge.dart';
import '../../../data/services/link_service.dart';
import '../views/challenge_sheet.dart';
import '../views/photo_flow.dart';
import '../../profile/views/weekly_report_sheet.dart';
import '../../../data/services/reminder_service.dart';

class HomeController extends GetxController {
  final ProgressService progress = Get.find();
  final WalletService wallet = Get.find();
  final SettingsService settings = Get.find();
  final PlayerStatsService stats = Get.find();

  /// "6h 42m" until the daily puzzle resets (local midnight).
  final resetsIn = ''.obs;
  Timer? _timer;
  Worker? _links;

  @override
  void onInit() {
    super.onInit();
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _tick());
  }

  Worker? _report;
  Worker? _widget;

  /// The home-screen widget was tapped.
  void _openDailyFromWidget() {
    final links = LinkService.maybe;
    if (links == null || !links.openDaily.value || isClosed) return;
    links.openDaily.value = false;
    unawaited(_fromOutside(playDaily));
  }

  bool _outsideBusy = false;

  /// Acts on a widget tap, link or notification safely: waits until the
  /// app is idle (the splash → Home animation, a sheet or game closing),
  /// returns to Home, waits for that to finish, then runs [go]. Changing
  /// screens in the middle of another transition crashes the navigator.
  Future<void> _fromOutside(void Function() go) async {
    if (_outsideBusy) return;
    _outsideBusy = true;
    try {
      await _idle();
      if (isClosed) return;
      final onTop =
          Get.currentRoute != Routes.shell ||
          (Get.isBottomSheetOpen ?? false) ||
          (Get.isDialogOpen ?? false);
      if (onTop) {
        Get.until((r) => r.settings.name == Routes.shell || r.isFirst);
        await _idle();
        if (isClosed) return;
      }
      go();
    } finally {
      _outsideBusy = false;
    }
  }

  static Future<void> _idle() async {
    await WidgetsBinding.instance.endOfFrame;
    await Future<void>.delayed(const Duration(milliseconds: 650));
  }

  @override
  void onReady() {
    super.onReady();
    final reminders = ReminderService.maybe;
    if (reminders != null) {
      _report = ever<bool>(reminders.openReport, (_) => _showReport());
      _showReport();
    }
    final links = LinkService.maybe;
    if (links == null) return;
    _links = ever<Challenge?>(links.pending, (_) => _showIncoming());
    _showIncoming();
    _widget = ever<bool>(links.openDaily, (_) => _openDailyFromWidget());
    _openDailyFromWidget();
  }

  /// The weekly report notification was tapped: show the report.
  void _showReport() {
    final reminders = ReminderService.maybe;
    if (reminders == null || !reminders.openReport.value || isClosed) return;
    reminders.openReport.value = false;
    unawaited(
      _fromOutside(() {
        if (Get.isRegistered<ShellController>()) {
          Get.find<ShellController>().select(ShellTab.profile);
        }
        unawaited(WeeklyReportSheet.show());
      }),
    );
  }

  /// A friend's challenge link opened the app: offer to play it.
  void _showIncoming() {
    final ch = LinkService.maybe?.pending.value;
    if (ch == null || isClosed) return;
    LinkService.maybe?.take();
    unawaited(_fromOutside(() => unawaited(ChallengeSheet.incoming(ch))));
  }

  void openChallenge() => unawaited(ChallengeSheet.enter());
  void openPhoto() => unawaited(PhotoFlow.start());

  void _tick() {
    final now = DateTime.now();
    final left = DateTime(now.year, now.month, now.day + 1).difference(now);
    resetsIn.value = '${left.inHours}h ${left.inMinutes.remainder(60)}m';
  }

  int get nextLevel => progress.nextLevel;
  Chapter get chapter => LevelCatalog.chapterOf(nextLevel);
  Puzzle get nextPuzzle => LevelCatalog.level(nextLevel);
  ShapeDef get nextShape => LevelCatalog.shapeFor(nextLevel);

  /// Album number the next shape would get ("Ready for shape #13?").
  int get nextShapeNumber => stats.albumCount + 1;

  String get greetingKey {
    final h = DateTime.now().hour;
    if (h < 12) return 'greet_morning';
    if (h < 18) return 'greet_afternoon';
    return 'greet_evening';
  }

  bool get showPlusBanner =>
      !wallet.isPlus.value &&
      progress.highestCleared.value >= AppConfig.freeLevelsWithoutAds;

  SeasonalEvent? get liveEvent => SeasonalEvents.live(SeasonalEvents.clock());

  /// The latest three pictures for the album strip (newest first).
  List<ShapeDef> get albumThumbs {
    final ids = stats.s.album.toList().reversed.take(3);
    final list = ids.map(ShapeLibrary.byId).toList();
    for (final s in ShapeLibrary.classic) {
      if (list.length >= 3) break;
      if (!list.contains(s)) list.add(s);
    }
    return list;
  }

  void play() =>
      Get.toNamed<void>(Routes.game, arguments: GameArgs.campaign(nextLevel));

  void playDaily() {
    if (progress.solvedToday) {
      openDaily();
    } else {
      Get.toNamed<void>(Routes.game, arguments: GameArgs.daily(DateTime.now()));
    }
  }

  void playEndless() => Get.toNamed<void>(
    Routes.game,
    arguments: GameArgs.endless(stats.s.endlessNext),
  );

  void playZen() =>
      Get.toNamed<void>(Routes.game, arguments: GameArgs.zen(stats.s.zenNext));

  void playTimed() => Get.toNamed<void>(
    Routes.game,
    arguments: GameArgs.timed(stats.s.timedNext),
  );

  void openStore() => Get.toNamed<void>(Routes.store);
  void openThemes() => Get.toNamed<void>(Routes.themes);
  void openPlus() => Get.toNamed<void>(Routes.plus);
  void openDaily() => Get.toNamed<void>(Routes.daily);
  void openAlbum() => Get.find<ShellController>().select(ShellTab.album);
  void openProfile() => Get.find<ShellController>().select(ShellTab.profile);

  @override
  void onClose() {
    _timer?.cancel();
    _links?.dispose();
    _report?.dispose();
    _widget?.dispose();
    super.onClose();
  }
}
