# YouTube channel: Arrow Path Puzzle

## 1. Create the channel
1. youtube.com → profile picture → **Create a channel**. To use a brand name, choose a **Brand Account** (Settings → Add or manage your channels → Create a channel). It can be managed by more than one person later.
2. **Name:** `Arrow Path Puzzle`
3. **Handle:** `@arrowpathpuzzle` (or `@arrowpathgame`). Use the same one as Instagram if it's free.
4. **Profile picture:** the app icon (512×512 from the Play listing). It's shown as a circle, so keep the logo centred.
5. **Banner:** upload `marketing/youtube/banner.png` (2560×1440, 360 KB).
   - Customisation → Branding → Banner image → Upload → Done. The preview shows the TV, desktop and phone crops.
   - The logo and text sit inside the phone-safe centre; the pictures show on desktop and TV.
   - To redo it: `flutter test --no-pub tool/reels/banner_test.dart`

## 1b. Video watermark (Customisation → Branding → Video watermark)
- Upload **`marketing/youtube/watermark.png`**: 150×150 PNG, 9 KB, the logo on a dark rounded tile, so it's readable on any frame.
- `watermark_clear.png` (transparent background) is a spare. Its white tile fades on light footage.
- **Display time:** *Entire video*.
- On desktop, viewers who hover over it and click get a **Subscribe** button.
- It shows in the regular video player (long videos), not in the Shorts feed.

## 2. Description (Customisation → Basic info → Description)

**English (835/1000 characters):**
```
🧩 Welcome to Arrow Path Puzzle, the calm but clever brain game where every level turns into a picture!

Tap the arrows in the right order. Each one slides out along its own path, but if another arrow is in the way… CRASH! 💥 Think ahead, clear the board and watch the picture appear 🎨

On this channel:
🧠 A new puzzle Short every day: can you solve it before the finger does?
😌 Satisfying, musical clears (sound on 🔊)
🏆 "Only 1% can clear this" challenges
🎨 Guess-the-picture reveals

About the game:
✔️ 200 levels and 80+ pictures to collect
✔️ Musical arrows: every board plays its own tune
✔️ Play your own photo as a puzzle
✔️ Challenge friends, daily puzzle, Zen mode and more
✔️ 14 languages · plays offline · no account needed

📲 Free on Google Play: link below
🔔 Subscribe and turn on notifications for your daily brain workout!
```

**Hindi, optional:** use *Add language* in Basic info to show this to Hindi viewers (635/1000):
```
🧩 Arrow Path Puzzle में आपका स्वागत है: एक शांत लेकिन दिमाग़ी पहेली गेम, जहाँ हर लेवल एक तस्वीर बन जाता है!

तीरों को सही क्रम में टैप करो। हर तीर अपने रास्ते से बाहर निकलता है, लेकिन रास्ते में दूसरा तीर हो तो… क्रैश! 💥 पहले सोचो, बोर्ड खाली करो और तस्वीर देखो 🎨

इस चैनल पर:
🧠 रोज़ एक नई पहेली
😌 सुकून देने वाले म्यूज़िकल क्लियर (आवाज़ चालू करें 🔊)
🏆 "सिर्फ़ 1% ही कर पाएंगे" चैलेंज

गेम में:
✔️ 200 लेवल और 80+ तस्वीरें
✔️ म्यूज़िकल तीर, अपनी फ़ोटो से पज़ल
✔️ दोस्तों को चैलेंज, रोज़ नई पहेली, ज़ेन मोड
✔️ 14 भाषाएँ · ऑफ़लाइन · अकाउंट की ज़रूरत नहीं

📲 Google Play पर मुफ़्त: लिंक नीचे
🔔 सब्सक्राइब करें और रोज़ दिमाग़ की कसरत करें!
```

## 3. Links (Customisation → Basic info → Links)
These show on your channel page and **are clickable**. (Links in Shorts descriptions and comments are not.)

| Title | URL |
|---|---|
| Play free on Google Play | `https://play.google.com/store/apps/details?id=com.shaileshpatel008.arrowpathpuzzle&referrer=utm_source%3Dyoutube%26utm_medium%3Dchannel` |
| Instagram | `https://instagram.com/arrowpathpuzzle` (your real handle) |

- **Contact email** (Basic info): `shaiileshrpatel008@gmail.com`

## 4. Keywords (YouTube Studio → Settings → Channel → Basic info → Keywords)
```
arrow path puzzle, arrow puzzle, puzzle game, brain teaser, logic puzzle, mobile game, android game, satisfying, asmr puzzle, brain game, iq test, paheli, puzzle shorts
```
- **Country:** India
- **Audience:** "No, it's not made for kids". The game is for everyone, but "made for kids" switches off comments and notifications.

## 5. Uploading the daily Shorts
- Upload the same file as the Instagram reel (`marketing/reels/NN_*.mp4`). Vertical and under 60 s, so it becomes a Short automatically.
- **Title:** hook + 1–2 hashtags. For example:
  - `Only 1% can clear this heart 💔 #puzzle #shorts`
  - `क्या आप ये पहेली सुलझा सकते हैं? #paheli #shorts`
- **Description:** the Instagram caption, ending with: `Play free: search "Arrow Path Puzzle" on Google Play (link on the channel page)`
- **Related video:** once a longer video is up (e.g. a 2-minute "How to play"), set it as the related video on every Short. It's the only clickable link a Short can have.
- **Playlists:** "Daily Puzzle Challenge", "Satisfying Clears", "Hindi Paheli"
- **Pinned comment:** `Which arrow would you tap first? 👇`
