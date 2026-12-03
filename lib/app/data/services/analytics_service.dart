import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

/// Firebase Analytics + Crashlytics behind one small, crash-proof API.
///
/// Firebase is optional: without `android/app/google-services.json` the
/// app builds and runs normally and every call here does nothing. Event
/// names follow Google Analytics' recommended games events, so they can be
/// marked as key events and imported into Google Ads as conversions:
///
/// * `tutorial_begin`, `tutorial_complete`: onboarding
/// * `level_start`, `level_end` (success 1/0): every board in every mode
/// * `daily_solved`, `post_score` (Weekly Cup), `unlock_achievement`
/// * `spend_virtual_currency` / `earn_virtual_currency`: hints
/// * `view_paywall`, `paywall_checkout`, `purchase_success`: Plus funnel
///   (Play purchases are also logged automatically as `in_app_purchase`)
/// * `share`, `notification_open`, `select_theme`, `select_language`
class AnalyticsService extends GetxService {
  /// The service when registered (null in tests and before start-up).
  static AnalyticsService? get maybe => Get.isRegistered<AnalyticsService>()
      ? Get.find<AnalyticsService>()
      : null;

  FirebaseAnalytics? _analytics;
  FirebaseCrashlytics? _crashlytics;

  bool get enabled => _analytics != null;

  void _log(String m) {
    if (kDebugMode) debugPrint('[Analytics] $m');
  }

  /// Starts Firebase. Never throws.
  Future<AnalyticsService> init() async {
    try {
      await Firebase.initializeApp().timeout(const Duration(seconds: 8));
      _analytics = FirebaseAnalytics.instance;
      _crashlytics = FirebaseCrashlytics.instance;
      // Crash reports only from real players, never from debug builds.
      await _crashlytics!.setCrashlyticsCollectionEnabled(!kDebugMode);
      final previousFlutter = FlutterError.onError;
      FlutterError.onError = (details) {
        previousFlutter?.call(details);
        _crashlytics?.recordFlutterError(details);
      };
      final previousPlatform = PlatformDispatcher.instance.onError;
      PlatformDispatcher.instance.onError = (error, stack) {
        _crashlytics?.recordError(error, stack, fatal: true);
        return previousPlatform?.call(error, stack) ?? true;
      };
      _log('Firebase ready');
    } catch (e) {
      _analytics = null;
      _crashlytics = null;
      _log('Firebase not configured, analytics off ($e)');
    }
    return this;
  }

  /// Google consent mode v2. [personalizedAds] is false when the player
  /// declined personalised ads (EEA/UK consent form).
  Future<void> setAdConsent({required bool personalizedAds}) => _guard(
    () => _analytics!.setConsent(
      analyticsStorageConsentGranted: true,
      adStorageConsentGranted: personalizedAds,
      adUserDataConsentGranted: personalizedAds,
      adPersonalizationSignalsConsentGranted: personalizedAds,
    ),
  );

  Future<void> _guard(Future<void> Function() f) async {
    if (_analytics == null) return;
    try {
      await f();
    } catch (e) {
      _log('failed: $e');
    }
  }

  /// Any event. Parameter values must be strings or numbers.
  Future<void> event(String name, [Map<String, Object>? params]) {
    if (kDebugMode) _log('$name ${params ?? ''}');
    return _guard(() => _analytics!.logEvent(name: name, parameters: params));
  }

  Future<void> screen(String name) =>
      _guard(() => _analytics!.logScreenView(screenName: name));

  Future<void> userProperty(String name, String? value) =>
      _guard(() => _analytics!.setUserProperty(name: name, value: value));

  /// Breadcrumb attached to the next crash report.
  void breadcrumb(String message) {
    try {
      _crashlytics?.log(message);
    } catch (_) {}
  }

  // ----- Game events -----------------------------------------------------------

  Future<void> levelStart({
    required String mode,
    required String level,
    required String shape,
    required int size,
    required int arrows,
  }) => event('level_start', {
    'level_name': level,
    'mode': mode,
    'shape': shape,
    'board_size': size,
    'arrows': arrows,
  });

  Future<void> levelEnd({
    required String mode,
    required String level,
    required bool success,
    required int seconds,
    required int crashes,
    required int hints,
    int stars = 0,
  }) => event('level_end', {
    'level_name': level,
    'mode': mode,
    'success': success ? 1 : 0,
    'seconds': seconds,
    'crashes': crashes,
    'hints': hints,
    'stars': stars,
  });

  Future<void> hintSpent(String where) => event('spend_virtual_currency', {
    'virtual_currency_name': 'hint',
    'value': 1,
    'item_name': where,
  });

  Future<void> hintEarned(String source, int count) => event(
    'earn_virtual_currency',
    {'virtual_currency_name': 'hint', 'value': count, 'source': source},
  );
}
