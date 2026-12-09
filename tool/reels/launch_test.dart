// Launch reel (about 30 s) in English and Hindi:
//   "NEW" intro → real gameplay with the picture reveal → six feature cards,
//   each with a live mini board → "Not just another arrow game" checklist →
//   end card with a big Install button that a finger taps.
//
// Render with `python3 tool/reels/make_reels.py launch`.
// The button in a video can't be clicked; INSTAGRAM_PLAN.md §9 explains how
// to make it clickable (Story link sticker on top of it, or an ad's Install
// button).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:arrowpathpuzzle/app/core/widgets/painters.dart';
import 'package:arrowpathpuzzle/app/data/game/puzzle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'reel_specs.dart';
import 'reels_test.dart';

const green = Color(0xFF01875F);

class Copy {
  const Copy({
    required this.lang,
    required this.badge,
    required this.live,
    required this.hook,
    required this.reveal,
    required this.label,
    required this.features,
    required this.diffTitle,
    required this.diff,
    required this.sub,
    required this.install,
    required this.bio,
    required this.search,
  });

  final String lang;
  final String badge;
  final List<(String, bool)> live;
  final List<(String, bool)> hook;
  final String reveal;
  final String label;

  /// Emoji, title, subtitle, board shape.
  final List<(String, String, String, String)> features;
  final List<(String, bool)> diffTitle;
  final List<String> diff;
  final String sub;
  final String install;
  final String bio;
  final String search;
}

const copies = {
  'launch_en': Copy(
    lang: 'en',
    badge: 'NEW GAME 🎉',
    live: [('is now on ', false), ('Google Play', true), (' 🚀', false)],
    hook: [('Tap the arrows in\nthe ', false), ('right order', true)],
    reveal: '…and reveal the picture! 🎨',
    label: "WHAT'S INSIDE",
    features: [
      ('🎨', 'Every level is a picture', 'Collect 80+ pictures', 'cat'),
      ('🎵', 'Musical arrows', 'Every board plays its own tune', 'star'),
      ('📸', 'Play your own photo', 'Turn any photo into a puzzle', 'sun'),
      ('⚔️', 'Challenge a friend', 'Send a board, beat their time', 'rocket'),
      ('🧊', 'Ice, locks & bombs', 'New arrows keep it fresh', 'snowflake'),
      ('📅', 'Daily puzzle + 8 modes', 'Zen, Timed, Weekly Cup & more', 'owl'),
    ],
    diffTitle: [('Not just another\n', false), ('arrow game', true)],
    diff: [
      'Boards shaped like hearts, cats & rockets',
      'Every clear reveals a picture',
      'Music in every move',
      'Plays offline, no account needed',
    ],
    sub: 'Free · 14 languages · Offline',
    install: 'Install now',
    bio: 'Tap the link in bio 👆',
    search: 'or search “Arrow Path Puzzle” on Google Play',
  ),
  'launch_hi': Copy(
    lang: 'hi',
    badge: 'नया गेम 🎉',
    live: [('अब ', false), ('Google Play', true), (' पर 🚀', false)],
    hook: [('सही क्रम', true), (' में\nतीरों पर टैप करो', false)],
    reveal: '…और तस्वीर देखो! 🎨',
    label: 'क्या है ख़ास',
    features: [
      ('🎨', 'हर लेवल एक तस्वीर', '80+ तस्वीरें इकट्ठा करो', 'cat'),
      ('🎵', 'म्यूज़िकल तीर', 'हर बोर्ड की अपनी धुन', 'star'),
      ('📸', 'अपनी फ़ोटो से खेलो', 'किसी भी फ़ोटो को पज़ल बनाओ', 'sun'),
      ('⚔️', 'दोस्त को चैलेंज करो', 'बोर्ड भेजो, उनका टाइम हराओ', 'rocket'),
      ('🧊', 'बर्फ़, ताले और बम', 'नए तीर, हर लेवल नया', 'snowflake'),
      ('📅', 'रोज़ नई पहेली + 8 मोड', 'ज़ेन, टाइम्ड, वीकली कप और भी', 'owl'),
    ],
    diffTitle: [('बाक़ी एरो गेम्स से\n', false), ('अलग', true)],
    diff: [
      'दिल, बिल्ली, रॉकेट जैसे आकार के बोर्ड',
      'हर जीत पर एक नई तस्वीर',
      'हर चाल में संगीत',
      'ऑफ़लाइन चलता है, अकाउंट की ज़रूरत नहीं',
    ],
    sub: 'मुफ़्त · 14 भाषाएँ · ऑफ़लाइन',
    install: 'अभी इंस्टॉल करें',
    bio: 'बायो के लिंक पर टैप करें 👆',
    search: 'या Google Play पर “Arrow Path Puzzle” सर्च करें',
  ),
};

