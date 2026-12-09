// Promo videos filmed from the real app (1080×1920, 30 fps).
//
// Don't run this directly; use `python3 tool/promo/make_promos.py`, which
// passes PROMO_OUT / PROMO_IDS, mixes the recorded game sounds with music and
// encodes marketing/promo/<id>.mp4.
//
// Each frame: the live app (390×844) is drawn into a phone frame, with a hook
// line on top, a finger for taps and an Install end card. Every sound the
// game plays is logged with its time, so the audio matches the picture.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:arrowpathpuzzle/app/core/constants/storage_keys.dart';
import 'package:arrowpathpuzzle/app/data/game/board_logic.dart';
import 'package:arrowpathpuzzle/app/data/models/level_result.dart';
import 'package:arrowpathpuzzle/app/data/services/audio_service.dart';
import 'package:arrowpathpuzzle/app/data/services/photo_service.dart';
import 'package:arrowpathpuzzle/app/data/services/player_stats_service.dart';
import 'package:arrowpathpuzzle/app/data/services/settings_service.dart';
import 'package:arrowpathpuzzle/app/modules/game/models/board_fx.dart';
import 'package:arrowpathpuzzle/app/modules/game/controllers/game_controller.dart';
import 'package:arrowpathpuzzle/app/modules/profile/views/weekly_report_sheet.dart';
import 'package:arrowpathpuzzle/app/modules/shell/controllers/shell_controller.dart';
import 'package:arrowpathpuzzle/app/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../test/helpers/sample_photo.dart';
import '../../test/helpers/test_app.dart';
import '../reels/launch_test.dart' show Launch;
import '../reels/reels_test.dart'
    show bg, ease, fps, gold, h, ink, loadReelFonts, para, w;
import '../screenshots/screens_test.dart' show seedV2;

const appSize = Size(390, 844);
const phoneW = 640.0;
const r = phoneW / 390;
final phone = Rect.fromLTWH((w - phoneW) / 2, 480, phoneW, appSize.height * r);

typedef Hook = List<(String, bool)>;

/// Back to the first screen (home) without rebuilding it.
GetInterface home() {
  Get.until((route) => route.isFirst);
  return Get;
}

/// Logs the game's sounds instead of playing them.
class RecordingAudio extends SilentAudio {
  RecordingAudio(super.settings, this.rec);
  final Rec rec;
  @override
  void play(Sfx sfx) => rec.cue(sfx.file, sfx.volume);
  @override
  void playAt(Sfx sfx, double volume) => rec.cue(sfx.file, volume);
  @override
  void playNote(int i, {double volume = 0.6}) =>
      rec.cue('note_${i.toString().padLeft(2, '0')}', volume);
}

class Rec {
  Rec(this.t, this.id, this.out);
  final WidgetTester t;
  final String id;
  final String out;
  final key = GlobalKey();
  late final Process _ff;
  final launch = Launch('launch_en');

  double time = 0;
  bool recording = false;
  final sounds = <Map<String, Object>>[];

  // Overlay state.
  Hook hook = const [];
  Hook _oldHook = const [];
  double _hookAt = -10;
  Offset? finger; // app coordinates
  double fingerAlpha = 0;
  double _pressAt = -10;
  String? bubble;

  /// Camera zoom on the phone, about [focus] (app coordinates).
  double zoom = 1;
  double zoomTarget = 1;
  Offset focus = const Offset(195, 400);
  double _bubbleAt = 0;
  void Function(Canvas c, double u)? card;
  double _cardAt = 0;

  void cue(String file, double vol) {
    if (recording) {
      sounds.add({'t': time, 'file': file.replaceAll('.wav', ''), 'vol': vol});
    }
  }

  void say(Hook next) {
    _oldHook = hook;
    hook = next;
    _hookAt = time;
  }

  Future<void> start() async {
    _ff = (await t.runAsync(
      () => Process.start('ffmpeg', [
        '-y', '-loglevel', 'error', //
        '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', '${w}x$h', '-r', '$fps',
        '-i', '-', //
        '-c:v', 'libx264', '-preset', 'medium', '-crf', '19',
        '-pix_fmt', 'yuv420p', '$out/$id.video.mp4',
      ]),
    ))!;
    recording = true;
  }

