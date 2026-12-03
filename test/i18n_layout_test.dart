// ignore_for_file: unawaited_futures
import 'package:arrowpathpuzzle/app/core/translations/app_translations.dart';
import 'package:arrowpathpuzzle/app/data/models/level_result.dart';
import 'package:arrowpathpuzzle/app/modules/shell/controllers/shell_controller.dart';
import 'package:arrowpathpuzzle/app/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'helpers/test_app.dart';

/// Longer languages must still fit on a small phone (no overflow errors).
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadFonts();
  });
  tearDown(Get.reset);

  Future<void> pumpFor(WidgetTester t, int ms) async {
    for (var i = 0; i < ms ~/ 100; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  for (final (code, locale, _) in AppTranslations.languages) {
    testWidgets('screens fit in $code', (t) async {
      t.view.physicalSize = const Size(360, 720) * 3;
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await setupServices();
      await t.pumpWidget(app(Routes.shell, locale: locale));
      await pumpFor(t, 800);
      final shell = Get.find<ShellController>();
      for (final tab in ShellTab.values) {
        shell.select(tab);
        await pumpFor(t, 700);
        expect(t.takeException(), isNull, reason: '$code $tab');
      }
      for (final route in [
        Routes.settings,
        Routes.daily,
        Routes.store,
        Routes.plus,
        Routes.themes,
      ]) {
        Get.toNamed<void>(route);
        await pumpFor(t, 900);
        expect(t.takeException(), isNull, reason: '$code $route');
        Get.back<void>();
        await pumpFor(t, 600);
      }
      Get.toNamed<void>(Routes.game, arguments: const GameArgs.timed(0));
      await pumpFor(t, 1200);
      expect(t.takeException(), isNull, reason: '$code game');
      await t.pumpWidget(const SizedBox());
      await pumpFor(t, 3000);
    });
  }
}
