import 'package:get/get.dart';

import '../../../core/widgets/feedback.dart';
import '../../../data/game/level_catalog.dart';
import '../../../data/game/puzzle.dart';
import '../../../data/game/seasonal_event.dart';
import '../../../data/game/shape_library.dart';
import '../../../data/models/level_result.dart';
import '../../../data/services/player_stats_service.dart';
import '../../../data/services/progress_service.dart';
import '../../../routes/app_routes.dart';

enum AlbumCardState { done, playable, locked }

class AlbumCard {
  const AlbumCard({
    required this.shape,
    required this.state,
    required this.status,
    this.args,
    this.preview,
  });

  final ShapeDef shape;
  final AlbumCardState state;
  final String status;

  /// What to play when the card is tapped (null when locked or done).
  final GameArgs? args;

  /// Board drawn on "next to play" cards.
  final Puzzle? preview;
}

class AlbumController extends GetxController {
  final PlayerStatsService stats = Get.find();
  final ProgressService progress = Get.find();

  /// 'all', 'done' or a seasonal event id.
  final tab = 'all'.obs;

  DateTime get now => SeasonalEvents.clock();
  SeasonalEvent get event => SeasonalEvents.featured(now);
  bool get eventLive => event.isLive(now);

  int get eventDone =>
      event.shapes.where((s) => stats.isCollected(s.id)).length;

  String get eventLabel => eventLive
      ? (event.daysLeft(now) <= 1
            ? 'event_last_day'.tr
            : 'event_days_left'.trParams({'n': '${event.daysLeft(now)}'}))
      : 'event_starts_in'.trParams({
          'n': '${event.windowFor(now).$1.difference(now).inDays + 1}',
        });

  List<AlbumCard> get cards {
    // Touch the observable so the grid refreshes after each new picture.
    stats.data.value;
    return switch (tab.value) {
      'all' => ShapeLibrary.classic.map(_classicCard).toList(),
      'done' => [
        for (final s in ShapeLibrary.all)
          if (stats.isCollected(s.id)) _doneCard(s),
      ],
      _ =>
        SeasonalEvents.all
            .firstWhere((e) => e.id == tab.value, orElse: () => event)
            .shapes
            .map(_eventCard)
            .toList(),
    };
  }

  AlbumCard _doneCard(ShapeDef s) =>
      AlbumCard(shape: s, state: AlbumCardState.done, status: 'completed'.tr);

  AlbumCard _classicCard(ShapeDef s) {
    if (stats.isCollected(s.id)) return _doneCard(s);
    final level = stats.levelFor(s.id);
    if (progress.isUnlocked(level)) {
      return AlbumCard(
        shape: s,
        state: AlbumCardState.playable,
        status: 'next_to_play'.tr,
        args: GameArgs.campaign(level),
        preview: LevelCatalog.level(level),
      );
    }
    return AlbumCard(
      shape: s,
      state: AlbumCardState.locked,
      status: 'unlocks_at'.trParams({'n': '$level'}),
    );
  }

  AlbumCard _eventCard(ShapeDef s) {
    if (stats.isCollected(s.id)) return _doneCard(s);
    final e = SeasonalEvents.all.firstWhere((e) => e.id == s.pack);
    final day = e.dayOf(s.id);
    final name = e.nameKey.tr;
    if (e.isLive(now) && day <= e.unlockedCount(now)) {
      return AlbumCard(
        shape: s,
        state: AlbumCardState.playable,
        status: 'event_new'.trParams({'event': name}),
        args: GameArgs.event(s.id),
        preview: LevelCatalog.event(s.id),
      );
    }
    return AlbumCard(
      shape: s,
      state: AlbumCardState.locked,
      status: e.isLive(now)
          ? 'event_day'.trParams({'event': name, 'n': '$day'})
          : 'event_returns'.tr,
    );
  }

  void open(AlbumCard card) {
    final a = card.args;
    if (a != null) {
      Get.toNamed<void>(Routes.game, arguments: a);
    } else if (card.state == AlbumCardState.locked) {
      AppToast.show(card.status);
    }
  }

  void openEvent() => tab.value = event.id;
}
