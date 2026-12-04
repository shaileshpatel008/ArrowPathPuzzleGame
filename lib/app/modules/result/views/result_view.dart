import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:get/get.dart';

import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/shape_picture.dart';
import '../controllers/result_controller.dart';

/// "Heart complete!": the board turns into its picture, which joins the
/// Shape Album.
class ResultView extends GetView<ResultController> {
  const ResultView({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final c = controller;
    final r = c.result;
    const on = Colors.white;
    const soft = Color(0xFFD6DDFF);
    final reduce = context.reduceMotion;

    Widget enter(Widget w, int delayMs) => reduce
        ? w
        : w
              .animate(delay: delayMs.ms)
              .fadeIn(duration: 320.ms)
              .slideY(
                begin: .12,
                end: 0,
                duration: 380.ms,
                curve: Curves.easeOutCubic,
              );

    Widget star(int i) {
      final earned = i < r.stars;
      final icon = Icon(
        earned ? Icons.star_rounded : Icons.star_outline_rounded,
        size: 38,
        color: earned ? p.star : on.withValues(alpha: .35),
      );
      if (reduce) return icon;
      return icon
          .animate(delay: (1100 + i * 200).ms)
          .scaleXY(
            begin: 0,
            end: 1,
            duration: 520.ms,
            curve: Curves.elasticOut,
          );
    }

    final picture = Container(
      width: 250,
      height: 250,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(34),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .18),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Semantics(
        image: true,
        label: 'picture_semantics'.trParams({'shape': c.shape.nameKey.tr}),
        child: ShapePicture(
          shape: c.shape,
          photo: c.photo,
          grid: 18,
          size: 214,
          reveal: true,
          delay: const Duration(milliseconds: 250),
        ),
      ),
    );

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 44,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  c.topLabel.toUpperCase(),
                  style: const TextStyle(
                    color: soft,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              ),
              Pressable(
                onTap: c.close,
                semanticLabel: 'close'.tr,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: on.withValues(alpha: .16),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close_rounded, color: on, size: 22),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: reduce
              ? picture
              : picture
                    .animate()
                    .scaleXY(
                      begin: .7,
                      end: 1,
                      duration: 520.ms,
                      curve: Curves.easeOutBack,
                    )
                    .fadeIn(duration: 260.ms),
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: star(i),
              ),
          ],
        ),
        const SizedBox(height: 6),
        enter(
          Semantics(
            header: true,
            child: Text(
              c.headline,
              textAlign: TextAlign.center,
              style: displayStyle(34, color: on, letterSpacing: -1),
            ),
          ),
          900,
        ),
        const SizedBox(height: 6),
        enter(
          Text(
            c.subline,
            textAlign: TextAlign.center,
            style: const TextStyle(color: soft, fontSize: 15, height: 1.4),
          ),
          1000,
        ),
        if (c.collects) ...[
          const SizedBox(height: 18),
          enter(_AlbumCard(c: c), 1200),
        ],
        if (r.earnedHint) ...[
          const SizedBox(height: 10),
          enter(
            Text(
              'earned_hint'.tr,
              textAlign: TextAlign.center,
              style: const TextStyle(color: on, fontWeight: FontWeight.w600),
            ),
            1300,
          ),
          Obx(
            () => c.canDouble
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Center(
                      child: _OutlineButton(
                        icon: Icons.ondemand_video_rounded,
                        label: 'double_reward'.tr,
                        onTap: c.doubleReward,
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
        const Spacer(),
        enter(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _WhiteButton(label: c.primaryLabel, onTap: c.next),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _OutlineButton(
                      icon: Icons.share_rounded,
                      label: 'share'.tr,
                      onTap: c.share,
                    ),
                  ),
                  if (c.canChallenge) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: _OutlineButton(
                        icon: Icons.sports_kabaddi_rounded,
                        label: 'challenge_short'.tr,
                        semanticLabel: 'challenge_friend'.tr,
                        onTap: c.challengeFriend,
                      ),
                    ),
                  ],
                ],
              ),
              Obx(() {
                final links = [
                  if (c.showAlbumLink) ('view_album'.tr, c.openAlbum),
                  if (c.showRemoveAds) ('remove_ads_link'.tr, c.openRemoveAds),
                ];
                return Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    for (final (label, onTap) in links)
                      TextButton(
                        onPressed: onTap,
                        child: Text(
                          label,
                          style: const TextStyle(
                            color: soft,
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                            decorationColor: soft,
                          ),
                        ),
                      ),
                  ],
                );
              }),
            ],
          ),
          1300,
        ),
      ],
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) c.close();
        },
        child: Scaffold(
          backgroundColor: const Color(0xFF2E4BFF),
          body: Stack(
            children: [
              const Positioned.fill(child: _Bits()),
              if (!reduce)
                const Positioned.fill(
                  child: IgnorePointer(child: ConfettiBurst()),
                ),
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
                      child: LayoutBuilder(
                        builder: (context, box) => SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: box.maxHeight,
                            ),
                            child: IntrinsicHeight(child: body),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlbumCard extends StatelessWidget {
  const _AlbumCard({required this.c});

  final ResultController c;

  @override
  Widget build(BuildContext context) {
    final o = c.result.outcome;
    final total = c.stats.albumTotal;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.dashboard_customize_rounded,
              color: Color(0xFF2E4BFF),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        o.newPicture ? 'added_to_album'.tr : 'in_album'.tr,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Text(
                      '${o.albumCount} / $total',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(
                      begin: (o.albumCount - (o.newPicture ? 1 : 0)) / total,
                      end: o.albumCount / total,
                    ),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, _) => LinearProgressIndicator(
                      value: v,
                      minHeight: 6,
                      color: Colors.white,
                      backgroundColor: Colors.white.withValues(alpha: .25),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WhiteButton extends StatelessWidget {
  const _WhiteButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: label,
    child: Container(
      height: 56,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: displayStyle(18, color: const Color(0xFF1F33C7))),
          const SizedBox(width: 10),
          const Icon(Icons.arrow_forward_rounded, color: Color(0xFF1F33C7)),
        ],
      ),
    ),
  );
}

class _OutlineButton extends StatelessWidget {
  const _OutlineButton({
    required this.label,
    required this.onTap,
    this.icon,
    this.semanticLabel,
  });

  final String label;
  final String? semanticLabel;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: semanticLabel ?? label,
    child: Container(
      height: 50,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: .45)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The static confetti squares from the design.
class _Bits extends StatelessWidget {
  const _Bits();

  static const _bits = [
    (.07, .14, 14.0, 4.0, 0xFFF5B700, 20.0),
    (.85, .17, 18.0, 5.0, 0xFF0E9F8E, -15.0),
    (.12, .50, 12.0, 3.0, 0xFFFFFFFF, 40.0),
    (.87, .52, 16.0, 4.0, 0xFFE8590C, 10.0),
    (.05, .66, 18.0, 5.0, 0xFF0E9F8E, 30.0),
    (.90, .71, 12.0, 3.0, 0xFFF5B700, -30.0),
    (.28, .11, 10.0, 2.0, 0xFFFFFFFF, -20.0),
    (.69, .11, 12.0, 3.0, 0xFFE8590C, 25.0),
    (.49, .66, 8.0, 2.0, 0xFFD6DDFF, 45.0),
    (.77, .38, 10.0, 2.0, 0xFFFFFFFF, 15.0),
  ];

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: LayoutBuilder(
      builder: (_, box) => Stack(
        children: [
          for (final (x, y, s, r, col, rot) in _bits)
            Positioned(
              left: box.maxWidth * x,
              top: box.maxHeight * y,
              child: Transform.rotate(
                angle: rot * 3.14159 / 180,
                child: Container(
                  width: s,
                  height: s,
                  decoration: BoxDecoration(
                    color: Color(col),
                    borderRadius: BorderRadius.circular(r),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
