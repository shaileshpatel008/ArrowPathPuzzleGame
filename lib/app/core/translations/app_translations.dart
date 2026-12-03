import 'dart:ui';

import 'package:get/get.dart';

import 'de_de.dart';
import 'en_us.dart';
import 'es_es.dart';
import 'fr_fr.dart';
import 'it_it.dart';
import 'pt_br.dart';

/// Every language the game speaks. To add one: create `xx_yy.dart` with the
/// same keys as `en_us.dart`, register it here and in [languages].
class AppTranslations extends Translations {
  static const fallback = Locale('en', 'US');

  /// Language code, locale and name in that language (for the picker).
  static const languages = <(String, Locale, String)>[
    ('en', Locale('en', 'US'), 'English'),
    ('es', Locale('es', 'ES'), 'Español'),
    ('pt', Locale('pt', 'BR'), 'Português'),
    ('de', Locale('de', 'DE'), 'Deutsch'),
    ('fr', Locale('fr', 'FR'), 'Français'),
    ('it', Locale('it', 'IT'), 'Italiano'),
  ];

  /// The locale to use: the player's choice, else the phone's language when
  /// we support it, else English.
  static Locale resolve(String? chosen, Locale? device) {
    for (final (code, locale, _) in languages) {
      if (code == chosen) return locale;
    }
    for (final (code, locale, _) in languages) {
      if (code == device?.languageCode) return locale;
    }
    return fallback;
  }

  @override
  Map<String, Map<String, String>> get keys => {
    'en_US': enUS,
    'es_ES': esES,
    'pt_BR': ptBR,
    'de_DE': deDE,
    'fr_FR': frFR,
    'it_IT': itIT,
  };
}
