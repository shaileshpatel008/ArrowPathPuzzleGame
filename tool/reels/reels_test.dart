// Instagram / YouTube Shorts reels from real game boards.
//
// Don't run this directly; use `python3 tool/reels/make_reels.py` which
// passes REEL_OUT / REEL_IDS, mixes the game sounds and encodes the MP4s.
//
// Each reel (1080×1920, 30 fps, about 14 s):
//   hook text on top → finger taps a few arrows → one deliberate crash →
//   fast satisfying cascade → picture reveal → end card (Free on Google Play).
// Nothing important sits in the top 220 px or the bottom 360 px, where
// Instagram puts its header, caption and buttons. Hook and board also stay
// inside the 3:4 crop of the profile grid (y 240–1680).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:arrowpathpuzzle/app/core/widgets/painters.dart';
import 'package:arrowpathpuzzle/app/core/widgets/shape_picture.dart';
import 'package:arrowpathpuzzle/app/data/game/board_logic.dart';
import 'package:arrowpathpuzzle/app/data/game/level_catalog.dart';
import 'package:arrowpathpuzzle/app/data/game/puzzle.dart';
import 'package:arrowpathpuzzle/app/data/game/shape_library.dart';
import 'package:arrowpathpuzzle/app/data/services/audio_service.dart';
import 'package:arrowpathpuzzle/app/modules/game/views/board_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/helpers/test_app.dart';
import 'reel_specs.dart';

const w = 1080;
const h = 1920;
const fps = 30;

const bg = Color(0xFF0B0D14);
const ink = Color(0xFFF2F4F8);
const gold = Color(0xFFFFC21A);
const red = Color(0xFFFF3B47);
const muted = Color(0xFF9AA1B5);

/// Where the board lives on the 1080×1920 canvas.
const boardArea = Rect.fromLTWH(40, 480, 1000, 1050);

class Timeline {
  Timeline(this.spec) {
    final shape = ShapeLibrary.byId(spec.shape);
    puzzle = LevelCatalog.build(
      BoardRecipe(
        shape: shape,
        size: spec.size,
        rows: spec.rows,
        cols: spec.cols,
        seed: spec.seed,
        difficulty: spec.difficulty,
        maxLength: spec.maxLength,
      ),
    );
    byId = {for (final s in puzzle.snakes) s.id: s};

    // Solve, always picking the next free arrow nearest the last one so the
    // finger moves naturally.
    final alive = {for (final s in puzzle.snakes) s.id};
    var at = const Offset(0, 0);
    while (alive.isNotEmpty) {
      final free = BoardLogic.freeIds(puzzle, alive);
      free.sort((a, b) {
        final da = (_cellOf(byId[a]!.head) - at).distanceSquared;
        final db = (_cellOf(byId[b]!.head) - at).distanceSquared;
        return da.compareTo(db);
      });
      final id = free.isEmpty
          ? BoardLogic.bestHint(puzzle, alive)!
          : free.first;
      alive.remove(id);
      order.add(id);
      at = _cellOf(byId[id]!.head);
    }

    // Timing.
    var t = start;
    final slow = math.min(spec.slowTaps, order.length);
    for (var i = 0; i < order.length; i++) {
      if (i < slow) {
        if (spec.crash && i == 2) {
          _planCrash(i, t);
          t += crashLength + .25;
        }
        taps.add(t);
        exitAt[order[i]] = t;
        t += slowGap;
      } else {
        final rest = order.length - slow;
        final gap = (spec.cascade / math.max(1, rest)).clamp(.045, .2);
        exitAt[order[i]] = t;
        t += gap;
      }
    }
    clearEnd = exitAt[order.last]! + exitTime;
    revealEnd = clearEnd + (spec.reveal ? reveal : .5);
    length = revealEnd + endCard;
  }

  final ReelSpec spec;
  late final Puzzle puzzle;
  late final Map<int, Snake> byId;
  final order = <int>[];
  final exitAt = <int, double>{};
  final taps = <double>[];

