# Arrow Path Puzzle

Long, bendy arrows on shaped boards: tap one and it slides out along its own
path. Clear the board to reveal a picture for your Shape Album.
Flutter + GetX, AdMob (with UMP consent), Google Play Billing and Google Play
Games Services (Weekly Cup leaderboard, achievements, cloud backup).

**v2 features:** 200 shape levels (7×7 up to 24×24), Daily, Endless, Zen
(no hearts), Timed and the Weekly Star Cup; hint glow, press-and-hold aim,
undo, zoom with mini-map, "colour by direction"; Shape Album with seasonal
packs all year round (Sweetheart, Bloom, Ocean, Sunshine, Space, Harvest,
Festival of Lights, Holiday); share card (WhatsApp, Instagram…); brain stats and
achievements; phone and tablet layouts (side rail, two-panel game).

**v2.2 features:** ice, lock-and-key and bomb arrows; Challenge a friend
(links + codes) and a ghost race against your own best; Photo Puzzle (your
own photo as a board, revealed as pixel art); musical arrows; Picture World
in the Album; weekly brain report (+ Sunday notification); home-screen
widget; replay video sharing; one-time Remove Ads; no hearts on levels 1–20.

- **Package:** `com.shaileshpatel008.arrowpathpuzzle`
- **Flutter:** 3.47 or newer (built and tested on 3.50.1) · **Dart:** 3.13+ · **minSdk:** 24 · **targetSdk:** Flutter default (latest)

---

## 1. Run it

```bash
flutter pub get
flutter run            # debug: always uses Google TEST ads
flutter test           # engine, streak and screen tests
```

The game works fully offline. The shop shows prices only when the app was
installed from Google Play (internal testing track) and the products exist
in Play Console (see section 4).

## 2. Folder structure (GetX pattern)

```
lib/
├─ main.dart                      # boot: orientation, edge-to-edge, services
└─ app/
   ├─ app.dart                    # GetMaterialApp, theme, translations
   ├─ bindings/initial_binding.dart   # all permanent services, in order
   ├─ config/                     # ⚙️ everything you edit before release
   │  ├─ app_config.dart          # name, URLs, gameplay tuning
   │  ├─ ad_config.dart           # AdMob unit IDs + frequency rules
   │  ├─ games_config.dart        # Play Games leaderboard + achievement IDs
   │  └─ iap_config.dart          # Play product IDs
   ├─ core/
   │  ├─ constants/storage_keys.dart
   │  ├─ theme/                   # 6 skins, AppPalette (ThemeExtension), AppTheme
   │  ├─ translations/            # GetX .tr strings (en_US)
   │  ├─ utils/day.dart           # calendar-day maths
   │  └─ widgets/                 # Pressable, AppButton, sheets, confetti, painters…
   ├─ data/
   │  ├─ game/                    # pure Dart engine: long arrows, shapes, generator, levels, events
   │  ├─ models/                  # GameArgs, LevelResult, StreakState, PlayerStats
   │  └─ services/                # GetxServices: storage, settings, progress,
   │                              # wallet, audio, consent, ads, iap, platform, lifecycle,
   │                              # player stats (album, brain stats), play games
   ├─ modules/                    # one folder per screen: bindings/ controllers/ views/
   │  ├─ splash  onboarding  shell  home  levels  game  result
   │  └─ album  profile  daily  themes  settings  store  plus  update
   └─ routes/                     # app_routes.dart + app_pages.dart
assets/  audio (generated SFX + music loop) · branding (icon, splash) · fonts (OFL)
docs/    Play policy checklist + GitHub Pages site (privacy.html, terms.html)
store_listing/  512px icon, 1024x500 feature graphic, listing texts
```

## 3. AdMob setup

