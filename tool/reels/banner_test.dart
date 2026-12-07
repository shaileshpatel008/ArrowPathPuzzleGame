// YouTube channel banner (2560×1440).
//
//   flutter test --no-pub tool/reels/banner_test.dart
//
// Writes marketing/youtube/banner.png and the 150×150 video watermarks
// (watermark.png on a dark tile, watermark_clear.png transparent).
// YouTube shows the banner like this:
//   * TV: the whole image
//   * desktop: the middle strip, 2560×423
//   * phones: the centre "safe area", 1546×423
// Logo and text stay inside the safe area; the pictures sit in the desktop
// strip either side of it; the arrow board fills the rest.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:arrowpathpuzzle/app/core/widgets/painters.dart';
import 'package:arrowpathpuzzle/app/core/widgets/shape_picture.dart';
import 'package:arrowpathpuzzle/app/data/game/level_catalog.dart';
import 'package:arrowpathpuzzle/app/data/game/puzzle.dart';
import 'package:arrowpathpuzzle/app/data/game/shape_library.dart';
import 'package:arrowpathpuzzle/app/modules/game/views/board_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'reels_test.dart';

const bw = 2560.0;
const bh = 1440.0;
const safe = Rect.fromLTWH((bw - 1546) / 2, (bh - 423) / 2, 1546, 423);
const strip = Rect.fromLTWH(0, (bh - 423) / 2, bw, 423);

void paintBanner(Canvas c) {
  c.drawRect(const Rect.fromLTWH(0, 0, bw, bh), Paint()..color = bg);

  // Background: a real board covering everything, faint.
  const cell = 80.0;
  final p = LevelCatalog.build(
    BoardRecipe(
      shape: ShapeLibrary.board,
      size: 18,
      rows: 18,
      cols: 32,
      seed: 11,
      difficulty: Difficulty.hard,
    ),
  );
  final dot = Paint()..color = ink.withValues(alpha: .07);
  for (var r = 0; r < p.rows; r++) {
    for (var col = 0; col < p.cols; col++) {
      c.drawCircle(Offset((col + .5) * cell, (r + .5) * cell), 5, dot);
    }
  }
  final rnd = math.Random(4);
  for (final s in p.snakes) {
    // A few arrows in brand colours, the rest faint white.
    final pick = rnd.nextDouble();
    final colour = pick < .06
        ? gold.withValues(alpha: .55)
        : pick < .09
        ? red.withValues(alpha: .45)
        : ink.withValues(alpha: .16);
    paintSnake(c, s, cell, 0, 1, colour, null, .2);
  }

  // Darken the strip so the pictures and text stand out.
  c.drawRect(
    strip.inflate(60),
    Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, strip.top - 60),
        Offset(0, strip.bottom + 60),
        [
          bg.withValues(alpha: 0),
          bg.withValues(alpha: .93),
          bg.withValues(alpha: .93),
          bg.withValues(alpha: 0),
        ],
        [0, .2, .8, 1],
      ),
  );
  c.drawRect(
    safe.inflate(40),
    Paint()
      ..shader = ui.Gradient.radial(safe.center, safe.width * .6, [
        bg,
        bg.withValues(alpha: 0),
      ]),
  );

  // Pictures either side of the safe area (seen on desktop and TV).
  void picture(String id, Offset centre, double side) {
    final shape = ShapeLibrary.byId(id);
    c.save();
    c.translate(centre.dx - side / 2, centre.dy - side / 2);
    PicturePainter(
      mask: shape.mask(18),
      shades: shape.shades.map(Color.new).toList(),
      silhouette: null,
      t: 1,
    ).paint(c, Size(side, side));
    c.restore();
  }

  final cy = strip.center.dy;
  picture('heart', Offset(125, cy - 10), 230);
  picture('cat', Offset(365, cy + 10), 260);
  picture('rocket', Offset(bw - 365, cy - 5), 270);
  picture('star', Offset(bw - 125, cy + 10), 230);

  // Logo + name + tagline, all inside the safe area.
  final name = para(
    [('Arrow Path Puzzle', ink)],
    132,
    maxWidth: 1400,
    align: TextAlign.left,
  );
  const logo = 170.0;
  const gap = 44.0;
  final rowW = logo + gap + name.longestLine;
  final left = safe.center.dx - rowW / 2;
  final top = safe.top + 40;
  c.save();
  c.translate(left, top);
  LogoPainter(1, ink).paint(c, const Size(logo, logo));
  c.restore();
  c.drawParagraph(
    name,
    Offset(left + logo + gap, top + logo / 2 - name.height / 2),
  );

  final tag = para(
    [('Tap the arrows. ', ink), ('Reveal the picture.', gold)],
    72,
    maxWidth: safe.width,
  );
  c.drawParagraph(tag, Offset(safe.left, top + logo + 26));

  final sub = para(
    [('New puzzle every day  ·  Free on Google Play', muted)],
    46,
    maxWidth: safe.width,
    weight: FontWeight.w600,
  );
  c.drawParagraph(sub, Offset(safe.left, top + logo + 26 + tag.height + 14));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadReelFonts);

  testWidgets('render banner', (t) async {
    await t.runAsync(() async {
      final rec = ui.PictureRecorder();
      paintBanner(Canvas(rec));
      final img = await rec.endRecording().toImage(bw.toInt(), bh.toInt());
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      final f = File('marketing/youtube/banner.png')
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(png!.buffer.asUint8List());
      expect(f.lengthSync(), lessThan(6 * 1024 * 1024));
    });
  });

  testWidgets('render watermarks', (t) async {
    await t.runAsync(() async {
      for (final (name, tile) in [
        ('watermark', true),
        ('watermark_clear', false),
      ]) {
        final rec = ui.PictureRecorder();
        final c = Canvas(rec);
        const side = 150.0;
        if (tile) {
          // Dark rounded tile with a thin light rim: readable on any frame.
          final r = RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 3, side - 6, side - 6),
            const Radius.circular(34),
          );
          c.drawRRect(r, Paint()..color = bg);
          c.drawRRect(
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..color = ink.withValues(alpha: .35),
          );
        }
        final logo = tile ? 104.0 : 140.0;
        c.translate((side - logo) / 2, (side - logo) / 2);
        LogoPainter(1, ink).paint(c, Size(logo, logo));
        final img = await rec.endRecording().toImage(
          side.toInt(),
          side.toInt(),
        );
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        final f = File('marketing/youtube/$name.png')
          ..writeAsBytesSync(png!.buffer.asUint8List());
        expect(f.lengthSync(), lessThan(1024 * 1024));
      }
    });
  });
}
