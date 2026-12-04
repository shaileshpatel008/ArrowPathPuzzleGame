import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import 'progress_service.dart';

/// Keeps the home-screen widget (today's puzzle, streak) up to date: the
/// app sends the facts and the texts in the player's language; the widget
/// works out "solved today" itself so it is right after midnight too.
class WidgetService extends GetxService with WidgetsBindingObserver {
  WidgetService(this._progress);

  static const _channel = MethodChannel('arrowpath/widget');

  static WidgetService? get maybe =>
      Get.isRegistered<WidgetService>() ? Get.find<WidgetService>() : null;

  final ProgressService _progress;

  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  WidgetService init() {
    if (!_supported) return this;
    WidgetsBinding.instance.addObserver(this);
    ever<Set<String>>(_progress.dailySolved, (_) => unawaited(refresh()));
    unawaited(refresh());
    return this;
  }

  /// Latest daily solved, as yyyy-MM-dd (keys sort by date).
  String? get lastSolved {
    if (_progress.dailySolved.isEmpty) return null;
    return (_progress.dailySolved.toList()..sort()).last;
  }

  Map<String, Object?> get payload => {
    'solved': lastSolved,
    'streak': _progress.currentStreak,
    'title': 'widget_title'.tr,
    'ready': 'widget_ready'.tr,
    'done': 'widget_done'.tr,
    'play': 'widget_play'.tr,
    'open': 'widget_open'.tr,
    'streakText': 'widget_streak'.trParams({'n': '{n}'}),
  };

  Future<void> refresh() async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('update', payload);
    } on MissingPluginException {
      // Older build without the widget.
    } catch (e) {
      debugPrint('[Widget] $e');
    }
  }

  /// Asks the launcher to add the widget. False when the phone can't, so
  /// the caller can explain how to add it by hand.
  Future<bool> pin() async {
    if (!_supported) return false;
    try {
      await refresh();
      return await _channel.invokeMethod<bool>('pin') ?? false;
    } catch (e) {
      debugPrint('[Widget] pin: $e');
      return false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) unawaited(refresh());
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}