  Future<void> finish() async {
    recording = false;
    await t.runAsync(() async {
      await _ff.stdin.close();
      expect(await _ff.exitCode, 0);
    });
    File('$out/$id.json')
        .writeAsStringSync(jsonEncode({'length': time, 'sounds': sounds}));
  }

  /// Records [seconds] of video; [each] runs before every frame with 0..1.
  Future<void> run(
    double seconds, [
    FutureOr<void> Function(double k)? each,
  ]) async {
    final n = math.max(1, (seconds * fps).round());
    for (var i = 0; i < n; i++) {
      await each?.call(n == 1 ? 1 : i / (n - 1));
      await t.pump(const Duration(microseconds: 33333));
      zoom += (zoomTarget - zoom) * .14;
      await _frame();
      time += 1 / fps;
    }
  }

  /// Advances the app without filming (for cuts).
  Future<void> quiet(int ms) async {
    final was = recording;
    recording = false;
    for (var i = 0; i < ms ~/ 100; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    recording = was;
  }

  /// A hard cut to a new screen: [go] navigates, then the app settles.
  Future<void> cut(
    FutureOr<void> Function() go, {
    int settle = 1300,
    double zoom = 1,
  }) async {
    await go();
    await quiet(settle);
    this.zoom = zoomTarget = zoom;
    cue('whoosh', .45);
  }

  Future<GameController> game(GameArgs args) async {
    await cut(() async {
      home();
      await quiet(500);
      Get.toNamed<void>(Routes.game, arguments: args);
    });
    // Close-up on the board.
    focus = t.getRect(find.byType(InteractiveViewer).first).center;
    zoom = zoomTarget = 1.45;
    return Get.find<GameController>();
  }

  /// Zooms out while the game moves on to its result screen.
  Future<void> toResult([double seconds = .9]) async {
    zoomTarget = 1;
    await run(seconds);
  }

  // ----- Finger ----------------------------------------------------------------

  Future<void> moveTo(Offset p, {double dur = .38}) async {
    final from = fingerAlpha > 0 && finger != null
        ? finger!
        : p + const Offset(50, 170);
    final a0 = fingerAlpha;
    await run(dur, (k) {
      finger = Offset.lerp(from, p, ease(k));
      fingerAlpha = math.max(a0, (k * 2).clamp(0.0, 1.0));
    });
  }

  void press() => _pressAt = time;

  /// App point → canvas point, with the current zoom.
  Offset toCanvas(Offset p) {
    final f = phone.topLeft + focus * r;
    return f + (phone.topLeft + p * r - f) * zoom;
  }

  Rect get phoneNow => Rect.fromPoints(
    toCanvas(Offset.zero),
    toCanvas(Offset(appSize.width, appSize.height)),
  );

  Future<void> hideFinger() async {
    if (fingerAlpha == 0) return;
    await run(.22, (k) => fingerAlpha = 1 - k);
    finger = null;
  }

  Offset headOf(GameController c, int id) {
    final rect = t.getRect(find.byType(InteractiveViewer).first);
    final s = rect.width / c.puzzle.cols;
    final hd = c.byId[id]!.head;
    return rect.topLeft + Offset((hd.col + .5) * s, (hd.row + .5) * s);
  }

  Future<void> tapArrow(GameController c, int id, {double after = .42}) async {
    await moveTo(headOf(c, id));
    press();
    c.tapArrow(id);
    await run(after);
  }

  /// Taps a widget. With [real] false only the finger moves (for buttons
  /// that would open system screens).
  Future<void> tapWidget(
    Finder f, {
    bool real = true,
    double after = .4,
  }) async {
    await moveTo(t.getCenter(f.first));
    press();
    cue('tap', .5);
    if (real) await t.tap(f.first, warnIfMissed: false);
    await run(after);
  }

  /// A slow finger scroll.
  Future<void> scroll(Offset at, double dy, double dur) async {
    await moveTo(at, dur: .3);
    final g = await t.startGesture(at);
    final n = (dur * fps).round();
    await run(dur, (k) async {
      await g.moveBy(Offset(0, dy / n));
      finger = finger! + Offset(0, dy / n);
    });
    await g.up();
    await hideFinger();
  }

  /// Clears arrows (hint order) every [gap] s, for at most [max] seconds.
  Future<void> solve(
    GameController c, {
    double gap = .09,
    double max = 99,
  }) async {
    final end = time + max;
    var guard = 0;
    while (c.status.value == GameStatus.playing &&
        c.remaining.isNotEmpty &&
        time < end &&
        guard++ < 400) {
      final id = BoardLogic.bestHint(c.puzzle, c.remaining);
      if (id == null) break;
      c.tapArrow(id);
      await run(gap);
    }
  }

  /// Clears arrows off camera until [target] can leave.
  Future<void> freeUp(
    GameController c,
    int target, {
    Set<int> keep = const {},
  }) async {
    for (var guard = 0; guard < 200; guard++) {
      final free = BoardLogic.freeIds(c.puzzle, c.remaining);
      if (free.contains(target)) return;
      final pick = free.where(
        (id) =>
            !keep.contains(id) && id != target && !c.puzzle.frozen.contains(id),
      );
      final id = pick.isNotEmpty
          ? pick.first
          : free.firstWhere((id) => !keep.contains(id) && id != target);
      c.tapArrow(id);
      await quiet(200);
    }
  }

  Future<void> showCard(
    double seconds,
    void Function(Canvas c, double u) paint,
  ) async {
    card = paint;
    _cardAt = time;
    await run(seconds);
    card = null;
  }

  Future<void> endCard() async {
    cue('whoosh', .5);
    final at = time;
    void later(double dt, String file, double vol) =>
        sounds.add({'t': at + dt, 'file': file, 'vol': vol});
    later(Launch.pressAt - .03, 'tap', .9);
    later(Launch.pressAt + .08, 'reward', .8);
    later(2.4, 'star', .6);
    await showCard(4.8, launch.endCard);
  }

  void showBubble(String text) {
    bubble = text;
    _bubbleAt = time;
  }

  // ----- Frame -------------------------------------------------------------------

  Future<void> _frame() async {
    ui.Image? app;
    if (card == null) {
      final b =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      app = await t.runAsync(() => b.toImage(pixelRatio: r));
    }
    final rec = ui.PictureRecorder();
    _paint(Canvas(rec), app);
    final bytes = await t.runAsync(() async {
      final img = await rec.endRecording().toImage(w, h);
      final d = await img.toByteData();
      img.dispose();
      return d!;
    });
    app?.dispose();
    await t.runAsync(() async {
      _ff.stdin.add(bytes!.buffer.asUint8List());
      await _ff.stdin.flush();
    });
    if ((time - 1.0).abs() < .5 / fps) {
      final rec2 = ui.PictureRecorder();
      final again = card == null
          ? await t.runAsync(
              () =>
                  (key.currentContext!.findRenderObject()!
                          as RenderRepaintBoundary)
                      .toImage(pixelRatio: r),
            )
          : null;
      _paint(Canvas(rec2), again);
      await t.runAsync(() async {
        final img = await rec2.endRecording().toImage(w, h);
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$out/$id.cover.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }
  }

  void _paint(Canvas c, ui.Image? app) {
    c.drawRect(
      Rect.fromLTWH(0, 0, w + .0, h + .0),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, h + .0),
          [const Color(0xFF151A2B), bg, const Color(0xFF07080D)],
          [0, .55, 1],
        ),
    );
    if (card != null) {
      card!(c, time - _cardAt);
      return;
    }
    // Soft glow behind the phone.
    c.drawCircle(
      phone.center,
      620,
      Paint()
        ..shader = ui.Gradient.radial(phone.center, 620, [
          const Color(0x332E4BFF),
          const Color(0x00000000),
        ]),
    );

    // Hook line: the old one lifts away, the new one rises in.
    final k = ((time - _hookAt) / .4).clamp(0.0, 1.0);
    void hookText(Hook text, double alpha, double dy) {
      if (text.isEmpty || alpha <= 0) return;
      final p = para([for (final (s, hi) in text) (s, hi ? gold : ink)], 78);
      c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
      c.drawParagraph(p, Offset((w - p.width) / 2, 330 - p.height / 2 + dy));
      c.restore();
    }

    if (k < .45) hookText(_oldHook, 1 - k / .45, -30 * k / .45);
    final kn = ((k - .4) / .6).clamp(0.0, 1.0);
    hookText(hook, kn, 30 * (1 - Curves.easeOut.transform(kn)));

    // Phone (close-up on the board while playing, kept below the hook).
    final ph = phoneNow;
    c.save();
    c.clipRect(Rect.fromLTRB(0, zoom > 1.02 ? 470 : 0, w + .0, h + .0));
    final body = RRect.fromRectAndRadius(
      ph.inflate(16 * zoom),
      Radius.circular(66 * zoom),
    );
    c.drawRRect(
      body.shift(const Offset(0, 18)),
      Paint()
        ..color = const Color(0x99000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30),
    );
    c.drawRRect(body, Paint()..color = const Color(0xFF1B1E29));
    c.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFF3A4050),
    );
    if (app != null) {
      c.save();
      c.clipRRect(RRect.fromRectAndRadius(ph, Radius.circular(52 * zoom)));
      c.drawImageRect(
        app,
        Rect.fromLTWH(0, 0, app.width + .0, app.height + .0),
        ph,
        Paint()..filterQuality = FilterQuality.high,
      );
      c.restore();
    }
    c.restore();
    // Soft edge where a zoomed phone meets the hook area.
    if (zoom > 1.02) {
      final a = ((zoom - 1) * 4).clamp(0.0, 1.0);
      c.drawRect(
        Rect.fromLTRB(0, 470, w + .0, 570),
        Paint()
          ..shader = ui.Gradient.linear(
            const Offset(0, 470),
            const Offset(0, 570),
            [bg.withValues(alpha: a), bg.withValues(alpha: 0)],
          ),
      );
    }

