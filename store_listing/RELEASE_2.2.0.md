# Release 2.2.0 (build 6): Google Play update checklist

Everything Play Console needs for this update, in order.

## 1. Version
`pubspec.yaml` → `version: 2.2.0+6` (versionName 2.2.0, versionCode 6).
The live version is 2.0.0 (5), so Play accepts this upload.

## 2. Build the App Bundle (on your computer)
```
flutter clean
flutter pub get
flutter build appbundle --release
```
Upload `build/app/outputs/bundle/release/app-release.aab`. It is signed with
your upload key from `android/key.properties` (never commit that file).

## 3. Play Console › Monetize › Products (do this before the release)
| Product ID | Type | Action |
|---|---|---|
| `remove_ads` | One-time | **Create and activate** (new). Suggested price: about the price of 2 hint packs |
| `plus_lifetime` | One-time | Keep active (now the only Plus option in the Shop) |
| `hints_5`, `hints_15`, `hints_40` | Consumable | Keep active |
| `theme_pack` | One-time | Keep active |
| `plus_monthly`, `plus_yearly` | Subscriptions | **Keep them** (existing subscribers keep Plus); they are just hidden in the Shop. Don't delete them |

## 4. Production › Create new release
* **Release name:** `2.2.0 (6)`
* **App bundle:** the `.aab` from step 2
* **Release notes** (paste this whole block):

