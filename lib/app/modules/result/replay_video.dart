import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../config/app_config.dart';
import '../../core/widgets/painters.dart';
import '../../core/widgets/shape_picture.dart';
import '../../data/game/puzzle.dart';
import '../../data/game/shape_library.dart';
import '../../data/models/photo_puzzle.dart';
import '../game/views/board_view.dart';

/// Everything the replay video shows. Texts arrive already translated.
class ReplayScene {
  ReplayScene({
    required this.puzzle,
    required this.order,
    required this.shape,
    required this.title,
    required this.subtitle,
    required this.duration,
    required this.stars,
    required this.clearedLabel,
    required this.solvedLabel,
    required this.challenge,
    required this.storeBadge,
    this.photo,
  }) {
    final n = math.max(1, order.length);
    gap = (4.6 / n).clamp(.06, .26);
    for (final (i, id) in order.indexed) {
      _exitAt[id] = intro + i * gap;
    }
    clearEnd = intro + (n - 1) * gap + exit;
    revealEnd = clearEnd + reveal;
    length = revealEnd + outro;
  }

  final Puzzle puzzle;

  /// Snake ids in the order the player sent them out.
  final List<int> order;
  final ShapeDef shape;

  /// The player's photo, revealed instead of the shape (Photo Puzzle).
  final PhotoPuzzle? photo;
  final String title;
  final String subtitle;
  final Duration duration;
  final int stars;

  /// "Cleared" (followed by "n / total").
  final String clearedLabel;

  /// "Solved in 1:23".
  final String solvedLabel;
  final String challenge;
  final String storeBadge;

  static const intro = .6;
  static const exit = .42;
  static const reveal = 1.4;
  static const outro = 1.8;

  late final double gap;
  late final double clearEnd;
  late final double revealEnd;

  /// Video length in seconds.
  late final double length;

  final _exitAt = <int, double>{};

  int clearedAt(double t) =>
      _exitAt.values.where((start) => start + exit * .5 <= t).length;
}

/// Renders a [ReplayScene] into an MP4 with the native encoder (Android).
abstract final class ReplayVideo {
  static const width = 576;
  static const height = 1024;
  static const fps = 24;
  static const _channel = MethodChannel('arrowpath/replay');

  static bool get supported => !kIsWeb && Platform.isAndroid;

  /// Returns the path of the finished MP4, or null when [cancelled].
  static Future<String?> make(
    ReplayScene scene, {
    required void Function(double progress) onProgress,
    required bool Function() cancelled,
  }) async {
    final frames = (scene.length * fps).ceil();
    await _channel.invokeMethod<void>('start', {
      'width': width,
      'height': height,
      'fps': fps,
      'name': 'arrow-path-${scene.shape.id}.mp4',
    });
    Future<void>? inFlight;
    try {
      for (var f = 0; f < frames; f++) {
        if (cancelled()) {
          await inFlight;
          await _channel.invokeMethod<void>('cancel');
          return null;
        }
        final bytes = await renderFrame(scene, f / fps);
        // Draw the next frame while the encoder works on this one.
        await inFlight;
        inFlight = _channel.invokeMethod<void>('frame', bytes);
        onProgress((f + 1) / frames);
      }
      await inFlight;
      return await _channel.invokeMethod<String>('finish');
    } catch (_) {
      unawaited(_channel.invokeMethod<void>('cancel').catchError((_) {}));
      rethrow;
    }
  }

  /// One frame as raw RGBA bytes.
  static Future<Uint8List> renderFrame(ReplayScene scene, double t) async {
    final recorder = ui.PictureRecorder();
    paintFrame(Canvas(recorder), scene, t);
    final picture = recorder.endRecording();
    final image = await picture.toImage(width, height);
    picture.dispose();
    final data = await image.toByteData();
    image.dispose();
    return data!.buffer.asUint8List();
  }

