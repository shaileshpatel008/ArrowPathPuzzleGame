import 'shape_library.dart';

/// A limited-time shape pack (for example Diwali).
class SeasonalEvent {
  const SeasonalEvent({
    required this.id,
    required this.startMonth,
    required this.startDay,
    required this.endMonth,
    required this.endDay,
    required this.cardColor,
    required this.thumbColor,
    required this.labelColor,
  });

  /// Also the shape pack id.
  final String id;
  final int startMonth;
  final int startDay;
  final int endMonth;
  final int endDay;

  /// Colours of the event banner.
  final int cardColor;
  final int thumbColor;
  final int labelColor;

  String get nameKey => 'event_$id';

  List<ShapeDef> get shapes => ShapeLibrary.pack(id);

  /// The window that contains [now], or the next one.
  (DateTime, DateTime) windowFor(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    for (final year in [now.year - 1, now.year, now.year + 1]) {
      final start = DateTime(year, startMonth, startDay);
      final endYear = endMonth < startMonth ? year + 1 : year;
      // End is exclusive: the day after the last event day.
      final end = DateTime(endYear, endMonth, endDay + 1);
      if (!today.isBefore(start) && today.isBefore(end)) return (start, end);
      if (start.isAfter(today)) return (start, end);
    }
    return (
      DateTime(now.year + 1, startMonth, startDay),
      DateTime(now.year + 1, endMonth, endDay + 1),
    );
  }

  bool isLive(DateTime now) {
    final (start, end) = windowFor(now);
    final today = DateTime(now.year, now.month, now.day);
    return !today.isBefore(start) && today.isBefore(end);
  }

  int daysLeft(DateTime now) {
    final (_, end) = windowFor(now);
    final today = DateTime(now.year, now.month, now.day);
    return end.difference(today).inDays;
  }

  /// One new picture opens every day of the event.
  int unlockedCount(DateTime now) {
    if (!isLive(now)) return 0;
    final (start, _) = windowFor(now);
    final today = DateTime(now.year, now.month, now.day);
    final n = today.difference(start).inDays + 1;
    return n.clamp(1, shapes.length);
  }

  /// Day of the event a shape opens on (1-based).
  int dayOf(String shapeId) => shapes.indexWhere((s) => s.id == shapeId) + 1;
}

abstract final class SeasonalEvents {
  static const diwali = SeasonalEvent(
    id: 'diwali',
    startMonth: 10,
    startDay: 15,
    endMonth: 11,
    endDay: 30,
    cardColor: 0xFF7C2D12,
    thumbColor: 0xFF9A3412,
    labelColor: 0xFFFED7AA,
  );

  static const winter = SeasonalEvent(
    id: 'winter',
    startMonth: 12,
    startDay: 1,
    endMonth: 1,
    endDay: 10,
    cardColor: 0xFF0C4A6E,
    thumbColor: 0xFF075985,
    labelColor: 0xFFBAE6FD,
  );

  static const all = [diwali, winter];

  /// The live event, if any.
  static SeasonalEvent? live(DateTime now) {
    for (final e in all) {
      if (e.isLive(now)) return e;
    }
    return null;
  }

  /// The live event, or else the one starting soonest.
  static SeasonalEvent featured(DateTime now) =>
      live(now) ??
      (all.toList()..sort(
            (a, b) => a.windowFor(now).$1.compareTo(b.windowFor(now).$1),
          ))
          .first;
}