```
<en-US>
Our biggest update yet! 🎉
• New arrows: ice, lock & key and bombs
• Challenge a friend: share a board and race their time
• Race your own best run on every board
• Photo Puzzle: play your own photo
• Musical arrows, Picture World and a weekly brain report
• Home-screen widget for the daily puzzle
• Share a replay video of your solve
• Remove Ads as a simple one-time purchase
• Friendlier first levels
• Now in 14 languages, including Japanese, Korean and Hindi
</en-US>
<es-ES>
¡Nuestra mayor actualización! 🎉
• Nuevas flechas: hielo, candado y llave, y bombas
• Reta a un amigo: comparte un tablero y supera su tiempo
• Compite contra tu mejor partida en cada tablero
• Puzle de foto: juega con tu propia foto
• Flechas musicales, Mundo de dibujos e informe semanal
• Widget del reto diario
• Comparte un vídeo de tu partida
• Quitar anuncios con un único pago
• Primeros niveles más fáciles
</es-ES>
<pt-BR>
Nossa maior atualização! 🎉
• Novas setas: gelo, cadeado e chave, e bombas
• Desafie um amigo: compartilhe um tabuleiro e bata o tempo dele
• Corra contra sua melhor partida em cada tabuleiro
• Quebra-cabeça de foto: jogue com a sua foto
• Setas musicais, Mundo de desenhos e relatório semanal
• Widget do desafio diário
• Compartilhe um vídeo da sua partida
• Remover anúncios com um único pagamento
• Primeiros níveis mais amigáveis
</pt-BR>
<de-DE>
Unser größtes Update! 🎉
• Neue Pfeile: Eis, Schloss & Schlüssel und Bomben
• Freund herausfordern: Brett teilen und seine Zeit schlagen
• Tritt auf jedem Brett gegen deine Bestzeit an
• Foto-Puzzle: spiel dein eigenes Foto
• Musikalische Pfeile, Bilderwelt und Wochenbericht
• Widget für das Tagesrätsel
• Teile ein Video deiner Lösung
• Werbung entfernen als einmaliger Kauf
• Freundlichere erste Level
</de-DE>
<fr-FR>
Notre plus grosse mise à jour ! 🎉
• Nouvelles flèches : glace, cadenas et clé, bombes
• Défier un ami : partage un plateau et bats son temps
• Affronte ta meilleure partie sur chaque plateau
• Puzzle photo : joue avec ta propre photo
• Flèches musicales, Monde des images et bilan hebdo
• Widget du défi du jour
• Partage une vidéo de ta partie
• Supprimer les pubs en un seul achat
• Premiers niveaux plus accessibles
</fr-FR>
<it-IT>
Il nostro aggiornamento più grande! 🎉
• Nuove frecce: ghiaccio, lucchetto e chiave, bombe
• Sfida un amico: condividi una griglia e batti il suo tempo
• Sfida la tua partita migliore su ogni griglia
• Puzzle foto: gioca con la tua foto
• Frecce musicali, Mondo dei disegni e report settimanale
• Widget della sfida del giorno
• Condividi un video della tua partita
• Rimuovi pubblicità con un unico acquisto
• Primi livelli più semplici
</it-IT>
<tr-TR>
Artık Türkçe! 🎉
• Yeni oklar: buz, kilit ve anahtar, bomba
• Arkadaşına meydan oku: tahtayı paylaş, süresini geç
• Her tahtada kendi rekorunla yarış
• Fotoğraf Bulmacası: kendi fotoğrafını oyna
• Müzikli oklar, Resim Dünyası ve haftalık rapor
• Günlük bulmaca widget'ı
• Çözüm videonu paylaş
• Tek seferlik ödemeyle reklamları kaldır
• Daha kolay ilk bölümler
</tr-TR>
<id>
Sekarang dalam Bahasa Indonesia! 🎉
• Panah baru: es, gembok & kunci, dan bom
• Tantang teman: bagikan papan dan kalahkan waktunya
• Adu cepat dengan rekormu di setiap papan
• Teka-teki Foto: mainkan fotomu sendiri
• Panah musik, Dunia Gambar, dan laporan mingguan
• Widget teka-teki harian
• Bagikan video penyelesaianmu
• Hapus Iklan dengan sekali bayar
• Level awal yang lebih ramah
</id>
<vi>
Đã có tiếng Việt! 🎉
• Mũi tên mới: băng, khóa & chìa khóa và bom
• Thách đấu bạn bè: chia sẻ bàn chơi và vượt thời gian của họ
• Đua với kỷ lục của bạn trên mọi bàn
• Câu đố ảnh: chơi với ảnh của bạn
• Mũi tên âm nhạc, Thế giới tranh và báo cáo hằng tuần
• Tiện ích câu đố hằng ngày
• Chia sẻ video lời giải
• Gỡ quảng cáo chỉ với một lần trả
• Các màn đầu dễ chịu hơn
</vi>
<ru-RU>
Теперь на русском языке! 🎉
• Новые стрелки: лёд, замок с ключом и бомбы
• Вызов другу: отправь поле и обгони его время
• Соревнуйся со своим рекордом на любом поле
• Фото-головоломка: играй своим фото
• Музыкальные стрелки, Мир картинок и недельный отчёт
• Виджет с задачей дня
• Делись видео прохождения
• Отключение рекламы одной покупкой
• Более дружелюбные первые уровни
</ru-RU>
<hi-IN>
अब हिन्दी में! 🎉
• नए तीर: बर्फ़, ताला-चाबी और बम
• दोस्त को चुनौती: बोर्ड शेयर करें और उनका समय हराएँ
• हर बोर्ड पर अपने रिकॉर्ड से रेस करें
• फ़ोटो पहेली: अपनी फ़ोटो से खेलें
• संगीत वाले तीर, तस्वीरों की दुनिया और साप्ताहिक रिपोर्ट
• दैनिक पहेली विजेट
• अपने हल का वीडियो शेयर करें
• एक बार भुगतान में विज्ञापन हटाएँ
• आसान शुरुआती लेवल
</hi-IN>
<ja-JP>
日本語に対応しました！🎉
• 新しい矢印：氷、鍵と錠、爆弾
• フレンドに挑戦：盤面を送ってタイム勝負
• どの盤面でも自己ベストと競争
• フォトパズル：自分の写真で遊べる
• ミュージカル矢印、ピクチャーワールド、週間レポート
• デイリーパズルのウィジェット
• クリア動画をシェア
• 広告削除を1回払いで
• 最初のレベルをやさしく
</ja-JP>
<ko-KR>
이제 한국어를 지원해요! 🎉
• 새로운 화살표: 얼음, 자물쇠와 열쇠, 폭탄
• 친구에게 도전: 보드를 공유하고 기록 대결
• 모든 보드에서 내 최고 기록과 경쟁
• 사진 퍼즐: 내 사진으로 플레이
• 뮤지컬 화살표, 그림 세상, 주간 리포트
• 데일리 퍼즐 위젯
• 클리어 영상 공유
• 광고 제거를 1회 결제로
• 더 쉬워진 첫 레벨
</ko-KR>
<zh-TW>
現在支援繁體中文！🎉
• 新箭頭：冰凍、鎖與鑰匙、炸彈
• 挑戰好友：分享棋盤，打破他的紀錄
• 每一盤都能挑戰自己的最佳紀錄
• 照片謎題：用你的照片來玩
• 音樂箭頭、圖畫世界與每週報告
• 每日謎題小工具
• 分享通關影片
• 一次付清即可移除廣告
• 更友善的前幾關
</zh-TW>
```