1. Create the app in AdMob, then 3 ad units: **Banner**, **Interstitial**, **Rewarded**.
2. Paste the unit IDs in `lib/app/config/ad_config.dart`.
3. Replace the **App ID** (currently Google's test ID) in
   `android/app/src/main/AndroidManifest.xml` and `ios/Runner/Info.plist`.
4. AdMob › **Privacy & messaging**: create a **GDPR** message (and a US
   states message). The app shows it automatically through UMP and adds a
   *Privacy & ad choices* row in Settings when required.
5. Add your phone as a test device (`AdConfig.testDeviceIds`) while testing
   release builds.

Debug builds always use Google's test units, and so do release builds until
you replace the `XXXX` placeholders, so you can't get an invalid-traffic strike by accident.

**Where ads appear (option B flow)**

| Player | Ads |
|---|---|
| Levels 1-5 | none at all |
| Level 6+ (free player) | interstitial after every 3rd **won** level (≥ 90 s apart, never after a loss, never mid-level) · optional rewarded ads (+1 hint / +1 heart) · banner on the Levels list only |
| Plus member | no ads |

With the defaults, the first interstitial appears when you leave the win
screen of **level 7** (levels 5, 6, 7 = 3 wins counted once ads switch on at
level 5). The banner shows on the Levels tab as soon as level 5 is cleared.
Level 15's win shows the one-time Plus offer instead of an ad.
Change `AppConfig.freeLevelsWithoutAds` to move the start. Run
`flutter run` and look for `[Ads]` lines in the
console to see consent, loading and the interstitial counter.

If the consent check fails (always the case with Google's *test* App ID,
or before you publish a consent message in AdMob), ads are still served
but as **non-personalised** ads.

## 4. Google Play Billing setup

Play Console › your app › **Monetize › Products**

| Type | Product ID | Gives |
|---|---|---|
| In-app (consumable) | `hints_5`, `hints_15`, `hints_40` | 5 / 15 / 40 hints |
| In-app (one-time) | `theme_pack` | Forest + Neon + future themes |
| In-app (one-time) | `remove_ads` | No interstitials or banners (rewarded hint videos stay optional) |
| In-app (one-time) | `plus_lifetime` | Plus forever |
| Subscription | `plus_monthly` (1 base plan, monthly, auto-renewing) | Plus *(hidden, see below)* |
| Subscription | `plus_yearly` (1 base plan, yearly, auto-renewing) | Plus *(hidden, see below)* |

**Simple pricing (v2.2):** the Shop shows only **Remove Ads**, hint packs
and **Plus Lifetime** (all one-time). The subscriptions are hidden with
`AppConfig.showSubscriptions = false`; existing subscribers keep Plus and
can still manage it in Google Play. Set it to `true` to show them again.
You only need `remove_ads`, `plus_lifetime`, the three hint packs and
`theme_pack` active in Play Console.

Then:
1. Upload a signed **App Bundle** to the **Internal testing** track (billing
   only works for builds installed from Play).
2. Settings › **License testing**: add tester Gmail accounts (test purchases
   are free, and subscriptions renew every few minutes).
3. Install from the internal-testing link and try the Shop.

How purchases flow is documented in `lib/app/data/services/iap_service.dart`.
Purchases are acknowledged with `completePurchase` (Play refunds anything
that isn't acknowledged within 3 days), consumables are credited exactly once,
and owned items and subscriptions are re-read from Play on every launch.

**Before you scale:** replace `LocalPurchaseVerifier` with server-side
verification (Google Play Developer API). See `purchase_verifier.dart`.

## 4a. Play Games Services (Weekly Cup, achievements, cloud backup)

The game runs fine without this; the Profile screen then shows
"Connect Play Games" and nothing is sent anywhere. To switch it on:

1. Play Console → **Grow users → Play Games Services → Setup and management →
   Configuration**: create the Play Games project and link the app (add an
   Android OAuth credential for the upload key and the Play app-signing key).
2. The numeric **Project ID** is in
   `android/app/src/main/res/values/games-ids.xml` (currently `821012434043`)
   and the `com.google.android.gms.games.APP_ID` meta-data in
   `AndroidManifest.xml` points at it.
3. **Leaderboards:** create *Weekly Star Cup* (format Time, smaller is better)
   and *Endless best run* (Numeric, larger is better).
4. **Achievements:** create the 8 achievements listed in
   `lib/app/config/games_config.dart` (First picture, Flawless 10, Week streak,
   Zen master, Speedster, Collector, Century, Big thinker).
5. Every id (`CgkI…`) is in `games_config.dart` (already filled in).
6. Turn on **Saved games** in the Play Games configuration (cloud backup).
7. Add testers under Play Games → Testers and publish the configuration.

Every Play Games call is guarded with a timeout and only happens after the
player taps "Connect Play Games", so a missing or wrong setup can never
crash the game.

## 4c. Firebase Analytics & Crashlytics (for Google Ads conversions)

Firebase is optional: the app builds and runs without it. To switch it on:

1. https://console.firebase.google.com → **Add project** → choose the
   existing Google Cloud project **Arrow Path Puzzle Game** (keeps Play Games,
   Firebase and Ads together) → enable Google Analytics.
2. **Add app → Android**, package `com.shaileshpatel008.arrowpathpuzzle`,
   add the SHA-1s (debug, upload, Play app signing).
3. Download **google-services.json** into `android/app/` and rebuild. The
   Gradle build applies the Firebase plugins automatically when the file is
   there.
4. Firebase → **Project settings → Integrations**: link **Google Play**,
   **AdMob** and **Google Ads**.
5. Firebase → Analytics → **Events**: after a day of data mark these as
   **key events** and import them in Google Ads as conversions:
   `tutorial_complete`, `level_end` (success = 1), `daily_solved`,
   `in_app_purchase` (automatic), `purchase_success`.

Events logged by the game (see `lib/app/data/services/analytics_service.dart`):
`tutorial_begin/complete`, `level_start/level_end` (every mode, with mode,
level, shape, size, seconds, crashes, hints, stars), `daily_solved`,
`post_score` (Weekly Cup), `unlock_achievement`, `spend/earn_virtual_currency`
(hints), `view_paywall`, `paywall_checkout`, `purchase_success`, `share`,
`select_theme`, `select_language`, screen views. Crashlytics reports crashes
from release builds only. Consent mode v2 follows the AdMob/UMP consent.

## 4d. Languages

14 languages: English, Spanish, Portuguese (Brazil), German, French, Italian,
Turkish, Indonesian, Vietnamese, Russian, Hindi, Japanese, Korean and Chinese
(Traditional, used for every Chinese phone). The game follows the phone
language (Settings → Language to override). Japanese, Korean, Chinese and Hindi
text uses the phone's own system font, since the bundled fonts are Latin only. Strings live in
`lib/app/core/translations/`. After editing, run
`python3 tool/i18n/check_translations.py` (every key and @placeholder must
match `en_us.dart`). Translated store listings: `store_listing/translations/`.

## 4e. Daily reminder, free themes, free trials

* **Daily reminder:** local notifications for the next 7 days (default
  19:00, changeable in Settings), skipped on days the daily puzzle is
  solved. Permission is asked after the player's second win.
* **Themes:** `AppConfig.allThemesFree = true` unlocks every theme and hides
  the Theme Pack. Set it to `false` to sell themes again.
* **Plus prices and trials** always come from Play Console. Add a free trial
  in Play Console → Subscriptions → *plus_monthly / plus_yearly* → base plan
  → **Add offer → Free trial**. The app finds it automatically, shows
  "7-day free trial" and buys through it; players who already used a trial
  see the normal price.

## 4f. Difficulty, Remove Ads, AD hint, replay video

* **Difficulty tiers:** levels 1–20 Easy, 21–60 Normal, 61–140 Hard, 141+
  Expert (`LevelCatalog.tierFor`). Harder tiers fill the board more, use
  wigglier arrows and thinner lines with fewer grid dots. Daily (18×26) and
  the Weekly Cup are full rectangle mazes. Players can override the line
  width in Settings → *Line thickness*.
* **Remove Ads** (`remove_ads`): create it in Play Console as a one-time
  product. It turns off interstitials and banners; Plus members already
  see no ads at all.
* **One-tap AD hint:** with 0 hints and a rewarded video loaded, the Hint
  button shows an *AD* badge. One tap plays the video and uses the hint.
* **Replay video:** Share → *Share replay video* renders a 576×1024, 24 fps
  MP4 of the solve (arrows leaving in the player's order, then the picture
  reveal) and shares it to WhatsApp, Instagram Reels, TikTok and so on.
  Frames are drawn in Dart (`modules/result/replay_video.dart`) and encoded
  on the phone with MediaCodec (`android/.../ReplayEncoder.kt`). No extra
  permissions or plugins. If encoding fails, the picture is shared instead.

## 4g. v2.2: challenges, Photo Puzzle, widget and more

* **Friendlier start:** no hearts on campaign levels 1–20
  (`AppConfig.noHeartsUntilLevel`); the review prompt comes after 3 wins
  in a row (`reviewWinsInRow`), at most 3 times, 30 levels apart.
* **Special arrows** (`LevelCatalog.iceFrom/locksFrom/bombsFrom` = 25 / 45
  / 70): ice needs two taps; a locked arrow waits for its golden key arrow
  (a locked tap costs no heart); a bomb also clears the arrows around its
  tail. Every board stays solvable; each type is explained once with a
  sheet.
* **Challenge a friend:** a board + time packs into a short code
  (`L112.83`, `D20261204.95`, …; see `data/models/challenge.dart`). The
  result screen shares
  `https://shaileshpatel008.github.io/ArrowPathPuzzleGame/c.html?c=CODE`;
  that page (`docs/c.html`) opens `arrowpath://challenge/CODE` in the app,
  or the Play Store. Friends can also type the code on Home → Challenge.
  Challenges never change progress, streaks or the Cup.
* **Ghost race:** the fastest run on each board is kept on the device
  (`GhostService`) and shown as a thin "Your best" bar while you play.
* **Photo Puzzle:** Android's own photo picker (no storage permission). The
  photo is shrunk on the device to a 16-column colour grid; only that grid
  is kept. The board is shaped like the photo and clearing it reveals the
  photo as pixel art (result, share picture and replay video).
* **Musical arrows:** 15 marimba notes on a pentatonic scale
  (`tool/audio/make_notes.py`); Settings → *Musical arrows*.
* **Picture World** (Album) and the **weekly brain report** (Profile, plus a
  Sunday 18:30 notification for players who played that week).
* **Home-screen widget** (`DailyWidget.kt`): today's puzzle, solved or not,
  and the streak; tap to play. Settings → *Add daily widget to home screen*.

## 4b. In-app updates (Google Play)

`lib/app/data/services/update_service.dart` uses Google Play In-App Updates:

- **Normal update:** on the Home/tabs screen a sheet offers *Update now*.
  Play downloads it in the background, then the app offers *Restart now*.
  *Later* snoozes the offer for 24 h (`AppConfig.updatePromptCooldown`).
- **Old version:** if the installed version is 7+ days out of date
  (`AppConfig.forceUpdateAfterDays`), Play's full-screen update opens.
- Never shown during a level. Logs start with `[Update]`.

**How to test:** it only works for builds installed from Google Play.
1. Install the current version from your internal testing link.
2. Bump `version:` (e.g. `1.0.3+4` → `1.0.4+5`), build and upload a new release.
3. Wait until Play shows the new version (open the Play Store page for the app
   once to refresh its cache), then open the installed app and go to Home.

## 5. Release build

```bash
keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA \
  -keysize 2048 -validity 10000 -alias upload
```

Copy `android/key.properties.example` to `android/key.properties` (git-ignored) and fill it in:
```
storePassword=***
keyPassword=***
keyAlias=upload
storeFile=/Users/you/upload-keystore.jks
```

```bash
flutter build appbundle --release      # -> build/app/outputs/bundle/release/app-release.aab
```

Bump `version:` in `pubspec.yaml` (`1.0.1+2`) for every upload.

## 6. Before you publish
Work through **`docs/PLAY_POLICY_CHECKLIST.md`**. It covers the privacy policy URL,
Data safety answers, content rating, target audience, ads declaration and
subscription disclosure.

## 7. Customising
- **Name / links / tuning:** `config/app_config.dart`
- **Colours:** `core/theme/skins.dart` (each skin recolours the whole app)
- **Levels:** `data/game/level_catalog.dart` (chapters, board sizes and
  density). Levels are generated deterministically and are solvable by
  construction, and `test/level_generator_test.dart` checks all 200 of them.
- **Text / new languages:** `core/translations/` (add `xx_YY.dart` + register)
- **Icon / splash:** replace `assets/branding/*.png`, then run
  `dart run flutter_launcher_icons` and `dart run flutter_native_splash:create`

## 8. Note on Flutter 3.47+ Material deprecation
Flutter now ships Material as the separate `material_ui` package and marks
`package:flutter/material.dart` deprecated. GetX is still built on the SDK
Material library, so this app keeps using it (mixing both would break Theme
lookups). The deprecation info is silenced in `analysis_options.yaml`.
Switch the imports once GetX migrates.
