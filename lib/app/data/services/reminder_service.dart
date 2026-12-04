import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:get/get.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../core/constants/storage_keys.dart';
import '../models/weekly_report.dart';
import 'player_stats_service.dart';
import 'progress_service.dart';
import 'storage_service.dart';

/// Daily "your puzzle is ready" reminders.
///
/// The next 7 days are scheduled at once (so players who skip a few days
/// are still reminded) and rescheduled every time the app opens or the
/// daily puzzle is solved. Today's reminder is skipped once it is solved.
/// Every call is guarded: notifications must never break the game.
class ReminderService extends GetxService with WidgetsBindingObserver {
  ReminderService(this._storage, this._progress);

  static ReminderService? get maybe =>
      Get.isRegistered<ReminderService>() ? Get.find<ReminderService>() : null;

  final StorageService _storage;
  final ProgressService _progress;

  final _plugin = FlutterLocalNotificationsPlugin();

  /// Player setting (on by default; still needs the system permission).
  late final RxBool enabled;

  /// Time of day, in minutes after midnight (default 19:00).
  late final RxInt minutes;

  /// True when Android allows our notifications.
  final permitted = false.obs;

  /// Set when the player opened the weekly report notification; Home
  /// shows the report and clears it.
  final openReport = false.obs;

  bool _ready = false;
  static const _days = 7;
  static const _channelId = 'daily_reminder';

  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  TimeOfDay get time =>
      TimeOfDay(hour: minutes.value ~/ 60, minute: minutes.value % 60);

  ReminderService init() {
    enabled = _storage.readBool(StorageKeys.reminderOn, fallback: true).obs;
    minutes = _storage
        .readInt(StorageKeys.reminderMinutes, fallback: 19 * 60)
        .obs;
    ever<bool>(enabled, (v) {
      _storage.write(StorageKeys.reminderOn, v);
      unawaited(reschedule());
    });
    ever<int>(minutes, (v) {
      _storage.write(StorageKeys.reminderMinutes, v);
      unawaited(reschedule());
    });
    if (_supported) unawaited(_setUp());
    return this;
  }

  void _log(String m) {
    if (kDebugMode) debugPrint('[Reminder] $m');
  }

  Future<void> _setUp() async {
    try {
      tzdata.initializeTimeZones();
      try {
        final info = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } catch (e) {
        _log('timezone fallback to UTC: $e');
      }
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_notification'),
        ),
        onDidReceiveNotificationResponse: (r) {
          if (r.payload == 'report') openReport.value = true;
        },
      );
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        if (launch!.notificationResponse?.payload == 'report') {
          openReport.value = true;
        }
      }
      _ready = true;
      WidgetsBinding.instance.addObserver(this);
      permitted.value = await _android?.areNotificationsEnabled() ?? false;
      await reschedule();
    } catch (e) {
      _log('setup failed: $e');
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refreshPermission());
  }

  Future<void> _refreshPermission() async {
    if (!_ready) return;
    try {
      permitted.value = await _android?.areNotificationsEnabled() ?? false;
      await reschedule();
    } catch (_) {}
  }

  /// Asks Android for permission (Android 13+). Returns true when allowed.
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    await _storage.write(StorageKeys.reminderAsked, true);
    try {
      final ok = await _android?.requestNotificationsPermission() ?? false;
      permitted.value = ok;
      if (ok) await reschedule();
      return ok;
    } catch (e) {
      _log('permission failed: $e');
      return false;
    }
  }

  /// Asks once, at a good moment (after the player's first wins).
  Future<void> maybeAskAfterWin() async {
    if (!_ready || permitted.value || !enabled.value) return;
    if (_storage.readBool(StorageKeys.reminderAsked)) return;
    if (_progress.highestCleared.value < 2) return;
    await requestPermission();
  }

  /// Cancels and re-creates the next week of reminders.
  Future<void> reschedule() async {
    if (!_ready) return;
    try {
      for (var i = 0; i < _days; i++) {
        await _plugin.cancel(id: 100 + i);
      }
      await _plugin.cancel(id: _reportId);
      if (!enabled.value || !permitted.value) return;
      final now = tz.TZDateTime.now(tz.local);
      final streak = _progress.currentStreak;
      var first = true;
      for (var i = 0; i < _days; i++) {
        final day = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day + i,
          minutes.value ~/ 60,
          minutes.value % 60,
        );
        if (!day.isAfter(now)) continue;
        if (i == 0 && _progress.solvedToday) continue;
        final body = first && streak > 0
            ? 'notif_streak_body'.trParams({'n': '$streak'})
            : (first ? 'notif_body'.tr : 'notif_later_body'.tr);
        first = false;
        await _plugin.zonedSchedule(
          id: 100 + i,
          title: 'notif_title'.tr,
          body: body,
          scheduledDate: day,
          payload: 'daily',
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId,
              'notif_channel'.tr,
              channelDescription: 'notif_channel_desc'.tr,
              color: const Color(0xFF2E4BFF),
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
      _log('scheduled $_days reminders at ${time.hour}:${time.minute}');
      await _scheduleReport(now);
    } catch (e) {
      _log('schedule failed: $e');
    }
  }

  /// "Your weekly brain report is ready", on Sunday evening, for players
  /// who played this week.
  Future<void> _scheduleReport(tz.TZDateTime now) async {
    await _plugin.cancel(id: _reportId);
    final stats = Get.isRegistered<PlayerStatsService>()
        ? Get.find<PlayerStatsService>()
        : null;
    if (stats == null) return;
    final report = WeeklyReport(stats.weekNow, stats.weekBefore);
    if (!report.hasPlay) return;
    var day = tz.TZDateTime(tz.local, now.year, now.month, now.day, 18, 30);
    while (day.weekday != DateTime.sunday || !day.isAfter(now)) {
      day = tz.TZDateTime(tz.local, day.year, day.month, day.day + 1, 18, 30);
    }
    final p = report.now.planning;
    await _plugin.zonedSchedule(
      id: _reportId,
      title: 'notif_report_title'.tr,
      body: p == null
          ? 'notif_report_body_boards'.trParams({'n': '${report.now.boards}'})
          : 'notif_report_body'.trParams({
              'n': '${report.now.boards}',
              'p': '${(p * 100).round()}',
            }),
      scheduledDate: day,
      payload: 'report',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'notif_channel'.tr,
          channelDescription: 'notif_channel_desc'.tr,
          color: const Color(0xFF2E4BFF),
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  static const _reportId = 200;

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}