  static const start = 1.1;
  static const slowGap = .78;
  static const exitTime = .42;
  static const reveal = 1.5;
  static const endCard = 2.6;
  static const crashLength = .55;

  int? crashId;
  double crashAt = -1;
  double crashDist = 0;
  late final double clearEnd;
  late final double revealEnd;
  late final double length;

  Offset _cellOf(Cell c) => Offset(c.col + .5, c.row + .5);

  void _planCrash(int index, double t) {
    final alive = order.sublist(index).toSet()
      ..addAll(byId.keys.where((id) => !order.contains(id)));
    final grid = BoardLogic.occupancy(puzzle, alive);
    final last = _cellOf(byId[order[index - 1]]!.head);
    int? best;
    var bestScore = double.infinity;
    for (final id in alive) {
      final ray = BoardLogic.cast(puzzle, byId[id]!, grid);
      if (ray.isClear) continue;
      final d = (_cellOf(byId[id]!.head) - last).distance;
      // Close to the finger, with a visible run-up before the hit.
      final score = d - ray.cells.length * .8;
      if (score < bestScore) {
        bestScore = score;
        best = id;
        crashDist = ray.cells.length + .0;
        // Packed boards: just bump into the arrow in front.
      }
    }
    if (best == null) return;
    crashId = best;
    crashAt = t;
  }

  /// Seconds into the crash animation, or null.
  double? crashPhase(double t) =>
      crashId == null || t < crashAt || t > crashAt + crashLength
      ? null
      : t - crashAt;

  int clearedAt(double t) =>
      exitAt.values.where((s) => s + exitTime * .5 <= t).length;

  /// Sound cues for make_reels.py.
  List<Map<String, Object>> sounds() {
    final out = <Map<String, Object>>[];
    for (final t in taps) {
      out.add({'t': t - .04, 'file': 'tap', 'vol': .7});
    }
    if (crashId != null) {
      out
        ..add({'t': crashAt - .04, 'file': 'tap', 'vol': .7})
        ..add({'t': crashAt + .16, 'file': 'crash', 'vol': .9});
    }
    for (final (i, id) in order.indexed) {
      final n = AudioService.noteFor(i + 1, order.length);
      out.add({
        't': exitAt[id]!,
        'file': 'note_${n.toString().padLeft(2, '0')}',
        'vol': .75,
      });
    }
    out
      ..add({'t': clearEnd, 'file': 'win', 'vol': .9})
      ..add({'t': revealEnd + .3, 'file': 'star', 'vol': .7});
    return out;
  }
}

// ----- Painting ---------------------------------------------------------------

ui.Paragraph para(
  List<(String, Color)> spans,
  double size, {
  double maxWidth = 1000,
  TextAlign align = TextAlign.center,
  FontWeight weight = FontWeight.w700,
  String family = 'SpaceGrotesk',
}) {
  final b = ui.ParagraphBuilder(
    ui.ParagraphStyle(textAlign: align, maxLines: 3, height: 1.12),
  );
  for (final (text, colour) in spans) {
    b.pushStyle(
      ui.TextStyle(
        color: colour,
        fontSize: size,
        fontWeight: weight,
        fontFamily: family,
        fontFamilyFallback: const ['Inter', 'NotoDeva', 'Emoji'],
        shadows: const [
          Shadow(
            color: Color(0xCC000000),
            blurRadius: 18,
            offset: Offset(0, 4),
          ),
        ],
      ),
    );
    b.addText(text);
    b.pop();
  }
  return b.build()..layout(ui.ParagraphConstraints(width: maxWidth));
}

double ease(double k) => Curves.easeInOut.transform(k.clamp(0.0, 1.0));