// Scene lengths (seconds).
const introLen = 2.6;
const cardLen = 1.9;
const diffLen = 3.6;
const endLen = 4.8;

class Launch {
  Launch(this.id) : copy = copies[id]! {
    game = Timeline(
      ReelSpec(
        'game',
        copy.lang,
        copy.hook,
        shape: 'heart',
        size: 14,
        seed: 5,
        slowTaps: 3,
        cascade: 2.0,
      ),
    );
    gameLen = game.revealEnd + .1;
    intro = Timeline(
      const ReelSpec(
        'intro',
        'en',
        [],
        shape: 'board',
        size: 12,
        rows: 20,
        cols: 12,
        difficulty: Difficulty.easy,
        seed: 3,
        slowTaps: 0,
        crash: false,
        cascade: 1.6,
      ),
    );
    cards = [
      for (final (i, f) in copy.features.indexed)
        Timeline(
          ReelSpec(
            'card$i',
            'en',
            const [],
            shape: f.$4,
            size: 12,
            seed: 40 + i,
            difficulty: Difficulty.easy,
            slowTaps: 0,
            crash: false,
            cascade: 1.0,
          ),
        ),
    ];
    gameAt = introLen;
    cardsAt = gameAt + gameLen;
    diffAt = cardsAt + cards.length * cardLen;
    endAt = diffAt + diffLen;
    length = endAt + endLen;
  }

  final String id;
  final Copy copy;
  late final Timeline game;
  late final Timeline intro;
  late final List<Timeline> cards;
  late final double gameLen;
  late final double gameAt;
  late final double cardsAt;
  late final double diffAt;
  late final double endAt;
  late final double length;

  // End-card finger tap on the Install button.
  static const pressAt = 1.45;

  List<Map<String, Object>> sounds() {
    final out = <Map<String, Object>>[
      {'t': .05, 'file': 'whoosh', 'vol': .6},
      {'t': .35, 'file': 'star', 'vol': .7},
    ];
    for (final cue in game.sounds()) {
      final t = (cue['t']! as double) + gameAt;
      if (t < cardsAt) out.add({...cue, 't': t});
    }
    for (var i = 0; i < cards.length; i++) {
      final at = cardsAt + i * cardLen;
      out
        ..add({'t': at, 'file': 'whoosh', 'vol': .45})
        ..add({
          't': at + .25,
          'file': 'note_${(4 + i * 2).clamp(0, 14).toString().padLeft(2, '0')}',
          'vol': .7,
        });
    }
    out.add({'t': diffAt, 'file': 'whoosh', 'vol': .5});
    for (var i = 0; i < copy.diff.length; i++) {
      out.add({
        't': diffAt + .6 + i * .45,
        'file': 'note_${(8 + i * 2).toString().padLeft(2, '0')}',
        'vol': .7,
      });
    }
    out
      ..add({'t': endAt, 'file': 'whoosh', 'vol': .5})
      ..add({'t': endAt + pressAt - .03, 'file': 'tap', 'vol': .9})
      ..add({'t': endAt + pressAt + .08, 'file': 'reward', 'vol': .8})
      ..add({'t': endAt + 2.4, 'file': 'star', 'vol': .6});
    return out;
  }

