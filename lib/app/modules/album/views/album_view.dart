import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/context_ext.dart';
import '../../../core/widgets/basics.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/widgets/painters.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/shape_picture.dart';
import '../../../data/game/seasonal_event.dart';
import 'picture_world.dart';
import '../controllers/album_controller.dart';

class AlbumView extends GetView<AlbumController> {
  const AlbumView({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final c = controller;
    return SafeArea(
      bottom: false,
      child: Obx(() {
        final cards = c.cards;
        final count = c.stats.albumCount;
        final total = c.stats.albumTotal;
        return LayoutBuilder(
          builder: (context, box) {
            final columns = box.maxWidth >= 900
                ? 4
                : (box.maxWidth >= 600 ? 3 : 2);
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  sliver: SliverList.list(
                    children: [
                      SizedBox(
                        height: 48,
                        child: Row(
                          children: [
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: Text(
                                  'shape_album'.tr,
                                  style: displayStyle(28, color: p.ink),
                                ),
                              ),
                            ),
                            Text(
                              '$count / $total',
                              style: TextStyle(
                                color: p.muted,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      AppProgressBar(value: total == 0 ? 0 : count / total),
                      const SizedBox(height: 16),
                      _EventCard(c: c, event: c.event),
                      const SizedBox(height: 12),
                      PictureWorldCard(collected: c.stats.s.album.toSet()),
                      const SizedBox(height: 16),
                      _Tabs(c: c),
                      const SizedBox(height: 14),
                    ],
                  ),
                ),
                if (cards.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(40),
                      child: Text(
                        'album_empty'.tr,
                        textAlign: TextAlign.center,
                        style: context.text.bodyMedium,
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  sliver: SliverGrid.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: .8,
                    ),
                    itemCount: cards.length,
                    itemBuilder: (_, i) => EnterAnimation.staggered(
                      index: i.clamp(0, 8),
                      child: _ShapeCard(card: cards[i], onTap: c.open),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      }),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.c, required this.event});

  final AlbumController c;
  final SeasonalEvent event;

  @override
  Widget build(BuildContext context) {
    final label = Color(event.labelColor);
    return Pressable(
      onTap: c.openEvent,
      semanticLabel: event.nameKey.tr,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Color(event.cardColor),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            Container(
              width: 76,
              height: 76,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Color(event.thumbColor),
                borderRadius: BorderRadius.circular(16),
              ),
              child: ShapePicture(shape: event.shapes.first, size: 64),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.eventLabel.toUpperCase(),
                    style: TextStyle(
                      color: label,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .7,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'event_pack'.trParams({'event': event.nameKey.tr}),
                    style: displayStyle(22, color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'event_progress'.trParams({
                      'n': '${event.shapes.length}',
                      'done': '${c.eventDone}',
                    }),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: .86),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  const _Tabs({required this.c});

  final AlbumController c;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final tabs = [
      ('all', 'all_shapes'.tr),
      (c.event.id, c.event.nameKey.tr),
      ('done', 'completed'.tr),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (id, label) in tabs)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Pressable(
                onTap: () => c.tab.value = id,
                semanticLabel: label,
                selected: c.tab.value == id,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.tab.value == id ? p.contrastSurface : p.surface,
                    borderRadius: BorderRadius.circular(19),
                    border: Border.all(
                      color: c.tab.value == id ? p.contrastSurface : p.line,
                    ),
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: c.tab.value == id ? p.onContrast : p.ink,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ShapeCard extends StatelessWidget {
  const _ShapeCard({required this.card, required this.onTap});

  final AlbumCard card;
  final ValueChanged<AlbumCard> onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final statusColor = switch (card.state) {
      AlbumCardState.done => p.successText,
      AlbumCardState.playable => p.primaryText,
      AlbumCardState.locked => p.muted,
    };
    final locked = card.state == AlbumCardState.locked;
    return Pressable(
      onTap: () => onTap(card),
      semanticLabel:
          '${locked ? 'shape_mystery'.tr : card.shape.nameKey.tr}, ${card.status}',
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: p.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Color.lerp(p.background, p.surface, .5),
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.all(10),
                child: LayoutBuilder(
                  builder: (_, box) {
                    final side = box.biggest.shortestSide;
                    return Center(
                      child: switch (card.state) {
                        AlbumCardState.done => ShapePicture(
                          shape: card.shape,
                          grid: 14,
                          size: side,
                        ),
                        AlbumCardState.playable => MiniBoard(
                          spec: card.preview!,
                          size: side,
                          tileColor: (_) => p.ink,
                          strokeFactor: .34,
                        ),
                        AlbumCardState.locked => ShapePicture(
                          shape: card.shape,
                          grid: 14,
                          size: side,
                          style: PictureStyle.silhouette,
                          silhouetteColor: p.line,
                        ),
                      },
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        locked ? '???' : card.shape.nameKey.tr,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: p.ink,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        card.status,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
                if (card.state == AlbumCardState.playable)
                  Container(
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.contrastSurface,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Text(
                      'play'.tr,
                      style: TextStyle(
                        color: p.onContrast,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
