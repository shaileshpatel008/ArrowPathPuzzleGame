import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/game/shape_library.dart';
import '../../data/models/photo_puzzle.dart';
import '../../data/game/shape_mask.dart';

enum PictureStyle {
  /// The finished, coloured picture.
  colour,

  /// A flat grey outline for pictures not collected yet.
  silhouette,
}

/// A shape drawn as rounded pixels, optionally popping in cell by cell
/// from the middle (the "picture reveal").
class ShapePicture extends StatefulWidget {
  const ShapePicture({
    super.key,
    required this.shape,
    this.grid = 16,
    this.size = 200,
    this.style = PictureStyle.colour,
    this.reveal = false,
    this.delay = Duration.zero,
    this.silhouetteColor,
    this.photo,
  });

  final ShapeDef shape;

  /// Paints the player's photo grid instead of the shape.
  final PhotoPuzzle? photo;
  final int grid;
  final double size;
  final PictureStyle style;

  /// Animate the cells in.
  final bool reveal;
  final Duration delay;
  final Color? silhouetteColor;

  @override
  State<ShapePicture> createState() => _ShapePictureState();
}

class _ShapePictureState extends State<ShapePicture>
    with SingleTickerProviderStateMixin {
  AnimationController? _c;

  @override
  void initState() {
    super.initState();
    if (widget.reveal) {
      _c = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1300),
      );
      Future<void>.delayed(widget.delay, () {
        if (mounted) _c!.forward();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) _c?.value = 1;
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photo = widget.photo;
    final mask = photo?.mask ?? widget.shape.mask(widget.grid);
    final colors = photo?.colors.map(Color.new).toList();
    PicturePainter painter(double t) => PicturePainter(
      mask: mask,
      colors: colors,
      shades: widget.shape.shades.map(Color.new).toList(),
      silhouette: widget.style == PictureStyle.silhouette
          ? (widget.silhouetteColor ?? const Color(0xFFDDE1EA))
          : null,
      t: t,
    );
    return SizedBox.square(
      dimension: widget.size,
      child: _c == null
          ? CustomPaint(painter: painter(1))
          : AnimatedBuilder(
              animation: _c!,
              builder: (_, _) => CustomPaint(painter: painter(_c!.value)),
            ),
    );
  }
}

/// Paints a shape as rounded pixels; [t] is the reveal progress (0..1).
class PicturePainter extends CustomPainter {
  PicturePainter({
    required this.mask,
    required this.shades,
    required this.silhouette,
    required this.t,
    this.colors,
  });

  final ShapeMask mask;

  /// One colour per cell (a photo); otherwise [shades] are used.
  final List<Color>? colors;
  final List<Color> shades;
  final Color? silhouette;

  /// Reveal progress 0..1.
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final n = mask.cols;
    // Fit the grid (square shapes, or a photo of any shape) and centre it.
    final s = math.min(size.width / n, size.height / mask.rows);
    canvas.save();
    canvas.translate(
      (size.width - s * n) / 2,
      (size.height - s * mask.rows) / 2,
    );
    var top = n, bottom = 0, left = n, right = 0;
    for (var r = 0; r < mask.rows; r++) {
      for (var c = 0; c < n; c++) {
        if (!mask.contains(r, c)) continue;
        top = math.min(top, r);
        bottom = math.max(bottom, r);
        left = math.min(left, c);
        right = math.max(right, c);
      }
    }
    final h = math.max(1, bottom - top + 1);
    final w = math.max(1, right - left + 1);
    final cx = (left + right) / 2, cy = (top + bottom) / 2;
    final maxDist = math.sqrt(w * w + h * h) / 2;
    const total = 1300.0, pop = 380.0;
    final ms = t * total;
    final paint = Paint();
    for (var r = 0; r < mask.rows; r++) {
      for (var c = 0; c < n; c++) {
        if (!mask.contains(r, c)) continue;
        // Cells pop in from the middle outwards with a little overshoot.
        final dist = math.sqrt((r - cy) * (r - cy) + (c - cx) * (c - cx));
        final start = dist / maxDist * (total - pop);
        final local = ((ms - start) / pop).clamp(0.0, 1.0);
        if (local <= 0) continue;
        final scale = Curves.easeOutBack.transform(local);
        if (silhouette != null) {
          paint.color = silhouette!;
        } else if (colors != null) {
          paint.color = colors![r * n + c];
        } else {
          final shine =
              (r - top) < h * .34 &&
              (c - left) > w * .14 &&
              (c - left) < w * .42;
          final depth = ((r - top) / h + (c - cx).abs() / w * .4) / 1.2;
          final i = shine
              ? 0
              : (depth * shades.length).floor().clamp(1, shades.length - 1);
          paint.color = shades[i];
        }
        final centre = Offset((c + .5) * s, (r + .5) * s);
        final side = s * .86 * scale;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: centre, width: side, height: side),
            Radius.circular(s * .24 * scale),
          ),
          paint,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(PicturePainter old) =>
      old.t != t ||
      old.mask != mask ||
      old.silhouette != silhouette ||
      old.colors != colors;
}
