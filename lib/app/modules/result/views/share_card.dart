import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../../../config/app_config.dart';
import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/painters.dart';
import '../../../core/widgets/shape_picture.dart';
import '../controllers/result_controller.dart';
import '../../../data/services/analytics_service.dart';

/// Preview of the share image, with a button that sends it to WhatsApp,
/// Instagram or any other app.
abstract final class ShareCardSheet {
  static Future<void> show(ResultController c) =>
      AppSheet.show<void>(_ShareSheet(c: c));
}

class _ShareSheet extends StatefulWidget {
  const _ShareSheet({required this.c});

  final ResultController c;

  @override
  State<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<_ShareSheet> {
  final _key = GlobalKey();
  bool _busy = false;

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    final c = widget.c;
    final text = 'share_text'.trParams({
      'shape': c.shape.nameKey.tr,
      'time': c.time,
      'url': AppConfig.playStoreUrl,
    });
    final box = context.findRenderObject() as RenderBox?;
    try {
      final bytes = await _capture();
      final origin = box == null
          ? null
          : box.localToGlobal(Offset.zero) & box.size;
      unawaited(
        AnalyticsService.maybe?.event('share', {
          'content_type': 'picture',
          'item_id': c.shape.id,
          'method': 'system_sheet',
        }),
      );
      await SharePlus.instance.share(
        ShareParams(
          text: text,
          files: bytes == null
              ? null
              : [
                  XFile.fromData(
                    bytes,
                    mimeType: 'image/png',
                    name: 'arrow-path-${c.shape.id}.png',
                  ),
                ],
          fileNameOverrides: bytes == null
              ? null
              : ['arrow-path-${c.shape.id}.png'],
          sharePositionOrigin: origin,
        ),
      );
    } catch (e) {
      if (kDebugMode) debugPrint('[Share] $e');
      AppToast.show('share_failed'.tr);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<Uint8List?> _capture() async {
    final boundary =
        _key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(
      pixelRatio: 1080 / boundary.size.width,
    );
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data?.buffer.asUint8List();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'share_title'.tr,
          textAlign: TextAlign.center,
          style: context.text.headlineSmall,
        ),
        const SizedBox(height: 14),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: AspectRatio(
              aspectRatio: 1,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: FittedBox(
                  child: RepaintBoundary(
                    key: _key,
                    child: ShareCard(c: widget.c),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        AppButton(
          label: 'share_now'.tr,
          icon: Icons.share_rounded,
          loading: _busy,
          onTap: _share,
        ),
      ],
    );
  }
}

/// The 540×540 image players share.
class ShareCard extends StatelessWidget {
  const ShareCard({super.key, required this.c});

  final ResultController c;

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF10131C);
    const tile = Color(0xFF1B2033);
    const muted = Color(0xFFB4BACB);
    final r = c.result;
    final streak = c.progress.currentStreak;

    Widget stat(String value, String label) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: tile,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: displayStyle(24, color: Colors.white)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(color: muted, fontSize: 13)),
          ],
        ),
      ),
    );

    Widget square(double l, double t, double s, double radius) => Positioned(
      left: l,
      top: t,
      child: Container(
        width: s,
        height: s,
        decoration: BoxDecoration(
          color: tile,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );

    return Material(
      color: bg,
      child: SizedBox(
        width: 540,
        height: 540,
        child: Stack(
          children: [
            square(430, 40, 60, 16),
            square(470, 400, 44, 12),
            square(20, 470, 36, 10),
            Padding(
              padding: const EdgeInsets.all(40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const LogoMark(size: 32),
                      const SizedBox(width: 10),
                      Text(
                        AppConfig.appName,
                        style: displayStyle(22, color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Row(
                    children: [
                      Container(
                        width: 210,
                        height: 210,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: ShapePicture(
                          shape: c.shape,
                          grid: 18,
                          size: 178,
                        ),
                      ),
                      const SizedBox(width: 28),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'shape_number'.trParams({
                                'n': '${c.result.outcome.albumCount}',
                              }).toUpperCase(),
                              style: const TextStyle(
                                color: muted,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.1,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'shape_complete_br'.trParams({
                                'shape': c.shape.nameKey.tr,
                              }),
                              style: displayStyle(38, color: Colors.white),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                for (var i = 0; i < 3; i++)
                                  Icon(
                                    Icons.star_rounded,
                                    size: 28,
                                    color: i < r.stars
                                        ? const Color(0xFFF5B700)
                                        : tile,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Row(
                    children: [
                      stat(c.time, 'time'.tr),
                      const SizedBox(width: 10),
                      stat('${r.crashes}', 'crashes'.tr),
                      const SizedBox(width: 10),
                      stat(
                        'streak_days_short'.trParams({'n': '$streak'}),
                        'streak'.tr,
                      ),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'share_challenge'.tr,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'free_on_play'.tr,
                          style: const TextStyle(
                            color: bg,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
