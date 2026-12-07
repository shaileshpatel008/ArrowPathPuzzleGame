# Arrow Path Puzzle: Instagram Reels plan

**Goal:** a daily reel for 30 days (7 Dec 2026 to 5 Jan 2027). By day 30 you want:
- 1,000+ followers
- 3 reels with 10k+ views
- a clear winner style to put money behind
- installs from Instagram showing in Play Console

**Audience:** puzzle and brain-teaser players aged 16–45. India is the main market, with Hindi and English hooks; the English reels also travel worldwide.

**Core message:** *"A calm but tricky arrow puzzle: tap the arrows in the right order and a picture appears. Free on Google Play."*

The 30 videos are in `marketing/reels/` (1080×1920, 12–14 s, with the game's own sounds).
Make more any time:
```
python3 tool/reels/make_reels.py          # all
python3 tool/reels/make_reels.py 07 14    # just some
```
New ideas are added in `tool/reels/reel_specs.dart`. Pick a board shape, a seed, a difficulty and a hook.

---

## 1. Set up the page (one evening)

1. **Create the account.** Use the Instagram app and sign up with your public email (shaiileshrpatel008@gmail.com).
   - Username, first one free: `@arrowpathpuzzle` → `@arrowpath.puzzle` → `@arrowpathgame`
   - Name field: `Arrow Path Puzzle | Brain Game` (the name field is searchable, so include "puzzle" and "brain").
2. **Switch to a professional account.** Settings → Account type and tools → Switch to professional → **Business**, category **Video Game** (or "App Page").
   - Business is needed for ads, insights and the Meta Business Suite scheduler.
3. **Profile photo:** the app icon, from `assets/` or the Play listing 512×512 icon. Keep it the same everywhere.
4. **Bio** (150 characters):
   ```
   🧩 Tap arrows in the right order. Reveal the picture.
   🧠 200 levels · 80+ pictures · daily puzzle
   👇 Free on Google Play
   ```
5. **Link:** add your Play Store link with a tracking tag, so Play Console shows installs from Instagram (Statistics → User acquisition → by UTM source):
   ```
   https://play.google.com/store/apps/details?id=com.shaileshpatel008.arrowpathpuzzle&referrer=utm_source%3Dinstagram%26utm_medium%3Dbio
   ```
6. **Facebook Page:** create one with the same name and icon, then link it (Settings → Accounts Centre). Paid ads later need this. Use **Meta Business Suite** (app or business.facebook.com) to schedule reels a week ahead.
7. **Post the launch reel first** (`launch_en.mp4`, or `launch_hi.mp4` a few hours later) and **pin it** to the top of your profile (⋯ → Pin to your profile). Then post starter reels 01, 03 and 05 so new visitors see a full profile, not an empty one. See §9 for the launch captions and the clickable Install button.
8. **Highlights:**
   - "How to play": reel 03 shared to your story.
   - "Pictures": reel-end frames.
   - "Download": a story with the link sticker.
9. **Also post the same file to:**
   - **YouTube Shorts** (channel "Arrow Path Puzzle")
   - **Facebook Reels** (tick "Share to Facebook" when posting)

   That's three times the reach for no extra work.

## 2. What works (taken from the ads you sent)

Both reference ads use the same recipe; our videos follow it with our own boards and art:

| Element | Why it works | In our reels |
|---|---|---|
| **Big hook in the first second**, one word coloured | Stops the scroll. People decide in under 1.5 s | Gold keyword: "Only **1%**…", "क्या आप ये **पहेली**…" |
| **Challenge or a question** | Viewers try to solve it in their head, so they watch longer | "Which arrow goes first?", "Rate this level 1 to 10" |
| **Finger tapping** | Shows it's a game, and how to play, without words | 👆 taps the first arrows |
| **A mistake** | Viewers comment "wrong one!", and comments push reach | Red crash with "−1 ❤" |
| **Satisfying payoff** | Watched to the end, often replayed | Fast cascade of notes, then the picture reveal |
| **Clear call to action** | Tells them where to get it | End card: "Free on Google Play · Link in bio" |

**Content mix over 30 days:**
- 40% challenge reels: "Only 1%", "Genius", "90% get stuck"
- 30% satisfying/ASMR reels: no crash, music-like clear
- 20% "guess the picture" reels
- 10% seasonal: Christmas, New Year

The calendar below already follows this mix.

## 3. Daily routine (15 minutes)

1. **Post at the same time every day:** **7:30 PM IST**. A second-best slot is 1 PM.
   - After two weeks, check Insights → Followers → Most active times and adjust.
2. **Upload from the phone**, not a PC (better quality):
   - New → Reel → pick the mp4 → Next.
   - Set the cover: "Edit cover", pick the frame with the full board (or upload the matching `.cover.png`).
   - Paste the caption from the calendar below.
   - Turn on "Share to Facebook". Publish.
3. **Audio:** keep the game's own sound.
   - Don't add trending songs: business accounts may only use Meta's royalty-free library.
   - Our original audio is also what lets these exact videos become ads later.
4. **First 30 minutes after posting:**
   - Reply to every comment, with a question back.
   - Share the reel to your story with a poll sticker ("Did you find the first arrow? Yes / No").
5. **Daily engagement (10 min):**
   - Leave 10 real comments on bigger puzzle, brain-teaser and Indian gaming pages and on trending reels in the niche.
   - No "follow back" spam.
6. **Every Sunday:** look at Insights and write down three numbers per reel: plays, average watch time and shares.
   - Make more reels like the top two that week (same hook style, same board type).

## 4. Hashtags

Instagram now recommends **3–5 relevant hashtags**, not 30. Rotate these sets and always add `#ArrowPathPuzzle`.

| Set | Hashtags |
|---|---|
| **A: puzzle** | `#puzzlegame #brainteaser #logicpuzzle #mobilegame #ArrowPathPuzzle` |
| **B: satisfying** | `#oddlysatisfying #satisfyingvideo #asmr #relaxinggame #ArrowPathPuzzle` |
| **C: India / Hindi** | `#paheli #dimagkasawal #mobilegames #indiangamer #ArrowPathPuzzle` |
| **D: challenge** | `#iqtest #brainchallenge #onlygenius #puzzlechallenge #ArrowPathPuzzle` |
| **E: seasonal** | `#christmas2026 #newyear2027 #puzzlegame #holidaygames #ArrowPathPuzzle` |

## 5. The 30-day calendar (captions ready to paste)

Day 1 is **Mon 7 Dec 2026**. File = `marketing/reels/<file>.mp4`.

| Day | Date | File | Type | Hook |
|---|---|---|---|---|
| 1 | Mon 7 Dec | 01_only_1_percent | Challenge | Only 1% of people can clear this |
| 2 | Tue 8 Dec | 02_paheli | Challenge (HI) | क्या आप ये पहेली सुलझा सकते हैं? |
| 3 | Wed 9 Dec | 03_right_arrow | How to play | Tap the right arrow or CRASH |
| 4 | Thu 10 Dec | 04_tasveer | Picture (HI) | तीरों को हटाओ, तस्वीर देखो |
| 5 | Fri 11 Dec | 05_wait_picture | Picture | Wait for the picture… |
| 6 | Sat 12 Dec | 06_genius | Challenge (HI) | सिर्फ़ जीनियस ही इसे हल कर पाएंगे |
| 7 | Sun 13 Dec | 07_asmr | Satisfying | Satisfying ASMR clear |
| 8 | Mon 14 Dec | 08_guess_picture | Picture | Guess the picture before it ends |
| 9 | Tue 15 Dec | 09_dimaag | Challenge (HI) | दिमाग़ तेज़ है? तो ये हल करो |
| 10 | Wed 16 Dec | 10_level_200 | Challenge | Level 200 be like… |
| 11 | Thu 17 Dec | 11_pehla_teer | Question (HI) | पहला तीर कौन-सा हटाओगे? |
| 12 | Fri 18 Dec | 12_snowman | Seasonal | Free the snowman ⛄ |
| 13 | Sat 19 Dec | 13_90_percent | Challenge (HI) | 90% लोग यहाँ फँस जाते हैं |
| 14 | Sun 20 Dec | 14_relax | Satisfying | Relax and watch 🎧 |
| 15 | Mon 21 Dec | 15_wrong_arrow | Challenge | Don't tap the wrong arrow |
| 16 | Tue 22 Dec | 16_christmas_tree | Seasonal (HI) | क्रिसमस ट्री बनाओ 🎄 |
| 17 | Wed 23 Dec | 17_order_matters | How to play | Tap order matters |
| 18 | Thu 24 Dec | 18_aankhein | Challenge (HI) | आँखें और दिमाग़ दोनों चाहिए |
| 19 | Fri 25 Dec | 19_crown | Challenge | Only geniuses get the crown 👑 |
| 20 | Sat 26 Dec | 20_3_minute | Challenge (HI) | ये लेवल 3 मिनट में करके दिखाओ |
| 21 | Sun 27 Dec | 21_most_satisfying | Satisfying | Most satisfying puzzle ever |
| 22 | Mon 28 Dec | 22_rate_level | Question | Rate this level 1 to 10 |
| 23 | Tue 29 Dec | 23_bachche | Challenge (HI) | बच्चे भी कर लेते हैं, आप? |
| 24 | Wed 30 Dec | 24_which_first | Question | Which arrow goes first? |
| 25 | Thu 31 Dec | 25_rocket | Picture (HI) | रॉकेट को उड़ाओ 🚀 |
| 26 | Fri 1 Jan | 26_hardest | Challenge | The hardest level in the game |
| 27 | Sat 2 Jan | 27_sukoon | Satisfying (HI) | सुकून भरा पज़ल |
| 28 | Sun 3 Jan | 28_slow_steady | Picture | Slow and steady wins 🐢 |
| 29 | Mon 4 Jan | 29_naya_saal | Seasonal (HI) | नए साल का पहला चैलेंज |
| 30 | Tue 5 Jan | 30_beat_it | Challenge | Day 30: can you beat it? |

### Captions

**Day 1**
```
Only 1% can clear this heart without crashing 💔
Tap an arrow only when its path is free. Which one would you tap first? 👇
Free on Google Play: link in bio
#puzzlegame #brainteaser #logicpuzzle #mobilegame #ArrowPathPuzzle
```
**Day 2**
```
क्या आप ये पहेली सुलझा सकते हैं? 🤔
तीर तभी हटेगा जब उसका रास्ता खाली हो। कमेंट में बताओ कितने सेकंड लगे ⏱️
Google Play पर मुफ़्त: लिंक बायो में
#paheli #dimagkasawal #mobilegames #indiangamer #ArrowPathPuzzle
```
**Day 3**
```
How to play in 10 seconds:
1️⃣ Tap an arrow → it slides out the way it points
2️⃣ Something in the way? CRASH 💥 you lose a heart
3️⃣ Clear them all → the picture appears 🎨
Free on Google Play: link in bio
#puzzlegame #logicpuzzle #mobilegame #brainteaser #ArrowPathPuzzle
```
**Day 4**
```
तीरों को हटाओ, तस्वीर देखो 🐱
आख़िर तक देखो, कौन-सी तस्वीर बनी? कमेंट करो 👇
Google Play पर मुफ़्त: लिंक बायो में
#paheli #dimagkasawal #mobilegames #puzzlegame #ArrowPathPuzzle
```
**Day 5**
```
Wait for the picture… 🦋
Guess it before the last arrow leaves and comment it 👇
Free on Google Play: link in bio
#oddlysatisfying #puzzlegame #satisfyingvideo #relaxinggame #ArrowPathPuzzle
```
**Day 6**
```
सिर्फ़ जीनियस ही इसे हल कर पाएंगे 🧠
Expert लेवल: 48 तीर, एक भी गलती नहीं। आप ट्राय करोगे?
Google Play पर मुफ़्त: लिंक बायो में
#iqtest #brainchallenge #paheli #indiangamer #ArrowPathPuzzle
```
**Day 7**
```
Turn the sound on 🔊 every arrow plays a note.
The most relaxing 12 seconds of your day.
Free on Google Play: link in bio
#asmr #oddlysatisfying #satisfyingvideo #relaxinggame #ArrowPathPuzzle
```
**Day 8**
```
Guess the picture before it ends 🎁
First correct answer gets pinned 📌
Free on Google Play: link in bio
#puzzlegame #brainteaser #holidaygames #mobilegame #ArrowPathPuzzle
```
**Day 9**
```
दिमाग़ तेज़ है? तो ये हल करो 🦉
सही जवाब: पहले कौन-सा तीर? कमेंट में लिखो 👇
Google Play पर मुफ़्त: लिंक बायो में
#dimagkasawal #paheli #brainchallenge #mobilegames #ArrowPathPuzzle
```
**Day 10**
```
Level 200 be like… 😵‍💫 71 arrows, zero mistakes allowed.
Tag a friend who'd give up at level 5 😂
Free on Google Play: link in bio
#puzzlechallenge #brainteaser #mobilegame #iqtest #ArrowPathPuzzle
```
**Day 11**
```
पहला तीर कौन-सा हटाओगे? 👆
ऊपर / नीचे / बाएँ / दाएँ: कमेंट में जवाब दो
Google Play पर मुफ़्त: लिंक बायो में
#paheli #dimagkasawal #puzzlegame #indiangamer #ArrowPathPuzzle
```
**Day 12**
```
Free the snowman ⛄ before Christmas!
New winter pictures in the game this month ❄️
Free on Google Play: link in bio
#christmas2026 #holidaygames #puzzlegame #mobilegame #ArrowPathPuzzle
```
**Day 13**
```
90% लोग यहाँ फँस जाते हैं 😬
आप उन 10% में हो? ट्राय करके कमेंट करो ✅
Google Play पर मुफ़्त: लिंक बायो में
#brainchallenge #paheli #dimagkasawal #mobilegames #ArrowPathPuzzle
```
**Day 14**
```
Relax and watch 🎧🐋
Zen mode: no clock, no hearts, just arrows and a picture at the end.
Free on Google Play: link in bio
#relaxinggame #asmr #oddlysatisfying #satisfyingvideo #ArrowPathPuzzle
```
**Day 15**
```
Don't tap the wrong arrow ❌ (we did 😅)
Spot the one that's blocked before the finger does.
Free on Google Play: link in bio
#puzzlechallenge #brainteaser #logicpuzzle #mobilegame #ArrowPathPuzzle
```
**Day 16**
```
क्रिसमस ट्री बनाओ 🎄
हर तीर हटाओ और देखो ट्री कैसे बनता है ✨
Google Play पर मुफ़्त: लिंक बायो में
#christmas2026 #paheli #puzzlegame #mobilegames #ArrowPathPuzzle
```
**Day 17**
```
Tap order matters 👆
Same board, wrong order = crash. Right order = 🎶
Free on Google Play: link in bio
#logicpuzzle #puzzlegame #brainteaser #mobilegame #ArrowPathPuzzle
```
**Day 18**
```
आँखें और दिमाग़ दोनों चाहिए 👀🧠
कितने सेकंड में पहला खाली तीर मिला? 👇
Google Play पर मुफ़्त: लिंक बायो में
#dimagkasawal #paheli #brainchallenge #indiangamer #ArrowPathPuzzle
```
**Day 19**
```
Merry Christmas 🎄 Only geniuses get the crown 👑
Unwrap a new puzzle every day with the Daily Puzzle.
Free on Google Play: link in bio
#christmas2026 #onlygenius #puzzlegame #brainteaser #ArrowPathPuzzle
```
**Day 20**
```
ये लेवल 3 मिनट में करके दिखाओ ⏱️
स्क्रीनशॉट कमेंट करो, बेस्ट टाइम को पिन करेंगे 📌
Google Play पर मुफ़्त: लिंक बायो में
#brainchallenge #paheli #mobilegames #indiangamer #ArrowPathPuzzle
```
**Day 21**
```
Most satisfying puzzle ever? 🌸 Sound ON 🔊
Free on Google Play: link in bio
#oddlysatisfying #satisfyingvideo #asmr #relaxinggame #ArrowPathPuzzle
```
**Day 22**
```
Rate this level 1 to 10 ❄️
1 = too easy, 10 = I'd crash on the first tap 😂
Free on Google Play: link in bio
#puzzlegame #brainteaser #mobilegame #puzzlechallenge #ArrowPathPuzzle
```
**Day 23**
```
बच्चे भी कर लेते हैं, आप? 🍎😄
अपने बच्चे या भाई-बहन को टैग करो 👇
Google Play पर मुफ़्त: लिंक बायो में
#paheli #dimagkasawal #mobilegames #puzzlegame #ArrowPathPuzzle
```
**Day 24**
```
Which arrow goes first? 🐙
Answer in the comments, solution in the video 👀
Free on Google Play: link in bio
#logicpuzzle #brainteaser #iqtest #mobilegame #ArrowPathPuzzle
```
**Day 25**
```
रॉकेट को उड़ाओ 🚀 2026 का आख़िरी पज़ल!
Google Play पर मुफ़्त: लिंक बायो में
#newyear2027 #paheli #puzzlegame #mobilegames #ArrowPathPuzzle
```
**Day 26**
```
Happy New Year 🎉 Start 2027 with the hardest level in the game.
60 arrows. One wrong tap and it's over.
Free on Google Play: link in bio
#newyear2027 #puzzlechallenge #brainteaser #mobilegame #ArrowPathPuzzle
```
**Day 27**
```
सुकून भरा पज़ल ⭐ आवाज़ चालू करो 🔊
Google Play पर मुफ़्त: लिंक बायो में
#relaxinggame #asmr #oddlysatisfying #paheli #ArrowPathPuzzle
```
**Day 28**
```
Slow and steady wins 🐢
Take your time: think first, tap second.
Free on Google Play: link in bio
#relaxinggame #puzzlegame #logicpuzzle #mobilegame #ArrowPathPuzzle
```
**Day 29**
```
नए साल का पहला चैलेंज 🎁
कमेंट में "DONE" लिखो जब हल कर लो ✅
Google Play पर मुफ़्त: लिंक बायो में
#newyear2027 #brainchallenge #paheli #indiangamer #ArrowPathPuzzle
```
**Day 30**
```
Day 30 of posting a puzzle every day 🪐 Can you beat this one?
Thank you for 30 days! Which one was your favourite? 👇
Free on Google Play: link in bio
#puzzlechallenge #brainteaser #onlygenius #mobilegame #ArrowPathPuzzle
```

## 6. Measure it

| Metric | Where | Target by day 30 |
|---|---|---|
| Followers | Insights | 1,000 |
| Avg. views per reel | Insights → Content | 1,000+, with 3 reels over 10k |
| **Watch time / skip rate** | Reel → View insights | Over 60% watch past 3 s. Under that, the hook needs work |
| Shares + saves per reel | Reel insights | 2%+ of views |
| Link taps | Insights → Profile activity | 1%+ of profile visits |
| Installs from Instagram | Play Console → Statistics → User acquisition (utm_source = instagram) | 100+ |

**Every Sunday:** sort the week's reels by views and shares.
- Make two new reels in the style of the winner (`make_reels.py`: change the hook, shape and seed).
- Drop the style that lost twice.

## 7. Moving to paid ads (from about day 21)

**When:** after 3–4 weeks, when 2–3 reels clearly beat the rest organically. Those are your first ads. Organic winners usually make the cheapest ads.

**Before spending:**
1. Make sure the app is live on Play with good screenshots and a 4★+ rating.
2. Register the app at developers.facebook.com (My Apps → Create app → add Android, package `com.shaileshpatel008.arrowpathpuzzle`).
3. For install-optimised Meta ads, the app should send install events to Meta through the **Meta (Facebook) SDK**. I can add it to the app when you're ready.
   - Until then, use the "Traffic" objective to the Play link.

**Option A: Meta (Instagram + Facebook)**
1. Ads Manager → Create → **App promotion** → Android app installs.
2. Location India (and/or a test country). Age 18–45. Targeting: **Advantage+ audience**, no interests at first. Placements: **Advantage+**, or Reels + Stories only.
3. **Budget:** ₹500–800/day for 7 days, with 3–4 ad creatives (your top reels) in one ad set. Meta shifts the money to the best one.
4. Read the results after about 50 installs, not before.
   - Cost per install for casual puzzle games in India is often in the ₹10–40 range; Tier-1 countries can be $1–3+. Treat these as rough benchmarks, not promises.
   - Kill ads costing 2× the average. Make new variations of the winner (new hook text, same board).
5. Refresh creatives every 2–3 weeks; ads tire out. `make_reels.py` makes new ones in minutes.

**Option B: Google App campaign (recommended alongside)**
- Firebase is already in the app, so Google Ads can optimise for installs and in-app events (level completion, purchases) straight away, with no extra SDK.
- It runs on YouTube Shorts, Play Store and Search. Upload the same reels as video assets, plus 4 text lines such as "Tap the arrows in the right order", "Collect 80+ pictures", "Zen mode: no clock, no hearts", "Free daily puzzle".
- Start with ₹500/day, target cost per install.

**Boosting a single post** is fine for a ₹200–300 test of a reel. Real campaigns in Ads Manager give better control and reporting.

## 8. Risks

| Risk | Mitigation |
|---|---|
| Views stall at 200–500 (new account) | Normal for weeks 1–2. Keep daily posting, use stronger challenge hooks, reply to every comment, post the same reels to Shorts |
| Hindi reels outperform English (or the reverse) | After week 2, switch the mix to 70% of the winner |
| Copying competitors | Use our own boards, art and sound only. Never their names, characters or calf/animal-rescue stories |
| Ad money wasted on a weak store page | Check Play listing conversion (Play Console → Store listing performance) before raising budgets; aim for 25%+ |
| Running out of ideas | Formats to rotate: "Guess the picture", "Rate 1–10", "Which arrow first?", "Level X be like", seasonal shapes, players' comments turned into challenges |

## 9. Launch reel (post first, pin to the profile)

Files:
- `marketing/reels/launch_en.mp4` (English)
- `marketing/reels/launch_hi.mp4` (Hindi)

Each is about 30 s:
1. "NEW GAME" intro
2. Real gameplay with a crash and the picture reveal
3. Six feature cards
4. "Not just another arrow game" checklist
5. End card where a finger taps a green **Install now** button

Render again with:
```
python3 tool/reels/make_reels.py launch
```

### Caption: English
```
🚀 Arrow Path Puzzle is now LIVE on Google Play!

A new kind of arrow puzzle: tap the arrows in the right order and every board turns into a picture 🎨

✨ What's inside
🎨 80+ pictures to collect
🎵 Musical arrows: every board plays its own tune
📸 Turn your own photo into a puzzle
⚔️ Challenge a friend and race their time
🧊 Ice, lock and bomb arrows
📅 Daily puzzle + 8 ways to play, Zen mode included
🌍 14 languages · plays offline · no account needed

Not just another arrow game: shaped boards, music and a picture at the end of every level.

📲 Free: tap the link in bio
💬 Comment "PLAY" and we'll DM you the link

#ArrowPathPuzzle #newgame #puzzlegame #brainteaser #androidgames
```

### Caption: Hindi
```
🚀 Arrow Path Puzzle अब Google Play पर लाइव है!

नए तरह की एरो पहेली: तीरों को सही क्रम में टैप करो और हर बोर्ड एक तस्वीर बन जाता है 🎨

✨ क्या है ख़ास
🎨 80+ तस्वीरें इकट्ठा करो
🎵 म्यूज़िकल तीर: हर बोर्ड की अपनी धुन
📸 अपनी फ़ोटो को पज़ल बनाओ
⚔️ दोस्त को चैलेंज करो, उनका टाइम हराओ
🧊 बर्फ़, ताले और बम वाले तीर
📅 रोज़ नई पहेली + 8 मोड, ज़ेन मोड भी
🌍 14 भाषाएँ · ऑफ़लाइन · अकाउंट की ज़रूरत नहीं

बाक़ी एरो गेम्स से अलग: आकार वाले बोर्ड, संगीत और हर लेवल के अंत में एक तस्वीर।

📲 मुफ़्त: बायो के लिंक पर टैप करें
💬 कमेंट में "PLAY" लिखो, हम लिंक DM कर देंगे

#ArrowPathPuzzle #newgame #paheli #puzzlegame #indiangamer
```

When someone comments "PLAY", reply to the comment and send the Play link by DM within a few hours. Those comments and DMs also push the reel to more people.

### Making the Install button clickable

A normal (free) reel **can't have a clickable button inside the video**, and links in captions don't work. The green button in the video shows people what to do. These are the ways to give them a real button that opens Google Play:

| Way | Cost | How |
|---|---|---|
| **Story + link sticker** (best free option) | Free | Upload `launch_en.mp4` as a **Story** → sticker icon → **Link** → paste the Play link below → tap the sticker until it shows the white style → set its text to **INSTALL NOW** → drag it **on top of the green button** in the middle of the screen. Then add the story to a highlight called **"Download"**, so it stays on your profile permanently. |
| **Link in bio** | Free | Already set up in §1. Every caption says "link in bio" |
| **Comment → DM** | Free | Captions above ask people to comment "PLAY"; you DM the link. Tools such as ManyChat can automate this |
| **Run it as an ad** | Paid | Ads Manager → **App promotion** → Android app installs → use `launch_en.mp4` as the creative. Instagram then shows a real **Install now** button under the reel, and tapping it opens the Play Store. (Setup is in §7) |
| **Boost the reel** | Paid | On the reel tap **Boost** → goal **More website visits** → paste the Play link → choose the button label offered (e.g. "Learn more"). The button works only while the boost runs |
| **Clickable link in the reel** | Paid | Meta lets some paid **Meta Verified / Meta One** business subscribers add a link to a few reels a month. Check the current price and limits in the app before paying |

Links to use (the tag shows where installs came from in Play Console):
```
Story:  https://play.google.com/store/apps/details?id=com.shaileshpatel008.arrowpathpuzzle&referrer=utm_source%3Dinstagram%26utm_medium%3Dstory
Bio:    https://play.google.com/store/apps/details?id=com.shaileshpatel008.arrowpathpuzzle&referrer=utm_source%3Dinstagram%26utm_medium%3Dbio
DM:     https://play.google.com/store/apps/details?id=com.shaileshpatel008.arrowpathpuzzle&referrer=utm_source%3Dinstagram%26utm_medium%3Ddm
```

**Launch day checklist**
1. 7:30 PM: post `launch_en.mp4` with the English caption. Tick "Share to Facebook". Pin it.
2. Right after: post it as a Story with the INSTALL NOW link sticker on the button. Save it to the "Download" highlight.
3. Next day, 1 PM: post `launch_hi.mp4` with the Hindi caption, plus its own Story with the link sticker.
4. Upload both to YouTube Shorts (title: "Arrow Path Puzzle is out now! #shorts #puzzlegame"). Links in Shorts descriptions aren't clickable, so the Play link goes in the channel's Links section (see `marketing/youtube/CHANNEL.md`).
5. Send the reel to friends, family and WhatsApp groups and ask them to like, comment and share in the first hour. Early engagement decides how far a reel travels.
6. Day 1 of the 30-day calendar starts the day after.

