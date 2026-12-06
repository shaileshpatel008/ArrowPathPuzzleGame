import 'dart:ui';

import 'package:get/get.dart';

import 'de_de.dart';
import 'en_us.dart';
import 'es_es.dart';
import 'fr_fr.dart';
import 'hi_in.dart';
import 'id_id.dart';
import 'it_it.dart';
import 'ja_jp.dart';
import 'ko_kr.dart';
import 'pt_br.dart';
import 'ru_ru.dart';
import 'tr_tr.dart';
import 'vi_vn.dart';
import 'zh_tw.dart';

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
    ('tr', Locale('tr', 'TR'), 'Türkçe'),
    ('id', Locale('id', 'ID'), 'Bahasa Indonesia'),
    ('vi', Locale('vi', 'VN'), 'Tiếng Việt'),
    ('ru', Locale('ru', 'RU'), 'Русский'),
    ('hi', Locale('hi', 'IN'), 'हिन्दी'),
    ('ja', Locale('ja', 'JP'), '日本語'),
    ('ko', Locale('ko', 'KR'), '한국어'),
    ('zh', Locale('zh', 'TW'), '繁體中文'),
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
    'tr_TR': trTR,
    'id_ID': idID,
    'vi_VN': viVN,
    'ru_RU': ruRU,
    'hi_IN': hiIN,
    'ja_JP': jaJP,
    'ko_KR': koKR,
    'zh_TW': zhTW,
  };
}
