import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../config/app_config.dart';
import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/basics.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/painters.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/shape_picture.dart';
import '../../../data/game/seasonal_event.dart';
import '../controllers/home_controller.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return SafeArea(
      bottom: false,
      child: Obx(() {
        final c = controller;
        c.stats.data.value;
        c.progress.highestCleared.value;
        final header = SizedBox(
          height: 48,
          child: Row(
            children: [
              const LogoMark(size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  AppConfig.shortName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: displayStyle(22, color: p.ink),
                ),
              ),
              const SizedBox(width: 8),
              StatPill(
                icon: Icons.local_fire_department_rounded,
                iconColor: p.accent,
                value: '${c.progress.currentStreak}',
                onTap: c.openDaily,
                semanticLabel: 'streak_days'.trParams({
                  'n': '${c.progress.currentStreak}',
                }),
              ),
              const SizedBox(width: 8),
              StatPill(
                icon: Icons.lightbulb_rounded,
                iconColor: p.primary,
                value: '${c.wallet.hints.value}',
                onTap: c.openStore,
                semanticLabel: 'hints_open_shop'.trParams({
                  'n': '${c.wallet.hints.value}',
                }),
                trailing: Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: p.primary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.add_rounded, size: 16, color: p.onPrimary),
                ),
              ),
            ],
          ),
        );
        final greeting = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              c.greetingKey.tr,
              style: TextStyle(color: p.muted, fontSize: 15),
            ),
            const SizedBox(height: 2),
            Semantics(
              header: true,
              child: Text(
                c.progress.finishedCampaign
                    ? 'home_title_done'.tr
                    : 'home_title'.trParams({'n': '${c.nextShapeNumber}'}),
                style: displayStyle(28, color: p.ink, letterSpacing: -.6),
              ),
            ),
          ],
        );
        final hero = EnterAnimation(child: _HeroCard(c: c));
        final modes = EnterAnimation.staggered(index: 1, child: _Modes(c: c));
        final album = EnterAnimation.staggered(
          index: 2,
          child: _AlbumStrip(c: c),
        );
        final extras = EnterAnimation.staggered(
          index: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Shortcuts(c: c),
              if (c.showPlusBanner) ...[
                const SizedBox(height: 14),
                _PlusBanner(onTap: c.openPlus),
              ],
            ],
          ),
        );
        return LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 840;
            if (wide) {
              return ListView(
                padding: const EdgeInsets.fromLTRB(32, 12, 32, 32),
                children: [
                  header,
                  const SizedBox(height: 20),
                  greeting,
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: hero),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [modes, const SizedBox(height: 14), album],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  extras,
                ],
              );
            }
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  children: [
                    header,
                    const SizedBox(height: 20),
                    greeting,
                    const SizedBox(height: 14),
                    hero,
                    const SizedBox(height: 14),
                    modes,
                    const SizedBox(height: 14),
                    album,
                    const SizedBox(height: 14),
                    extras,
                  ],
                ),
              ),
            );
          },
        );
      }),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.c});

  final HomeController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final done = c.progress.finishedCampaign;
    final puzzle = c.nextPuzzle;
    const soft = Color(0xFFD6DDFF);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: p.primary,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'hero_label'.trParams({
                        'n': '${c.nextLevel}',
                      }).toUpperCase(),
                      style: const TextStyle(
                        color: soft,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .7,
                      ),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        c.nextShape.nameKey.tr,
                        style: displayStyle(
                          40,
                          color: p.onPrimary,
                          letterSpacing: -1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'hero_info'.trParams({
                        'n': '${puzzle.snakes.length}',
                        'size': '${puzzle.size}×${puzzle.size}',
                      }),
                      style: const TextStyle(color: soft, fontSize: 14),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ExcludeSemantics(
                child: MiniBoard(
                  spec: puzzle,
                  size: 104,
                  tileColor: (_) => p.onPrimary,
                  strokeFactor: .36,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Pressable(
            onTap: c.play,
            semanticLabel: done ? 'replay'.tr : 'play'.tr,
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    done ? 'replay'.tr : 'play'.tr,
                    style: displayStyle(18, color: const Color(0xFF1F33C7)),
                  ),
                  const SizedBox(width: 10),
                  const Icon(
                    Icons.play_arrow_rounded,
                    color: Color(0xFF1F33C7),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Modes extends StatelessWidget {
  const _Modes({required this.c});

  final HomeController c;

  @override
  Widget build(BuildContext context) {
    final daily = c.progress.solvedToday
        ? 'daily_done_sub'.tr
        : 'daily_sub'.trParams({'t': c.resetsIn.value});
    final items = [
      (
        'mode_daily'.tr,
        daily,
        const Color(0xFFFFEDE2),
        const Color(0xFFC2410C),
        Icons.calendar_month_rounded,
        c.playDaily,
      ),
      (
        'mode_endless'.tr,
        'endless_sub'.tr,
        const Color(0xFFE8ECFF),
        const Color(0xFF1F33C7),
        Icons.all_inclusive_rounded,
        c.playEndless,
      ),
      (
        'mode_zen'.tr,
        'zen_sub'.tr,
        const Color(0xFFE3F6F3),
        const Color(0xFF0B6B5F),
        Icons.spa_rounded,
        c.playZen,
      ),
      (
        'mode_timed'.tr,
        'timed_sub'.tr,
        const Color(0xFFFDECEC),
        const Color(0xFFB42318),
        Icons.timer_rounded,
        c.playTimed,
      ),
      (
        'challenge_short'.tr,
        'challenge_tile_sub'.tr,
        const Color(0xFFF1E9FF),
        const Color(0xFF7C3AED),
        Icons.sports_kabaddi_rounded,
        c.openChallenge,
      ),
      (
        'photo_short'.tr,
        'photo_tile_sub'.tr,
        const Color(0xFFFCE7F3),
        const Color(0xFFBE185D),
        Icons.photo_camera_rounded,
        c.openPhoto,
      ),
    ];
    Widget tile((String, String, Color, Color, IconData, VoidCallback) m) {
      final p = context.pal;
      final (title, sub, tint, ink, icon, onTap) = m;
      return AppCard(
        onTap: onTap,
        semanticLabel: '$title, $sub',
        padding: const EdgeInsets.all(12),
        radius: 20,
        child: SizedBox(
          height: 58,
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: p.skin.isDark ? ink.withValues(alpha: .22) : tint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: p.skin.isDark ? tint : ink, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sub,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: p.muted,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: tile(items[0])),
            const SizedBox(width: 10),
            Expanded(child: tile(items[1])),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: tile(items[2])),
            const SizedBox(width: 10),
            Expanded(child: tile(items[3])),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: tile(items[4])),
            const SizedBox(width: 10),
            Expanded(child: tile(items[5])),
          ],
        ),
      ],
    );
  }
}

