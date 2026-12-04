import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/services/widget_service.dart';
import '../../../config/app_config.dart';
import '../../../core/translations/app_translations.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/services/consent_service.dart';
import '../../../data/services/iap_service.dart';
import '../../../data/services/platform_service.dart';
import '../../../data/services/player_stats_service.dart';
import '../../../data/services/progress_service.dart';
import '../../../data/services/analytics_service.dart';
import '../../../data/services/reminder_service.dart';
import '../../../data/services/settings_service.dart';
import '../../../data/services/wallet_service.dart';
import '../../../routes/app_routes.dart';

class SettingsController extends GetxController {
  final SettingsService settings = Get.find();
  final WalletService wallet = Get.find();
  final ConsentService consent = Get.find();
  final PlatformService platform = Get.find();
  final IapService _iap = Get.find();
  final ProgressService _progress = Get.find();

  final restoring = false.obs;

  @override
  void onReady() {
    super.onReady();
    consent.refresh();
  }

  void openThemes() => Get.toNamed<void>(Routes.themes);

  // ----- Daily reminder --------------------------------------------------------

  ReminderService? get reminder => ReminderService.maybe;

  Future<void> setReminder(bool on) async {
    final r = reminder;
    if (r == null) return;
    if (on && !r.permitted.value) {
      final ok = await r.requestPermission();
      if (!ok) {
        AppToast.show('notif_denied'.tr, tone: ToastTone.bad);
        return;
      }
    }
    r.enabled.value = on;
  }

  Future<void> pickReminderTime() async {
    final r = reminder;
    final context = Get.context;
    if (r == null || context == null) return;
    final picked = await showTimePicker(context: context, initialTime: r.time);
    if (picked != null) r.minutes.value = picked.hour * 60 + picked.minute;
  }

  String get reminderTimeLabel {
    final r = reminder;
    final context = Get.context;
    if (r == null || context == null) return '';
    return MaterialLocalizations.of(context).formatTimeOfDay(r.time);
  }

  // ----- Line thickness ---------------------------------------------------------

  static const _thicknessKeys = [
    'thickness_auto',
    'thickness_thin',
    'thickness_normal',
    'thickness_bold',
  ];

  String get thicknessLabel =>
      _thicknessKeys[settings.lineThickness.value.clamp(0, 3)].tr;

  /// Auto → Thin → Normal → Bold → Auto.
  void cycleThickness() {
    settings.lineThickness.value = (settings.lineThickness.value + 1) % 4;
    settings.tick();
  }

  // ----- Language -------------------------------------------------------------

  String get languageLabel {
    final code = settings.languageCode.value;
    if (code == null) return 'language_system'.tr;
    return AppTranslations.languages
        .firstWhere(
          (l) => l.$1 == code,
          orElse: () => AppTranslations.languages.first,
        )
        .$3;
  }

  void setLanguage(String? code) {
    settings.languageCode.value = code;
    final locale = AppTranslations.resolve(code, Get.deviceLocale);
    Get.updateLocale(locale);
    AnalyticsService.maybe?.event('select_language', {
      'language': locale.languageCode,
    });
    AnalyticsService.maybe?.userProperty('language', locale.languageCode);
    ReminderService.maybe?.reschedule();
    Get.back<void>();
  }

  void openPlus() => Get.toNamed<void>(Routes.plus);
  void openStore() => Get.toNamed<void>(Routes.store);

  Future<void> restore() async {
    if (restoring.value) return;
    restoring.value = true;
    try {
      final found = await _iap.restore();
      AppToast.show(
        found ? 'restore_found'.tr : 'restore_none'.tr,
        tone: found ? ToastTone.good : ToastTone.info,
      );
    } catch (_) {
      AppToast.show('store_unavailable'.tr, tone: ToastTone.bad);
    } finally {
      restoring.value = false;
    }
  }

  Future<void> manageSubscription() => platform.openUrl(
    AppConfig.manageSubscriptionUrl(wallet.plusProductId.value),
  );

  Future<void> privacyOptions() => consent.showPrivacyOptions();

  Future<void> confirmReset() async {
    final ok = await Get.defaultDialog<bool>(
      title: 'reset_title'.tr,
      middleText: 'reset_body'.tr,
      textConfirm: 'reset_confirm'.tr,
      textCancel: 'cancel'.tr,
      radius: 24,
      onConfirm: () => Get.back(result: true),
    );
    if (ok == true) {
      await _progress.resetAll();
      await Get.find<PlayerStatsService>().resetAll();
      AppToast.show('reset_done'.tr);
    }
  }

  /// Adds the daily-puzzle widget to the home screen (or explains how).
  Future<void> addWidget() async {
    final ok = await WidgetService.maybe?.pin() ?? false;
    if (!ok) AppToast.show('widget_how'.tr);
  }
}