  void paint(Canvas c, double t) {
    c.drawRect(const Rect.fromLTWH(0, 0, w + .0, h + .0), Paint()..color = bg);
    if (t < gameAt) {
      _intro(c, t);
    } else if (t < cardsAt) {
      _game(c, t - gameAt);
    } else if (t < diffAt) {
      final i = ((t - cardsAt) / cardLen).floor().clamp(0, cards.length - 1);
      _card(c, i, t - cardsAt - i * cardLen);
    } else if (t < endAt) {
      _diff(c, t - diffAt);
    } else {
      _end(c, t - endAt);
    }
  }

  // ----- Scenes --------------------------------------------------------------

  void _intro(Canvas c, double u) {
    final out = 1 - ((u - (introLen - .25)) / .25).clamp(0.0, 1.0);
    // Faint full board behind, which empties as the intro ends.
    fade(c, .2 * out, () => paintReel(c, intro, .9 + u * 1.1, progress: false));
    fade(c, out, () {
      final pop = Curves.easeOutBack.transform(
        ((u - .05) / .35).clamp(0.0, 1.0),
      );
      final badge = para([(copy.badge, Colors.white)], 54, maxWidth: 600);
      final bw = badge.longestLine + 80;
      c.save();
      c.translate(540, 470);
      c.scale(pop);
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: bw, height: 100),
          const Radius.circular(50),
        ),
        Paint()..color = red,
      );
      c.drawParagraph(badge, Offset(-300, -badge.height / 2));
      c.restore();

      final logoK = ease((u - .3) / .5);
      c.save();
      c.translate(540, 770);
      c.scale(.6 + .4 * Curves.easeOutBack.transform(logoK));
      c.translate(-120, -120);
      LogoPainter(logoK, ink).paint(c, const Size(240, 240));
      c.restore();

