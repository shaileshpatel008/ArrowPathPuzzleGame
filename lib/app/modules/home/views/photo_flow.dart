import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/basics.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/shape_picture.dart';
import '../../../data/game/shape_library.dart';
import '../../../data/models/photo_puzzle.dart';
import '../../../data/services/analytics_service.dart';
import '../../../data/services/photo_service.dart';
import '../../../routes/app_routes.dart';

/// Photo Puzzle: the player's own photo becomes a board, and clearing it
/// reveals the photo as pixel art.
abstract final class PhotoFlow {
  /// From Home: explains the mode (and offers the last photo again);
  /// [pickNew] goes straight to the photo picker.
  static Future<void> start({bool pickNew = false}) async {
    if (pickNew) return pick();
    await AppSheet.show<void>(const _PhotoSheet());
  }

  static Future<void> pick() async {
    final svc = PhotoService.maybe;
    if (svc == null) return;
    try {
      final p = await svc.pick();
      if (p == null) return;
      unawaited(AnalyticsService.maybe?.event('photo_picked', {'n': p.number}));
      play(p);
    } on PlatformException {
      AppToast.show('photo_failed'.tr);
    } catch (_) {
      AppToast.show('photo_failed'.tr);
    }
  }

  static void play(PhotoPuzzle p) =>
      Get.toNamed<void>(Routes.game, arguments: p.args);
}

class _PhotoSheet extends StatelessWidget {
  const _PhotoSheet();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final last = PhotoService.maybe?.current.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: last == null
              ? IconBadge(
                  icon: Icons.photo_camera_rounded,
                  color: const Color(0xFFBE185D),
                  background: p.skin.isDark
                      ? const Color(0xFFBE185D).withValues(alpha: .22)
                      : const Color(0xFFFCE7F3),
                )
              : Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.line),
                  ),
                  child: ShapePicture(
                    shape: ShapeLibrary.board,
                    photo: last,
                    size: 96,
                  ),
                ),
        ),
        const SizedBox(height: 12),
        Text(
          'photo_puzzle'.tr,
          textAlign: TextAlign.center,
          style: context.text.headlineSmall,
        ),
        const SizedBox(height: 6),
        Text(
          'photo_body'.tr,
          textAlign: TextAlign.center,
          style: context.text.bodyMedium,
        ),
        const SizedBox(height: 18),
        AppButton(
          label: 'photo_pick'.tr,
          icon: Icons.photo_library_rounded,
          onTap: () {
            Get.back<void>();
            unawaited(PhotoFlow.pick());
          },
        ),
        if (last != null) ...[
          const SizedBox(height: 10),
          AppButton(
            label: 'photo_play_again'.tr,
            style: AppButtonStyle.secondary,
            onTap: () {
              Get.back<void>();
              PhotoFlow.play(last);
            },
          ),
        ],
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_rounded, size: 14, color: p.muted),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'photo_private'.tr,
                textAlign: TextAlign.center,
                style: context.text.bodySmall?.copyWith(color: p.muted),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