void paintReel(Canvas canvas, Timeline tl, double t) {
  final spec = tl.spec;
  final p = tl.puzzle;
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, w + .0, h + .0),
    Paint()..color = bg,
  );

  // --- Hook (top) / end card -------------------------------------------------
  final endK = ((t - tl.revealEnd) / .35).clamp(0.0, 1.0);
  if (endK < 1) {
    final hook = para([
      for (final (text, hi) in spec.hook) (text, hi ? gold : ink),
    ], spec.hookSize);
    canvas.save();
    canvas.translate(0, -40 * endK);
    canvas.drawParagraph(hook, Offset(40, 335 - hook.height / 2));
    canvas.restore();
    if (endK > 0) {
      canvas.drawRect(
        const Rect.fromLTWH(0, 180, 1080, 300),
        Paint()..color = bg.withValues(alpha: endK),
      );
    }
  }

  // --- Board -------------------------------------------------------------------
  final cell = math.min(boardArea.width / p.cols, boardArea.height / p.rows);
  final board = Rect.fromCenter(
    center: boardArea.center,
    width: cell * p.cols,
    height: cell * p.rows,
  );
  final appear = ease(t / .35);
  final boardFade = t < tl.clearEnd
      ? 1.0
      : 1 - ((t - tl.clearEnd) / .35).clamp(0.0, 1.0);
  final stroke = math.max(strokeFor(p.difficulty, 0), .2);

  if (boardFade > 0) {
    canvas.save();
    canvas.clipRect(const Rect.fromLTRB(0, 455, 1080, 1545));
    canvas.translate(board.center.dx, board.center.dy);
    final s = .94 + .06 * appear;
    canvas.scale(s, s);
    canvas.translate(-board.width / 2, -board.height / 2);

    // Faint grid dots where the shape is.
    final dot = Paint()
      ..color = ink.withValues(alpha: .16 * boardFade * appear);
    for (var r = 0; r < p.rows; r++) {
      for (var c = 0; c < p.cols; c++) {
        if (!p.mask.contains(r, c)) continue;
        canvas.drawCircle(
          Offset((c + .5) * cell, (r + .5) * cell),
          cell * .06,
          dot,
        );
      }
    }

    final crash = tl.crashPhase(t);
    for (final snake in p.snakes) {
      final startAt = tl.exitAt[snake.id]!;
      var offset = 0.0;
      var colour = ink;
      if (t >= startAt) {
        final k = (t - startAt) / Timeline.exitTime;
        if (k >= 1) continue;
        offset = Curves.easeIn.transform(k) * _travel(p, snake);
        colour = gold;
      } else if (snake.id == tl.crashId && crash != null) {
        // Shoot forward, hit, bounce back.
        const hit = .16;
        offset = crash < hit
            ? Curves.easeIn.transform(crash / hit) * (tl.crashDist + .35)
            : (tl.crashDist + .35) *
                  (1 -
                      Curves.easeOut.transform(
                        ((crash - hit) / .3).clamp(0, 1),
                      ));
        colour = red;
      }
      paintSnake(
        canvas,
        snake,
        cell,
        offset,
        1,
        colour.withValues(alpha: appear * boardFade),
        null,
        stroke,
      );
    }
    canvas.restore();

    // Crash flash and "−1 ❤".
    if (crash != null && crash > .14) {
      final k = ((crash - .14) / (Timeline.crashLength - .14)).clamp(0.0, 1.0);
      final label = para([('−1 ❤', red)], 84);
      final head = tl.byId[tl.crashId!]!.head;
      final at = Offset(
        board.left + (head.col + .5) * cell,
        board.top + (head.row + .5) * cell - 60 - 50 * k,
      );
      canvas.saveLayer(
        null,
        Paint()..color = Color.fromRGBO(0, 0, 0, 1 - k * k),
      );
      canvas.drawParagraph(
        label,
        Offset(at.dx - 500, at.dy - label.height / 2),
      );
      canvas.restore();
    }
  }

  // --- Picture reveal -----------------------------------------------------------
  if (spec.reveal && t >= tl.clearEnd) {
    final mask = ShapeLibrary.byId(spec.shape).mask(18);
    final side = math.min(boardArea.width, boardArea.height) * .86;
    final k = ((t - tl.clearEnd) / (Timeline.reveal * .9)).clamp(0.0, 1.0);
    canvas.save();
    canvas.translate(
      boardArea.center.dx - side / 2,
      boardArea.center.dy - side / 2 - 40,
    );
    PicturePainter(
      mask: mask,
      shades: ShapeLibrary.byId(spec.shape).shades.map(Color.new).toList(),
      silhouette: null,
      t: k,
    ).paint(canvas, Size(side, side));
    canvas.restore();
  }

  // --- Progress line under the board while playing -------------------------------
  if (t < tl.clearEnd) {
    final total = tl.order.length;
    final done = math.min(total, tl.clearedAt(t));
    final line = para([('$done', gold), (' / $total', muted)], 40);
    canvas.drawParagraph(line, Offset(40, boardArea.bottom + 14));
  }

  // --- Finger -------------------------------------------------------------------
  final finger = _fingerAt(tl, t, board, cell);
  if (finger != null) {
    final (pos, press, alpha) = finger;
    if (press > 0) {
      canvas.drawCircle(
        pos,
        30 + 70 * press,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..color = Colors.white.withValues(alpha: (1 - press) * .8 * alpha),
      );
    }
    final hand = para([('👆', Colors.white)], 150, maxWidth: 300);
    final s = 1 - .1 * math.sin(press * math.pi);
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.scale(s, s);
    canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
    // Fingertip sits on the arrow head.
    canvas.drawParagraph(hand, const Offset(-150 - 4, -18));
    canvas.restore();
    canvas.restore();
  }

  // --- End card -------------------------------------------------------------------
  if (endK > 0) {
    canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, endK));
    canvas.translate(0, 30 * (1 - endK));
    canvas.save();
    canvas.translate(540 - 300, 236);
    LogoPainter(1, ink).paint(canvas, const Size(74, 74));
    canvas.restore();
    final name = para(
      [('Arrow Path Puzzle', ink)],
      64,
      maxWidth: 600,
      align: TextAlign.left,
    );
    canvas.drawParagraph(name, const Offset(540 - 210, 238));
    final pill = RRect.fromRectAndRadius(
      const Rect.fromLTWH(170, 348, 740, 104),
      const Radius.circular(52),
    );
    canvas.drawRRect(pill, Paint()..color = gold);
    final cta = para([(spec.endCta, bg)], 50, maxWidth: 740);
    canvas.drawParagraph(cta, Offset(170, 400 - cta.height / 2));
    final sub = para([(spec.endSub, ink)], 56);
    canvas.drawParagraph(sub, Offset(40, boardArea.bottom - 10));
    canvas.restore();
  }
}

