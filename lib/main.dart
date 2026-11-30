import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app.dart';
import 'app/bindings/initial_binding.dart';

Future<void> main() async {
  await runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // Never let an unexpected error close the app; log it instead.
    FlutterError.onError = FlutterError.presentError;
    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint('Uncaught error: $error\n$stack');
      return true;
    };

    try {
      // Phones stay in portrait; tablets and foldables may rotate (Android 16
      // ignores orientation locks on large screens anyway).
      final views = PlatformDispatcher.instance.views;
      final view = views.isEmpty ? null : views.first;
      final shortest = view == null
          ? 0.0
          : view.physicalSize.shortestSide / view.devicePixelRatio;
      if (shortest > 0 && shortest < 600) {
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
        ]);
      }
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    } catch (e) {
      debugPrint('System UI setup failed: $e');
    }

    await InitialBinding.initServices();
    runApp(const ArrowPathApp());
  }, (error, stack) => debugPrint('Uncaught zone error: $error\n$stack'));
}