class _AlbumStrip extends StatelessWidget {
  const _AlbumStrip({required this.c});

  final HomeController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final event = c.liveEvent;
    return AppCard(
      onTap: c.openAlbum,
      semanticLabel: 'shape_album'.tr,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      radius: 20,
      child: Row(
        children: [
          for (final s in c.albumThumbs) ...[
            Container(
              width: 40,
              height: 40,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: p.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: ShapePicture(
                shape: s,
                grid: 14,
                size: 32,
                style: c.stats.isCollected(s.id)
                    ? PictureStyle.colour
                    : PictureStyle.silhouette,
                silhouetteColor: p.line,
              ),
            ),
            const SizedBox(width: 6),
          ],
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'album_strip'.trParams({
                    'n': '${c.stats.albumCount}',
                    'total': '${c.stats.albumTotal}',
                  }),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: p.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  event == null
                      ? 'album_strip_sub'.tr
                      : event.daysLeft(SeasonalEvents.clock()) <= 1
                      ? 'event_live_last'.trParams({'event': event.nameKey.tr})
                      : 'event_live'.trParams({
                          'event': event.nameKey.tr,
                          'n': '${event.daysLeft(SeasonalEvents.clock())}',
                        }),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: event == null ? p.muted : p.accentText,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: p.muted),
        ],
      ),
    );
  }
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.c});

  final HomeController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    Widget item(IconData icon, String label, VoidCallback onTap) => Expanded(
      child: AppCard(
        onTap: onTap,
        semanticLabel: label,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        radius: 20,
        child: Row(
          children: [
            Icon(icon, size: 20, color: p.primaryText),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: p.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Row(
      children: [
        item(Icons.palette_outlined, 'themes'.tr, c.openThemes),
        const SizedBox(width: 10),
        item(Icons.storefront_outlined, 'shop'.tr, c.openStore),
      ],
    );
  }
}

class _PlusBanner extends StatelessWidget {
  const _PlusBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return AppCard(
      onTap: onTap,
      semanticLabel: AppConfig.plusName,
      color: p.contrastSurface,
      borderColor: p.contrastSurface,
      child: Row(
        children: [
          const LogoMark(size: 30),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppConfig.plusName,
                  style: TextStyle(
                    color: p.onContrast,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'plus_banner_sub'.tr,
                  style: TextStyle(color: p.onContrastMuted, fontSize: 13),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: p.onContrast),
        ],
      ),
    );
  }
}