/// Finger position, press (0..1 ripple) and opacity at [t].
(Offset, double, double)? _fingerAt(
  Timeline tl,
  double t,
  Rect board,
  double cell,
) {
  final events = <(double, Cell)>[
    for (final (i, at) in tl.taps.indexed) (at, tl.byId[tl.order[i]]!.head),
  ];
  if (tl.crashId != null) {
    events
      ..add((tl.crashAt, tl.byId[tl.crashId!]!.head))
      ..sort((a, b) => a.$1.compareTo(b.$1));
  }
  if (events.isEmpty) return null;
  Offset at(Cell c) =>
      Offset(board.left + (c.col + .5) * cell, board.top + (c.row + .5) * cell);

  final last = events.last.$1;
  final fadeIn = ((t - .4) / .3).clamp(0.0, 1.0);
  final fadeOut = 1 - ((t - last - .35) / .3).clamp(0.0, 1.0);
  final alpha = fadeIn * fadeOut;
  if (alpha <= 0) return null;

  // Before the first tap: rest just below the first target.
  if (t <= events.first.$1) {
    final target = at(events.first.$2);
    final k = ease((t - (events.first.$1 - .45)) / .45);
    final from = target + const Offset(60, 160);
    return (Offset.lerp(from, target, k)!, 0, alpha);
  }
  for (var i = 0; i < events.length; i++) {
    final (time, c) = events[i];
    final next = i + 1 < events.length ? events[i + 1] : null;
    if (next == null || t < next.$1) {
      final pos = at(c);
      final press = ((t - time) / .3).clamp(0.0, 1.0);
      if (next == null) return (pos, press >= 1 ? 0 : press, alpha);
      // Glide to the next target in the last .4 s before its tap.
      final k = ease((t - (next.$1 - .4)) / .4);
      return (Offset.lerp(pos, at(next.$2), k)!, press >= 1 ? 0 : press, alpha);
    }
  }
  return null;
}

