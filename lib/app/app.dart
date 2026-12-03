import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';

import 'config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'core/translations/app_translations.dart';
import 'data/services/settings_service.dart';
import 'data/services/update_service.dart';
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';
import 'data/services/analytics_service.dart';

class ArrowPathApp extends StatelessWidget {
  const ArrowPathApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsService>();
    return Obx(() {
      final skin = settings.skin;
      SystemChrome.setSystemUIOverlayStyle(AppTheme.overlay(skin));
      return GetMaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(skin),
        translations: AppTranslations(),
        locale: AppTranslations.resolve(
          settings.languageCode.value,
          Get.deviceLocale,
        ),
        fallbackLocale: AppTranslations.fallback,
        supportedLocales: [for (final l in AppTranslations.languages) l.$2],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        initialRoute: AppPages.initial,
        getPages: AppPages.pages,
        defaultTransition: Transition.fadeIn,
        routingCallback: (routing) {
          final route = routing?.current;
          if (route != null && route.isNotEmpty) {
            unawaited(
              AnalyticsService.maybe?.screen(route.replaceAll('/', '')),
            );
          }
          // Check for Play updates whenever the player lands on the tabs.
          if (routing?.current == Routes.shell &&
              Get.isRegistered<UpdateService>()) {
            Future<void>.delayed(
              const Duration(milliseconds: 900),
              Get.find<UpdateService>().onHomeVisible,
            );
          }
        },
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          // Respect the system font size, but keep boards and grids usable.
          maxScaleFactor: 1.3,
          child: child ?? const SizedBox.shrink(),
        ),
      );
    });
  }
}