Tip: roll out to 20% first, check Android vitals and Crashlytics for a day
or two, then go to 100%.

## 5. Main store listing
Copy from `store_listing/listing.md` (English) and
`store_listing/translations/*.md` (es-ES, pt-BR, de-DE, fr-FR, it-IT, plus the
new tr-TR, id, vi, ru-RU, hi-IN, ja-JP, ko-KR, zh-TW). For a new language, open
Main store listing → Manage translations → Add your own translations, tick the
language, then paste its title, short and full description:
* **App name:** suggested `Arrow Path: Escape Puzzle` (optional: you can keep
  `Arrow Path Puzzle`). Each translation file has a localized title.
* **Short description** and **Full description**: updated with the new features
  and the one-time prices (subscription wording removed).
* **Phone screenshots:** replace all with `store_listing/screenshots/01…08`
  (the same images work for every language).
* **Tablet screenshots** (7-inch and 10-inch): `store_listing/tablet/01…05`.
* **Feature graphic** and **icon**: unchanged.

## 6. App content (policy) — what changed
* **Permissions:** no new permissions. Photo Puzzle uses Android's own photo
  picker (no storage/media permission); the widget needs none.
* **Data safety:** no change needed. Photos never leave the phone (only a
  tiny colour grid is kept on the device) and challenge links contain only a
  board code and a time. See `docs/PLAY_POLICY_CHECKLIST.md`.
* **Privacy policy:** already updated (Photo Puzzle + challenge links) and
  live at https://shaileshpatel008.github.io/ArrowPathPuzzleGame/privacy.html
* **Ads declaration / content rating / target audience:** unchanged.
* **In-app products in the listing:** still "contains ads" and "in-app
  purchases".

## 7. Website (GitHub Pages)
`docs/c.html` (the challenge link page) is pushed. Check it opens:
https://shaileshpatel008.github.io/ArrowPathPuzzleGame/c.html?c=L5.40
If you see a 404, turn on Settings › Pages › Deploy from branch `main`,
folder `/docs` in the GitHub repository.

## 8. Test before 100% rollout (internal testing track is easiest)
- [ ] Shop: buy `remove_ads` with a license tester; banners and interstitials stop
- [ ] Out of hints: the AD badge on Hint plays a video and gives the hint
- [ ] Challenge: finish a board → Challenge → open the link on another phone
- [ ] Photo Puzzle: pick a photo, solve it, the photo is revealed
- [ ] Widget: Settings → Add daily widget; tap it opens the daily puzzle
- [ ] Share → Share video works (WhatsApp)
- [ ] Musical arrows sound right; can be turned off in Settings
- [ ] Levels 1–20 show "Warm-up" with no hearts
