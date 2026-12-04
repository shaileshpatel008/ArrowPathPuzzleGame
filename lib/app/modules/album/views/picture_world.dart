import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/basics.dart';
import '../../../core/widgets/shape_picture.dart';
import '../../../data/game/shape_library.dart';

/// "Picture World": every finished picture takes its place on terraced
/// hills, so the album slowly fills a landscape.
class WorldPainter extends CustomPainter {
  WorldPainter({required this.collected, required this.dark});

  final Set<String> collected;
  final bool dark;

  static const width = 1000.0;
  static const height = 640.0;
  static const terraces = 6;

  static List<ShapeDef> get shapes => ShapeLibrary.all;

  /// Where shape [i] stands, and its size (world units).
  static (Offset, double) slot(int i) {
    final n = shapes.length;
    final perRow = (n / terraces).ceil();
    // The first pictures go on the nearest (biggest) hill.
    final fill = i ~/ perRow, col = i % perRow;
    final inRow = math.min(perRow, n - fill * perRow);
    final row = terraces - 1 - fill;
    final scale = .72 + row * .06;
    final side = 56.0 * scale;
    final gap = width / inRow;
    // A little sway so rows don't look like a spreadsheet.
    final sway = math.sin(i * 1.7) * gap * .12;
    final x = gap * (col + .5) + sway + (row.isOdd ? gap * .18 : 0);
    final ground = 196 + row * 74.0;
    return (Offset(x.clamp(side / 2 + 6, width - side / 2 - 6), ground), side);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / width;
    canvas.scale(k);
    const sky = Rect.fromLTWH(0, 0, width, height);
    canvas.drawRect(
      sky,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF1B2140), Color(0xFF3A3F73)]
              : const [Color(0xFFBFE3FF), Color(0xFFFFF1D6)],
        ).createShader(sky),
    );
    // Sun (or moon) and a few clouds.
    canvas.drawCircle(
      const Offset(840, 86),
      44,
      Paint()..color = dark ? const Color(0xFFF1F3FF) : const Color(0xFFFFD43B),
    );
    final cloud = Paint()
      ..color = Colors.white.withValues(alpha: dark ? .12 : .8);
    for (final (x, y, s) in const [(150.0, 70.0, 1.0), (470.0, 110.0, .8)]) {
      canvas
        ..drawOval(
          Rect.fromCenter(center: Offset(x, y), width: 120 * s, height: 34 * s),
          cloud,
        )
        ..drawOval(
          Rect.fromCenter(
            center: Offset(x + 26 * s, y - 14 * s),
            width: 70 * s,
            height: 40 * s,
          ),
          cloud,
        );
    }
    // Terraces, back to front.
    const light = [Color(0xFFB7E4A8), Color(0xFF2F9E44)];
    const night = [Color(0xFF3D6B4F), Color(0xFF1E3D2B)];
    final greens = dark ? night : light;
    for (var row = 0; row < terraces; row++) {
      final top = 196 + row * 74.0;
      final path = Path()..moveTo(0, top + 6);
      for (var x = 0.0; x <= width; x += 50) {
        path.lineTo(x, top + 6 + math.sin(x / 90 + row * 1.3) * 7);
      }
      path
        ..lineTo(width, height)
        ..lineTo(0, height)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color = Color.lerp(greens[0], greens[1], row / (terraces - 1))!,
      );
    }
    // Pictures, back to front.
    final order = List.generate(shapes.length, (i) => i)
      ..sort((a, b) => slot(a).$1.dy.compareTo(slot(b).$1.dy));
    for (final i in order) {
      final s = shapes[i];
      final (foot, side) = slot(i);
      final have = collected.contains(s.id);
      final rect = Rect.fromLTWH(
        foot.dx - side / 2,
        foot.dy - side,
        side,
        side,
      );
      if (have) {
        canvas.drawOval(
          Rect.fromCenter(
            center: foot.translate(0, 2),
            width: side * .8,
            height: 8,
          ),
          Paint()..color = Colors.black.withValues(alpha: .16),
        );
      }
      canvas
        ..save()
        ..translate(rect.left, rect.top);
      PicturePainter(
        mask: s.mask(12),
        shades: s.shades.map(Color.new).toList(),
        silhouette: have
            ? null
            : Colors.white.withValues(alpha: dark ? .10 : .38),
        t: 1,
      ).paint(canvas, Size(side, side));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(WorldPainter old) =>
      old.collected.length != collected.length || old.dark != dark;
}

/// The world, sized to its box.
class PictureWorld extends StatelessWidget {
  const PictureWorld({super.key, required this.collected});

  final Set<String> collected;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: AspectRatio(
      aspectRatio: WorldPainter.width / WorldPainter.height,
      child: CustomPaint(
        painter: WorldPainter(
          collected: collected,
          dark: context.pal.skin.isDark,
        ),
      ),
    ),
  );
}

/// Album card: a small view of the world; tap to explore it full screen.
class PictureWorldCard extends StatelessWidget {
  const PictureWorldCard({super.key, required this.collected});

  final Set<String> collected;

  int get placed =>
      WorldPainter.shapes.where((s) => collected.contains(s.id)).length;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return AppCard(
      onTap: () => Get.to<void>(
        () => _WorldScreen(collected: collected),
        fullscreenDialog: true,
      ),
      semanticLabel: 'world_title'.tr,
      padding: EdgeInsets.zero,
      radius: 22,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            // Show the hills, with less sky than the full view.
            AspectRatio(
              aspectRatio: WorldPainter.width / 540,
              child: LayoutBuilder(
                builder: (_, box) => OverflowBox(
                  alignment: Alignment.bottomCenter,
                  maxHeight:
                      box.maxWidth * WorldPainter.height / WorldPainter.width,
                  child: PictureWorld(collected: collected),
                ),
              ),
            ),
            Positioned(
              left: 12,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: p.surface.withValues(alpha: .92),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${'world_title'.tr} · ${'world_placed'.trParams({'n': '$placed', 'total': '${WorldPainter.shapes.length}'})}',
                  style: TextStyle(
                    color: p.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WorldScreen extends StatelessWidget {
  const _WorldScreen({required this.collected});

  final Set<String> collected;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        title: Text('world_title'.tr),
        backgroundColor: p.background,
        foregroundColor: p.ink,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: InteractiveViewer(
                maxScale: 5,
                child: Center(child: PictureWorld(collected: collected)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'world_body'.tr,
                textAlign: TextAlign.center,
                style: context.text.bodyMedium?.copyWith(color: p.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