double _travel(Puzzle p, Snake snake) {
  final d = snake.direction;
  final hd = snake.head;
  final toEdge = d.dRow < 0
      ? hd.row
      : d.dRow > 0
      ? p.rows - 1 - hd.row
      : d.dCol < 0
      ? hd.col
      : p.cols - 1 - hd.col;
  return toEdge + snake.length + 1.0;
}

// ----- Runner -----------------------------------------------------------------

Future<void> loadFile(String family, List<String> paths) async {
  final loader = FontLoader(family);
  var any = false;
  for (final path in paths) {
    final f = File(path);
    if (!f.existsSync()) continue;
    any = true;
    loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
  }
  if (any) await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final out = Platform.environment['REEL_OUT'];
  final ids = (Platform.environment['REEL_IDS'] ?? '')
      .split(',')
      .where((s) => s.isNotEmpty)
      .toSet();

  setUpAll(() async {
    await loadFonts();
    await loadFile('NotoDeva', [
      '/usr/share/fonts/truetype/noto/NotoSansDevanagari-Bold.ttf',
      '/usr/share/fonts/truetype/noto/NotoSansDevanagari-Regular.ttf',
    ]);
    await loadFile('Emoji', [
      '/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf',
    ]);
  });

  test('every reel has a solvable board and a sensible length', () {
    for (final spec in reels) {
      final tl = Timeline(spec);
      expect(tl.order.length, tl.puzzle.snakes.length, reason: spec.id);
      if (spec.crash) expect(tl.crashId, isNotNull, reason: spec.id);
      expect(tl.length, inInclusiveRange(9, 20), reason: spec.id);
    }
  });

  for (final spec in reels) {
    if (out == null || (ids.isNotEmpty && !ids.contains(spec.id))) continue;
    testWidgets('render ${spec.id}', (t) async {
      await t.runAsync(() async {
        final tl = Timeline(spec);
        Directory(out).createSync(recursive: true);
        File('$out/${spec.id}.json').writeAsStringSync(
          jsonEncode({'length': tl.length, 'sounds': tl.sounds()}),
        );
        final ff = await Process.start('ffmpeg', [
          '-y',
          '-loglevel',
          'error',
          '-f',
          'rawvideo',
          '-pix_fmt',
          'rgba',
          '-s',
          '${w}x$h',
          '-r',
          '$fps',
          '-i',
          '-',
          '-c:v',
          'libx264',
          '-preset',
          'medium',
          '-crf',
          '19',
          '-pix_fmt',
          'yuv420p',
          '$out/${spec.id}.video.mp4',
        ]);
        final frames = (tl.length * fps).ceil();
        for (var f = 0; f < frames; f++) {
          final rec = ui.PictureRecorder();
          paintReel(Canvas(rec), tl, f / fps);
          final pic = rec.endRecording();
          final img = await pic.toImage(w, h);
          pic.dispose();
          final data = await img.toByteData();
          img.dispose();
          ff.stdin.add(data!.buffer.asUint8List());
          await ff.stdin.flush();
          if (f == fps) {
            // A still for the cover / quick checks.
            final r2 = ui.PictureRecorder();
            paintReel(Canvas(r2), tl, f / fps);
            final i2 = await r2.endRecording().toImage(w, h);
            final png = await i2.toByteData(format: ui.ImageByteFormat.png);
            File('$out/${spec.id}.cover.png')
                .writeAsBytesSync(png!.buffer.asUint8List());
          }
        }
        await ff.stdin.close();
        final code = await ff.exitCode;
        expect(code, 0);
      });
    }, timeout: const Timeout(Duration(minutes: 10)));
  }
}