    // Chat bubble (challenge video).
    if (bubble != null) {
      final bk = Curves.easeOutBack.transform(
        ((time - _bubbleAt) / .35).clamp(0.0, 1.0),
      );
      final p = para([(bubble!, const Color(0xFF111111))], 46, maxWidth: 620);
      final box = Rect.fromCenter(
        center: Offset(w / 2, phone.top + 260),
        width: p.longestLine + 80,
        height: p.height + 50,
      );
      c.save();
      c.translate(box.center.dx, box.bottom);
      c.scale(bk);
      c.translate(-box.center.dx, -box.bottom);
      c.drawRRect(
        RRect.fromRectAndRadius(
          box.shift(const Offset(0, 10)),
          const Radius.circular(40),
        ),
        Paint()
          ..color = const Color(0x66000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
      );
      c.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(40)),
        Paint()..color = const Color(0xFFDCF8C6),
      );
      c.drawPath(
        Path()
          ..moveTo(box.right - 90, box.bottom - 2)
          ..lineTo(box.right - 40, box.bottom + 34)
          ..lineTo(box.right - 40, box.bottom - 2)
          ..close(),
        Paint()..color = const Color(0xFFDCF8C6),
      );
      c.drawParagraph(
        p,
        Offset(box.center.dx - p.width / 2, box.center.dy - p.height / 2),
      );
      c.restore();
    }

    // Finger + tap ripple.
    if (finger != null && fingerAlpha > 0) {
      final pos = toCanvas(finger!);
      final pk = ((time - _pressAt) / .35).clamp(0.0, 1.0);
      if (pk < 1) {
        c.drawCircle(
          pos,
          24 + 60 * pk,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 7
            ..color = Colors.white.withValues(
              alpha: (1 - pk) * .9 * fingerAlpha,
            ),
        );
      }
      final dip = pk < 1 ? math.sin(pk * math.pi) * 8 : 0.0;
      final hand = para([('👆', Colors.white)], 130, maxWidth: 260);
      c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, fingerAlpha));
      c.drawParagraph(hand, Offset(pos.dx - 134, pos.dy - 14 + dip));
      c.restore();
    }
  }
}