      slideIn(c, (u - .7) / .35, () {
        center(c, para([('Arrow Path Puzzle', ink)], 100), 1000);
      });
      slideIn(c, (u - 1.0) / .35, () {
        center(
          c,
          para([for (final (s, hi) in copy.live) (s, hi ? gold : ink)], 66),
          1150,
        );
      });
    });
  }

  void _game(Canvas c, double u) {
    final out = 1 - ((u - (gameLen - .2)) / .2).clamp(0.0, 1.0);
    final inK = (u / .2).clamp(0.0, 1.0);
    fade(c, out * inK, () {
      paintReel(c, game, u);
      if (u > game.clearEnd + .2) {
        slideIn(c, (u - game.clearEnd - .2) / .35, () {
          center(c, para([(copy.reveal, gold)], 62), 1460);
        });
      }
    });
  }

  void _card(Canvas c, int i, double v) {
    final (emoji, title, sub, _) = copy.features[i];
    final tl = cards[i];
    final inK = (v / .22).clamp(0.0, 1.0);
    final out = 1 - ((v - (cardLen - .15)) / .15).clamp(0.0, 1.0);
    fade(c, out, () {
      // Label and progress dots stay put between cards.
      center(c, para([(copy.label, muted)], 40, weight: FontWeight.w600), 255);
      for (var d = 0; d < cards.length; d++) {
        c.drawCircle(
          Offset(540 + (d - (cards.length - 1) / 2) * 34, 315),
          d == i ? 9 : 6,
          Paint()..color = d == i ? gold : muted.withValues(alpha: .4),
        );
      }
      fade(c, inK, () {
        c.save();
        c.translate(60 * (1 - Curves.easeOut.transform(inK)), 0);
        final pop = Curves.easeOutBack.transform(
          ((v - .05) / .3).clamp(0.0, 1.0),
        );
        c.save();
        c.translate(540, 440);
        c.scale(pop);
        final e = para([(emoji, Colors.white)], 120, maxWidth: 400);
        c.drawParagraph(e, Offset(-200, -e.height / 2));
        c.restore();
        center(c, para([(title, ink)], copy.lang == 'hi' ? 78 : 82), 610);
        center(c, para([(sub, gold)], 50, weight: FontWeight.w600), 725);
        c.restore();
      });
      // Live mini board: clears and turns into its picture.
      const box = Rect.fromLTWH(190, 820, 700, 700);
      final sc = box.width / boardArea.width;
      // Full board for .4 s, then a quick clear and the picture.
      const hold = .4;
      final speed = (tl.clearEnd + 1.4 - 1.1) / (cardLen - .2 - hold);
      final local = v < hold ? .9 + v / hold * .2 : 1.1 + (v - hold) * speed;
      c.save();
      c.clipRect(box);
      c.translate(
        box.center.dx - boardArea.center.dx * sc,
        box.center.dy - boardArea.center.dy * sc,
      );
      c.scale(sc);
      fade(c, inK, () {
        paintReel(c, tl, math.min(local, tl.revealEnd - .01), progress: false);
      });
      c.restore();
    });
  }

  void _diff(Canvas c, double v) {
    final out = 1 - ((v - (diffLen - .2)) / .2).clamp(0.0, 1.0);
    fade(c, out, () {
      slideIn(c, v / .3, () {
        center(
          c,
          para([
            for (final (s, hi) in copy.diffTitle) (s, hi ? gold : ink),
          ], copy.lang == 'hi' ? 84 : 92),
          400,
        );
      });
      for (var i = 0; i < copy.diff.length; i++) {
        final k = (v - .6 - i * .45) / .3;
        if (k <= 0) continue;
        final y = 680.0 + i * 190;
        slideIn(c, k, () {
          final pop = Curves.easeOutBack.transform(k.clamp(0.0, 1.0));
          c.save();
          c.translate(130, y);
          c.scale(pop);
          c.drawCircle(Offset.zero, 46, Paint()..color = green);
          final tick = Path()
            ..moveTo(-20, 1)
            ..lineTo(-6, 16)
            ..lineTo(22, -14);
          c.drawPath(
            tick,
            Paint()
              ..color = Colors.white
              ..style = PaintingStyle.stroke
              ..strokeWidth = 11
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round,
          );
          c.restore();
          final p = para(
            [(copy.diff[i], ink)],
            54,
            maxWidth: 820,
            align: TextAlign.left,
            weight: FontWeight.w600,
          );
          c.drawParagraph(p, Offset(205, y - p.height / 2));
        });
      }
    });
  }

  /// The Install-button end card, [e] seconds in (see [pressAt]).
  void endCard(Canvas c, double e) => _end(c, e);

  void _end(Canvas c, double e) {
    final inK = (e / .3).clamp(0.0, 1.0);
    fade(c, inK, () {
      c.save();
      c.translate(540, 470);
      c.scale(.85 + .15 * Curves.easeOutBack.transform(inK));
      c.translate(-100, -100);
      LogoPainter(1, ink).paint(c, const Size(200, 200));
      c.restore();
      center(c, para([('Arrow Path Puzzle', ink)], 88), 690);
      center(c, para([(copy.sub, muted)], 46, weight: FontWeight.w600), 790);

      // Install button: breathes, then the finger presses it.
      final press = ((e - pressAt) / .35).clamp(0.0, 1.0);
      final squash = e >= pressAt
          ? 1 - .07 * math.sin(press * math.pi)
          : 1 + .025 * math.sin(e * 6);
      const btnC = Offset(540, 1060);
      c.save();
      c.translate(btnC.dx, btnC.dy);
      c.scale(squash);
      final glow = e > pressAt ? (1 - press) : 0.0;
      if (glow > 0) {
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: 780 + 120 * press,
              height: 170 + 120 * press,
            ),
            const Radius.circular(140),
          ),
          Paint()..color = green.withValues(alpha: .45 * glow),
        );
      }
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 780, height: 170),
          const Radius.circular(85),
        ),
        Paint()..color = green,
      );
      _downloadIcon(c, Offset(copy.lang == 'hi' ? -270 : -205, 0));
      final label = para(
        [(copy.install, Colors.white)],
        copy.lang == 'hi' ? 66 : 72,
        maxWidth: 700,
      );
      c.drawParagraph(label, Offset(-350 + 45, -label.height / 2));
      c.restore();

      // Finger comes up from below and taps.
      final fingerK = ease((e - .7) / .6);
      final lift = e < pressAt ? 0.0 : math.sin(press * math.pi) * -14;
      final fingerOut = 1 - ((e - pressAt - .7) / .3).clamp(0.0, 1.0);
      if (fingerK > 0 && fingerOut > 0) {
        final pos =
            Offset.lerp(
              const Offset(700, 1500),
              const Offset(640, 1080),
              fingerK,
            )! +
            Offset(0, lift);
        fade(c, fingerOut * fingerK.clamp(0.0, 1.0), () {
          final hand = para([('👆', Colors.white)], 150, maxWidth: 300);
          c.drawParagraph(hand, Offset(pos.dx - 154, pos.dy - 18));
        });
      }

      slideIn(c, (e - pressAt - .3) / .35, () {
        center(c, para([(copy.bio, gold)], 60), 1255);
      });
      slideIn(c, (e - pressAt - .6) / .35, () {
        center(
          c,
          para(
            [(copy.search, muted)],
            40,
            weight: FontWeight.w500,
            maxWidth: 940,
          ),
          1360,
        );
      });
    });
  }

  void _downloadIcon(Canvas c, Offset at) {
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    c.drawLine(at + const Offset(0, -28), at + const Offset(0, 14), p);
    c.drawPath(
      Path()
        ..moveTo(at.dx - 18, at.dy - 4)
        ..lineTo(at.dx, at.dy + 14)
        ..lineTo(at.dx + 18, at.dy - 4),
      p,
    );
    c.drawLine(at + const Offset(-26, 32), at + const Offset(26, 32), p);
  }
}