  static const _bg = Color(0xFF10131C);
  static const _tile = Color(0xFF1B2033);
  static const _muted = Color(0xFFB4BACB);
  static const _ink = Color(0xFF10131C);
  static const _blue = Color(0xFF2E4BFF);
  static const _gold = Color(0xFFF5B700);

  /// Paints the frame at [t] seconds on a [width] × [height] canvas.
  static void paintFrame(Canvas canvas, ReplayScene s, double t) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, width + 0.0, height + 0.0),
      Paint()..color = _bg,
    );

    // Header: brand, level, difficulty.
    canvas.save();
    canvas.translate(40, 44);
    LogoPainter(1, const Color(0xFFF2F4F8)).paint(canvas, const Size(40, 40));
    canvas.restore();
    _text(
      canvas,
      AppConfig.appName,
      const Offset(92, 48),
      size: 26,
      family: 'SpaceGrotesk',
    );
    _text(
      canvas,
      s.title,
      const Offset(40, 118),
      size: 46,
      family: 'SpaceGrotesk',
    );
    _text(
      canvas,
      s.subtitle,
      const Offset(40, 178),
      size: 22,
      color: _muted,
      weight: FontWeight.w500,
    );

    // Board card.
    const card = Rect.fromLTWH(32, 234, 512, 576);
    final cardShape = RRect.fromRectAndRadius(card, const Radius.circular(36));
    canvas.drawRRect(cardShape, Paint()..color = Colors.white);
    final inner = card.deflate(26);
    final p = s.puzzle;
    final cell = math.min(inner.width / p.cols, inner.height / p.rows);
    final board = Rect.fromCenter(
      center: inner.center,
      width: cell * p.cols,
      height: cell * p.rows,
    );

    final boardFade = t < s.clearEnd
        ? 1.0
        : 1 - ((t - s.clearEnd) / .35).clamp(0.0, 1.0);
    if (boardFade > 0) {
      canvas.save();
      canvas.clipRRect(cardShape.deflate(4));
      canvas.translate(board.left, board.top);
      // Thin lines read badly in a small video: never go below "normal".
      final stroke = math.max(strokeFor(p.difficulty, 0), .19);
      for (final snake in p.snakes) {
        final start = s._exitAt[snake.id];
        var offset = 0.0;
        var colour = _ink;
        if (start != null && t >= start) {
          final k = (t - start) / ReplayScene.exit;
          if (k >= 1) continue;
          offset = Curves.easeIn.transform(k) * _travel(p, snake);
          colour = _blue;
        }
        paintSnake(
          canvas,
          snake,
          cell,
          offset,
          1,
          colour.withValues(alpha: boardFade),
          null,
          stroke,
        );
      }
      canvas.restore();
    }

    // Picture reveal once the board is clear.
    if (t >= s.clearEnd) {
      final side = math.min(inner.width, inner.height) * .92;
      final k = ((t - s.clearEnd) / (ReplayScene.reveal * .95)).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(inner.center.dx - side / 2, inner.center.dy - side / 2);
      PicturePainter(
        mask: s.photo?.mask ?? s.shape.mask(18),
        colors: s.photo?.colors.map(Color.new).toList(),
        shades: s.shape.shades.map(Color.new).toList(),
        silhouette: null,
        t: k,
      ).paint(canvas, Size(side, side));
      canvas.restore();
    }

    // Progress: "Cleared 12 / 40" and a clock that runs up to the real time.
    final total = s.order.length;
    final cleared = math.min(total, s.clearedAt(t));
    final share = total == 0 ? 1.0 : cleared / total;
    const row = 842.0;
    if (t < s.clearEnd) {
      _text(
        canvas,
        '${s.clearedLabel} $cleared / $total',
        const Offset(40, row),
        size: 24,
        weight: FontWeight.w600,
        maxWidth: 360,
      );
      final secs = (s.duration.inMilliseconds * share / 1000).floor();
      _text(
        canvas,
        '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}',
        const Offset(376, row),
        size: 24,
        family: 'SpaceGrotesk',
        align: TextAlign.right,
        maxWidth: 160,
      );
    } else {
      _text(
        canvas,
        s.solvedLabel,
        const Offset(40, row),
        size: 24,
        weight: FontWeight.w600,
        maxWidth: 380,
      );
      for (var i = 0; i < 3; i++) {
        final k = ((t - s.revealEnd + .15 - i * .18) / .35).clamp(0.0, 1.0);
        final scale = k == 0 ? 1.0 : Curves.easeOutBack.transform(k);
        _star(
          canvas,
          Offset(452 + i * 38.0, row + 15),
          15 * (i < s.stars ? scale : 1),
          i < s.stars && k > 0 ? _gold : _tile,
        );
      }
    }
    const bar = Rect.fromLTWH(40, 888, 496, 12);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bar, const Radius.circular(6)),
      Paint()..color = _tile,
    );
    if (share > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(bar.left, bar.top, bar.width * share, bar.height),
          const Radius.circular(6),
        ),
        Paint()..color = _blue,
      );
    }

    // Footer call to action.
    _text(
      canvas,
      s.challenge,
      const Offset(40, 930),
      size: 22,
      weight: FontWeight.w600,
      maxWidth: 300,
    );
    final badge = _paragraph(s.storeBadge, size: 17, color: _bg, maxWidth: 200);
    final badgeWidth = math.min(220.0, badge.maxIntrinsicWidth + 36);
    final pill = Rect.fromLTWH(536 - badgeWidth, 922, badgeWidth, 46);
    canvas.drawRRect(
      RRect.fromRectAndRadius(pill, const Radius.circular(23)),
      Paint()..color = Colors.white,
    );
    badge.layout(ui.ParagraphConstraints(width: badgeWidth - 36));
    canvas.drawParagraph(
      badge,
      Offset(pill.left + 18, pill.center.dy - badge.height / 2),
    );
  }

  /// Cells an arrow travels until it is fully off the board.
  static double _travel(Puzzle p, Snake snake) {
    final d = snake.direction;
    final h = snake.head;
    final toEdge = d.dRow < 0
        ? h.row
        : d.dRow > 0
        ? p.rows - 1 - h.row
        : d.dCol < 0
        ? h.col
        : p.cols - 1 - h.col;
    return toEdge + snake.length + 1.0;
  }

  static void _star(Canvas canvas, Offset c, double r, Color colour) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final rr = i.isEven ? r : r * .45;
      final pt = c + Offset(math.cos(a) * rr, math.sin(a) * rr);
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    canvas.drawPath(
      path..close(),
      Paint()
        ..color = colour
        ..strokeJoin = StrokeJoin.round,
    );
  }

  static ui.Paragraph _paragraph(
    String text, {
    required double size,
    Color color = Colors.white,
    FontWeight weight = FontWeight.w700,
    String family = 'Inter',
    TextAlign align = TextAlign.left,
    double maxWidth = 496,
  }) {
    final builder =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(
              textAlign: align,
              maxLines: 2,
              ellipsis: '…',
              fontFamily: family,
              fontSize: size,
              fontWeight: weight,
            ),
          )
          ..pushStyle(
            ui.TextStyle(
              color: color,
              fontFamily: family,
              fontSize: size,
              fontWeight: weight,
            ),
          )
          ..addText(text);
    return builder.build()..layout(ui.ParagraphConstraints(width: maxWidth));
  }

  static void _text(
    Canvas canvas,
    String text,
    Offset at, {
    required double size,
    Color color = Colors.white,
    FontWeight weight = FontWeight.w700,
    String family = 'Inter',
    TextAlign align = TextAlign.left,
    double maxWidth = 496,
  }) {
    canvas.drawParagraph(
      _paragraph(
        text,
        size: size,
        color: color,
        weight: weight,
        family: family,
        align: align,
        maxWidth: maxWidth,
      ),
      at,
    );
  }
}
