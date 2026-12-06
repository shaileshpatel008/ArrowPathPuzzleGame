# Release 2.3.0 (build 7): Google Play update

## 1. Version
`pubspec.yaml` → `version: 2.3.0+7` (versionName 2.3.0, versionCode 7).
Any earlier upload (2.2.0 / build 6) has a lower code, so Play accepts this one.

## 2. Build the App Bundle (on your computer, with your upload key)
```
flutter clean
flutter pub get
flutter build appbundle --release
```
Upload `build/app/outputs/bundle/release/app-release.aab`.

## 3. What changed since 2.2.0
* 8 new languages: Japanese, Korean, Chinese (Traditional), Russian, Turkish,
  Indonesian, Hindi and Vietnamese (14 in total).
* Language picker in a two-column grid.
* Fix: opening the game from the home-screen widget after the app was closed
  could crash.
* No new permissions, products or data collection, so Data safety and the
  content rating questionnaire need no changes.

## 4. Store listing
Add the new languages under Main store listing → Manage translations → Add
your own translations. Paste the title, short and full description from
`store_listing/translations/` (ja-JP, ko-KR, zh-TW, ru-RU, tr-TR, id, vi, hi-IN).
Screenshots stay the same.

## 5. Release notes
* **Release name:** `2.3.0 (7)`
* If **2.2.0 was already live**, paste the block below.
* If 2.2.0 **never reached players**, paste the bigger block from
  `RELEASE_2.2.0.md` instead (it lists all the 2.2 features and the new
  languages).

```
<en-US>
• Now in 14 languages! New: Japanese, Korean, Chinese, Russian, Turkish, Indonesian, Hindi and Vietnamese
• Easier language picker
• Fixed a crash when opening the game from the home-screen widget
• Small improvements and fixes
</en-US>
<es-ES>
• ¡Ahora en 14 idiomas! Nuevos: japonés, coreano, chino, ruso, turco, indonesio, hindi y vietnamita
• Selector de idioma más cómodo
• Corregido un cierre al abrir el juego desde el widget
• Pequeñas mejoras y correcciones
</es-ES>
<pt-BR>
• Agora em 14 idiomas! Novos: japonês, coreano, chinês, russo, turco, indonésio, hindi e vietnamita
• Seletor de idioma mais fácil
• Corrigido um fechamento ao abrir o jogo pelo widget
• Pequenas melhorias e correções
</pt-BR>
<de-DE>
• Jetzt in 14 Sprachen! Neu: Japanisch, Koreanisch, Chinesisch, Russisch, Türkisch, Indonesisch, Hindi und Vietnamesisch
• Einfachere Sprachauswahl
• Absturz beim Öffnen über das Widget behoben
• Kleine Verbesserungen und Fehlerbehebungen
</de-DE>
<fr-FR>
• Disponible en 14 langues ! Nouveau : japonais, coréen, chinois, russe, turc, indonésien, hindi et vietnamien
• Choix de la langue plus simple
• Correction d’un plantage à l’ouverture depuis le widget
• Petites améliorations et corrections
</fr-FR>
<it-IT>
• Ora in 14 lingue! Nuove: giapponese, coreano, cinese, russo, turco, indonesiano, hindi e vietnamita
• Scelta della lingua più semplice
• Risolto un arresto all’apertura dal widget
• Piccoli miglioramenti e correzioni
</it-IT>
<tr-TR>
• Artık 14 dilde! Yeni: Japonca, Korece, Çince, Rusça, Türkçe, Endonezce, Hintçe ve Vietnamca
• Daha kolay dil seçimi
• Widget'tan açarken oluşan çökme giderildi
• Küçük iyileştirmeler ve düzeltmeler
</tr-TR>
<id>
• Kini dalam 14 bahasa! Baru: Jepang, Korea, Mandarin, Rusia, Turki, Indonesia, Hindi, dan Vietnam
• Pemilih bahasa yang lebih mudah
• Perbaikan aplikasi tertutup saat dibuka dari widget
• Peningkatan dan perbaikan kecil
</id>
<vi>
• Đã có 14 ngôn ngữ! Mới: tiếng Nhật, Hàn, Trung, Nga, Thổ Nhĩ Kỳ, Indonesia, Hindi và tiếng Việt
• Chọn ngôn ngữ dễ hơn
• Sửa lỗi văng khi mở trò chơi từ tiện ích
• Cải thiện và sửa lỗi nhỏ
</vi>
<ru-RU>
• Теперь на 14 языках! Новые: японский, корейский, китайский, русский, турецкий, индонезийский, хинди и вьетнамский
• Удобный выбор языка
• Исправлен вылет при запуске из виджета
• Небольшие улучшения и исправления
</ru-RU>
<hi-IN>
• अब 14 भाषाओं में! नई: जापानी, कोरियाई, चीनी, रूसी, तुर्की, इंडोनेशियाई, हिन्दी और वियतनामी
• भाषा चुनना अब आसान
• विजेट से गेम खोलने पर होने वाला क्रैश ठीक किया
• छोटे सुधार और फ़िक्स
</hi-IN>
<ja-JP>
• 14言語に対応！日本語、韓国語、中国語、ロシア語、トルコ語、インドネシア語、ヒンディー語、ベトナム語を追加
• 言語の選択がかんたんに
• ウィジェットから起動したときの強制終了を修正
• 細かな改善と修正
</ja-JP>
<ko-KR>
• 이제 14개 언어 지원! 일본어, 한국어, 중국어, 러시아어, 터키어, 인도네시아어, 힌디어, 베트남어 추가
• 더 쉬워진 언어 선택
• 위젯으로 게임을 열 때 종료되던 문제 수정
• 작은 개선 및 수정
</ko-KR>
<zh-TW>
• 現在支援 14 種語言！新增日文、韓文、中文、俄文、土耳其文、印尼文、印地文和越南文
• 更方便的語言選擇
• 修正從主畫面小工具開啟遊戲時的當機問題
• 細部改進與修正
</zh-TW>
```

## 6. Test before rolling out
* Settings → Language: pick 日本語, हिन्दी and Русский; check Home, a game
  and the Shop.
* Close the app fully, then tap the home-screen widget: the daily puzzle opens.
* Roll out to 20% first, check Android vitals and Crashlytics for a day, then 100%.