// ----- The eight videos -----------------------------------------------------------

typedef Video = ({
  String skin,
  String route,
  Future<void> Function(Rec r) film,
});

const _b = true;
const _n = false;

LevelResult _cleared(GameArgs args, {int? bestMs}) => LevelResult(
  args: args,
  stars: 3,
  taps: 23,
  crashes: 0,
  heartsLeft: 3,
  hintsUsed: 0,
  duration: const Duration(seconds: 72),
  earnedHint: false,
  firstClear: true,
  streak: 0,
  arrows: 23,
  outcome: const BoardOutcome(newPicture: true, albumCount: 13, unlocked: []),
  previousBestMs: bestMs,
);

/// Taps a few arrows with the finger, nearest first; [crashAt] taps a blocked
/// one at that step.
Future<void> fingerTaps(Rec r, GameController c, int n, {int? crashAt}) async {
  var at = const Offset(195, 420);
  for (var i = 0; i < n; i++) {
    final free = BoardLogic.freeIds(c.puzzle, c.remaining).toSet();
    final pool = i == crashAt
        ? c.remaining.where(
            (id) => !free.contains(id) && !c.puzzle.isLocked(id, c.remaining),
          )
        : free;
    if (pool.isEmpty) continue;
    final list = pool.toList()
      ..sort(
        (a, b) => (r.headOf(c, a) - at).distanceSquared.compareTo(
          (r.headOf(c, b) - at).distanceSquared,
        ),
      );
    at = r.headOf(c, list.first);
    await r.tapArrow(c, list.first, after: i == crashAt ? .75 : .42);
  }
}

