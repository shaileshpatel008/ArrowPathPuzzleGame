import 'package:arrowpathpuzzle/app/config/app_config.dart';
import 'package:arrowpathpuzzle/app/core/translations/app_translations.dart';
import 'package:arrowpathpuzzle/app/data/services/iap_service.dart';
import 'package:arrowpathpuzzle/app/data/services/wallet_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'helpers/test_app.dart';

void main() {
  tearDown(Get.reset);

  test('language follows the phone, a choice wins, unknown falls back', () {
    expect(
      AppTranslations.resolve(null, const Locale('de', 'AT')).languageCode,
      'de',
    );
    expect(
      AppTranslations.resolve(null, const Locale('pt', 'PT')).languageCode,
      'pt',
    );
    expect(
      AppTranslations.resolve('fr', const Locale('de')).languageCode,
      'fr',
    );
    expect(
      AppTranslations.resolve(null, const Locale('ja')),
      const Locale('ja', 'JP'),
    );
    // Any Chinese phone gets the Traditional Chinese text.
    expect(
      AppTranslations.resolve(null, const Locale('zh', 'HK')),
      const Locale('zh', 'TW'),
    );
    expect(
      AppTranslations.resolve(null, const Locale('sw')),
      AppTranslations.fallback,
    );
  });

  test('every language has every key and the same placeholders', () {
    final keys = AppTranslations().keys;
    final en = keys['en_US']!;
    final ph = RegExp(r'@[a-z]+');
    for (final entry in keys.entries) {
      expect(entry.value.keys.toSet(), en.keys.toSet(), reason: entry.key);
      for (final k in en.keys) {
        final a = ph.allMatches(en[k]!).map((m) => m[0]).toList()..sort();
        final b = ph.allMatches(entry.value[k]!).map((m) => m[0]).toList()
          ..sort();
        expect(b, a, reason: '${entry.key}.$k');
      }
    }
  });

  test('trial periods are read from Play offer periods', () {
    ProductDetails pd() => ProductDetails(
      id: 'x',
      title: 'x',
      description: 'x',
      price: '0',
      rawPrice: 0,
      currencyCode: 'USD',
    );
    expect(TrialOffer(pd(), 'P7D').days, 7);
    expect(TrialOffer(pd(), 'P1W').days, 7);
    expect(TrialOffer(pd(), 'P3D').days, 3);
    expect(TrialOffer(pd(), 'P1M').days, 30);
  });

  test('all themes are free during the launch promotion', () async {
    await setupServices();
    expect(AppConfig.allThemesFree, isTrue);
    expect(Get.find<WalletService>().ownsAllThemes, isTrue);
  });
}