// ----- Helpers ------------------------------------------------------------------

void center(Canvas c, ui.Paragraph p, double y) =>
    c.drawParagraph(p, Offset((w - p.width) / 2, y - p.height / 2));

void fade(Canvas c, double alpha, void Function() body) {
  if (alpha <= 0) return;
  if (alpha >= 1) return body();
  c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
  body();
  c.restore();
}

/// Fades in while rising 40 px; [k] runs 0..1.
void slideIn(Canvas c, double k, void Function() body) {
  final kk = k.clamp(0.0, 1.0);
  if (kk <= 0) return;
  c.save();
  c.translate(0, 40 * (1 - Curves.easeOut.transform(kk)));
  fade(c, kk, body);
  c.restore();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final out = Platform.environment['REEL_OUT'];
  final ids = (Platform.environment['REEL_IDS'] ?? '').split(',').toSet();

  setUpAll(loadReelFonts);

  test('launch reels build and stay under 35 s', () {
    for (final id in copies.keys) {
      final l = Launch(id);
      expect(l.length, inInclusiveRange(20, 35), reason: id);
      expect(l.game.crashId, isNotNull, reason: id);
    }
  });

  for (final id in copies.keys) {
    if (out == null || !ids.contains(id)) continue;
    testWidgets('render $id', (t) async {
      await t.runAsync(() async {
        final l = Launch(id);
        Directory(out).createSync(recursive: true);
        File('$out/$id.json').writeAsStringSync(
          jsonEncode({'length': l.length, 'sounds': l.sounds()}),
        );
        await encode(out, id, l.length, l.paint, coverAt: 1.6);
      });
    }, timeout: const Timeout(Duration(minutes: 15)));
  }
}