final videos = <String, Video>{
  // 1. Trailer.
  '01_trailer': (
    skin: 'daylight',
    route: Routes.shell,
    film: (r) async {
      final c = await r.game(const GameArgs.campaign(20));
      r.say([
        ('A puzzle that turns\ninto a ', _n),
        ('picture', _b),
        (' 🎨', _n),
      ]);
      await r.start();
      await r.run(1.3);
      r.say([('Tap the arrows in\nthe ', _n), ('right order', _b)]);
      await fingerTaps(r, c, 4, crashAt: 2);
      await r.hideFinger();
      r.say([('Clear the ', _n), ('whole board', _b), ('…', _n)]);
      await r.solve(c, gap: .11);
      await r.toResult();
      r.say([('…and reveal\nthe ', _n), ('picture', _b), ('! 🎨', _n)]);
      await r.run(2.4);

      final s = await r.game(const GameArgs.campaign(112));
      r.say([('Ice, locks & ', _n), ('bombs', _b), (' 💣', _n)]);
      await r.run(.4);
      await r.solve(s, gap: .1, max: 1.5);

      final photo = await Get.find<PhotoService>().save(samplePhoto());
      final pc = await r.game(photo.args);
      r.say([('Turn ', _n), ('your photo', _b), ('\ninto a puzzle 📸', _n)]);
      await r.run(.3);
      await r.solve(pc, gap: .045);
      await r.run(2.0);

      final ch = await r.game(const GameArgs.campaign(87).asChallenge(70));
      r.say([('Race a ', _n), ("friend's time", _b), (' ⚔️', _n)]);
      await r.run(.3);
      await r.solve(ch, gap: .16, max: 1.5);

      await r.cut(() => (home()..toNamed<void>(Routes.daily)));
      r.say([('A new puzzle\n', _n), ('every day', _b), (' 📅', _n)]);
      await r.run(1.5);

      await r.cut(() async {
        home();
        await r.quiet(400);
        Get.find<ShellController>().select(ShellTab.album);
      });
      r.say([('Collect ', _n), ('80+ pictures', _b), (' 🖼️', _n)]);
      await r.run(.4);
      await r.scroll(const Offset(260, 640), -260, 1.1);
      await r.endCard();
    },
  ),

  // 2. How to play.
  '02_how_to_play': (
    skin: 'daylight',
    route: Routes.shell,
    film: (r) async {
      final c = await r.game(const GameArgs.campaign(17));
      r.say([('How to play in\n', _n), ('15 seconds', _b), (' ⏱️', _n)]);
      await r.start();
      await r.run(1.2);
      r.say([('1. ', _b), ('Tap an arrow 👆', _n)]);
      await fingerTaps(r, c, 1);
      await r.run(.3);
      r.say([('2. ', _b), ('Blocked? It ', _n), ('crashes', _b), (' 💥', _n)]);
      await fingerTaps(r, c, 1, crashAt: 0);
      await r.run(.3);
      r.say([('3. ', _b), ('Not sure?\n', _n), ('Press & hold', _b)]);
      final free = BoardLogic.freeIds(c.puzzle, c.remaining).toList();
      final hold = c.remaining.firstWhere(
        (id) => !free.contains(id),
        orElse: () => free.first,
      );
      await r.moveTo(r.headOf(c, hold));
      r.press();
      final hd = c.byId[hold]!.head;
      c.previewAt(hd.col + .5, hd.row + .5);
      await r.run(1.5);
      c.endPreview();
      r.say([('4. ', _b), ('Stuck? Use a ', _n), ('hint', _b), (' 💡', _n)]);
      r.zoomTarget = 1;
      await r.run(.45);
      await r.tapWidget(
        find.byIcon(Icons.lightbulb_outline_rounded),
        real: false,
      );
      c.useHint();
      r.zoomTarget = 1.45;
      await r.run(.7);
      final hinted =
          c.hintId.value ?? BoardLogic.bestHint(c.puzzle, c.remaining)!;
      await r.tapArrow(c, hinted);
      await r.hideFinger();
      r.say([('5. ', _b), ('Clear them all!', _n)]);
      await r.solve(c, gap: .12);
      await r.toResult();
      r.say([('Reveal the ', _n), ('picture', _b), ('\nand earn stars ⭐', _n)]);
      await r.run(2.4);
      await r.endCard();
    },
  ),

  // 3. Every level becomes a picture.
  '03_every_level_a_picture': (
    skin: 'daylight',
    route: Routes.shell,
    film: (r) async {
      const lines = <Hook>[
        [('Every level hides\na ', _n), ('picture', _b), ('… 👀', _n)],
        [('Clear the arrows…', _n)],
        [('…watch it ', _n), ('come to life', _b), (' 🎨', _n)],
        [('Guess the ', _n), ('next one', _b), (' 🤔', _n)],
      ];
      const levels = [18, 29, 32, 16];
      for (var i = 0; i < levels.length; i++) {
        final c = await r.game(GameArgs.campaign(levels[i]));
        r.say(lines[i]);
        if (i == 0) await r.start();
        await r.run(i == 0 ? .9 : .4);
        await r.solve(c, gap: .065);
        await r.toResult();
        await r.run(1.5);
      }
      await r.cut(() async {
        home();
        await r.quiet(400);
        Get.find<ShellController>().select(ShellTab.album);
      });
      r.say([
        ('Collect ', _n),
        ('80+ pictures', _b),
        ('\nin your Picture World 🖼️', _n),
      ]);
      await r.run(.6);
      await r.scroll(const Offset(260, 650), -300, 1.4);
      await r.endCard();
    },
  ),

  // 4. Photo Puzzle.
  '04_photo_puzzle': (
    skin: 'daylight',
    route: Routes.shell,
    film: (r) async {
      await r.quiet(800);
      r.say([('What if ', _n), ('YOUR photo', _b), ('\nwas a puzzle? 📸', _n)]);
      await r.start();
      await r.run(.8);
      await r.tapWidget(find.text('Photo'), real: false, after: .5);
      await r.hideFinger();
      final photo = await Get.find<PhotoService>().save(samplePhoto());
      final c = await r.game(photo.args);
      r.say([('It turns into ', _n), ('arrows', _b), (' 🧩', _n)]);
      await r.run(.5);
      await fingerTaps(r, c, 3);
      await r.hideFinger();
      r.say([('Solve it…', _n)]);
      await r.solve(c, gap: .05);
      await r.toResult();
      r.say([('…to reveal ', _n), ('your photo', _b), (' ✨', _n)]);
      await r.run(2.2);
      r.say([
        ('Pets, trips, selfies…\n', _n),
        ('anything!', _b),
        (' 🐶🏖️', _n),
      ]);
      await r.run(1.6);
      await r.endCard();
    },
  ),

  // 5. Challenge a friend.
  '05_challenge_a_friend': (
    skin: 'daylight',
    route: Routes.shell,
    film: (r) async {
      Get.toNamed<void>(
        Routes.result,
        arguments: _cleared(const GameArgs.campaign(87)),
      );
      await r.quiet(2600);
      r.say([('Beat a level?\n', _n), ('Challenge a friend', _b), (' ⚔️', _n)]);
      await r.start();
      await r.run(.8);
      await r.tapWidget(find.text('Challenge'), real: false, after: .3);
      await r.hideFinger();
      r.showBubble('Can you beat my time? ⏱️ 1:12');
      await r.run(1.6);
      r.bubble = null;
      final c = await r.game(const GameArgs.campaign(87).asChallenge(70));
      r.say([
        ('They race ', _n),
        ('your ghost', _b),
        ('\non the same board 👻', _n),
      ]);
      await r.run(.6);
      await fingerTaps(r, c, 2);
      await r.hideFinger();
      await r.solve(c, gap: .13);
      await r.toResult();
      r.say([('Who is ', _n), ('faster', _b), ('? 🏆', _n)]);
      await r.run(2.4);
      r.say([('Tag a friend ', _n), ("you'd beat", _b), (' 😏', _n)]);
      await r.run(1.2);
      await r.endCard();
    },
  ),

  // 6. Ice, locks & bombs.
  '06_ice_locks_bombs': (
    skin: 'daylight',
    route: Routes.shell,
    film: (r) async {
      final big = await r.game(const GameArgs.campaign(200));
      r.say([('Think arrow puzzles\nare ', _n), ('easy', _b), ('? 😏', _n)]);
      await r.start();
      await r.run(1.4);

      final ice = await r.game(const GameArgs.campaign(26));
      final iceId = ice.puzzle.frozen.first;
      await r.freeUp(ice, iceId);
      await r.quiet(400);
      r.say([('🧊 ', _n), ('Ice', _b), (': tap to crack…', _n)]);
      await r.run(.3);
      await r.tapArrow(ice, iceId, after: .6);
      r.say([('…tap again to ', _n), ('free it', _b)]);
      await r.tapArrow(ice, iceId, after: .7);
      await r.hideFinger();

      final lk = await r.game(const GameArgs.campaign(46));
      final locked = lk.puzzle.locks.keys.first;
      final keyId = lk.puzzle.locks[locked]!;
      await r.freeUp(lk, keyId, keep: {locked});
      await r.quiet(400);
      r.say([
        ('🔒 ', _n),
        ('Locked', _b),
        ('? Free the\ngolden key first', _n),
      ]);
      await r.run(.3);
      await r.tapArrow(lk, locked, after: .6);
      await r.tapArrow(lk, keyId, after: .5);
      r.say([('…and the lock ', _n), ('opens', _b), (' 🔓', _n)]);
      await r.run(.8);
      await r.hideFinger();

      final bm = await r.game(const GameArgs.campaign(87));
      final bomb = bm.puzzle.bombs.first;
      await r.freeUp(bm, bomb);
      await r.quiet(400);
      r.say([
        ('💣 ', _n),
        ('Bombs', _b),
        (' clear\neverything around them', _n),
      ]);
      await r.run(.3);
      await r.tapArrow(bm, bomb, after: 1.3);
      await r.hideFinger();

      final z = await r.game(const GameArgs.campaign(200));
      r.say([('200 levels', _b), (', up to\ngiant expert boards', _n)]);
      await r.run(.6);
      z.cycleZoom();
      await r.run(1.3);
      z.cycleZoom();
      await r.run(1.0);
      big.isClosed; // keep the analyzer quiet about the first board
      await r.endCard();
    },
  ),

  // 7. Zen & music.
  '07_zen_and_music': (
    skin: 'midnight',
    route: Routes.shell,
    film: (r) async {
      final c = await r.game(const GameArgs.zen(0));
      r.say([('Sound ON', _b), (' 🔊\nevery arrow plays a note', _n)]);
      await r.start();
      await r.run(.9);
      await fingerTaps(r, c, 3);
      await r.hideFinger();
      r.say([('No timer. No hearts.\n', _n), ('Just calm', _b), (' 😌', _n)]);
      await r.solve(c, gap: .24);
      await r.toResult();
      r.say([('…and a ', _n), ('picture', _b), (' at the end 🎨', _n)]);
      await r.run(2.0);
      await r.cut(() => (home()..toNamed<void>(Routes.themes)));
      r.say([('Every theme is ', _n), ('free', _b), (' 🎨', _n)]);
      await r.run(.5);
      await r.tapWidget(find.text('Neon'), after: .8);
      await r.hideFinger();
      final z = await r.game(const GameArgs.zen(1));
      r.say([('Midnight, Neon', _b), ('\n& more ✨', _n)]);
      await r.run(.4);
      await r.solve(z, gap: .2, max: 1.6);
      await r.endCard();
    },
  ),

  // 8. Modes & brain report.
  '08_ways_to_play': (
    skin: 'daylight',
    route: Routes.shell,
    film: (r) async {
      await r.quiet(800);
      r.say([('One app.\n', _n), ('8 ways to play', _b), (' 🎮', _n)]);
      await r.start();
      await r.run(.8);
      await r.scroll(const Offset(200, 600), -230, 1.2);
      await r.cut(() => (home()..toNamed<void>(Routes.daily)));
      r.say([('📅 A new puzzle\n', _n), ('every day', _b)]);
      await r.run(1.5);
      final t = await r.game(const GameArgs.timed(2));
      r.say([('⏱️ ', _n), ('Beat the clock', _b)]);
      await r.run(.3);
      await fingerTaps(r, t, 3);
      await r.hideFinger();
      final e = await r.game(const GameArgs.endless(4));
      r.say([('♾️ ', _n), ('Endless', _b), (' boards', _n)]);
      await r.run(.3);
      await r.solve(e, gap: .12, max: 1.2);
      await r.cut(() async {
        home();
        await r.quiet(400);
        Get.find<ShellController>().select(ShellTab.profile);
      });
      r.say([('🧠 Track your ', _n), ('brain skills', _b)]);
      await r.run(1.4);
      WeeklyReportSheet.show();
      await r.quiet(900);
      r.say([('📈 A weekly ', _n), ('brain report', _b)]);
      await r.run(1.8);
      await r.endCard();
    },
  ),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final out = Platform.environment['PROMO_OUT'];
  final ids = (Platform.environment['PROMO_IDS'] ?? '').split(',').toSet();

  setUpAll(loadReelFonts);

  for (final MapEntry(key: id, value: v) in videos.entries) {
    if (out == null || !ids.contains(id)) continue;
    testWidgets('film $id', (t) async {
      t.view.physicalSize = appSize * 2;
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      Directory(out).createSync(recursive: true);

      await setupServices(
        skin: v.skin,
        tweak: (s) {
          seedV2(s);
          s.m[StorageKeys.hints] = 9;
          s.m[StorageKeys.seenArrowTypes] = ['ice', 'lock', 'bomb'];
          s.m['ghost.L87'] = [
            for (var i = 0; i < 60; i++) '$i:${600 + i * 900}',
          ].join(',');
        },
      );
      final rec = Rec(t, id, out);
      Get.delete<AudioService>(force: true);
      Get.put<AudioService>(
        RecordingAudio(Get.find<SettingsService>(), rec),
        permanent: true,
      );
      await t.pumpWidget(RepaintBoundary(key: rec.key, child: app(v.route)));
      await rec.quiet(1200);
      await v.film(rec);
      await rec.finish();

      await rec.quiet(2500);
      await t.pumpWidget(const SizedBox());
      await rec.quiet(3000);
      await Get.deleteAll(force: true);
      Get.reset();
      // Let any leftover game timers run out.
      await t.pump(const Duration(minutes: 10));
    }, timeout: const Timeout(Duration(minutes: 20)));
  }
}
