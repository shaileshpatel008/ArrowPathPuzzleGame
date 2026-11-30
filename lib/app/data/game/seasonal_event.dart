import 'shape_library.dart';

/// A limited-time shape pack. Packs follow the calendar, are the same in
/// every country (based on the device date) and avoid "summer"/"winter"
/// names, which are reversed between hemispheres.
///
/// Each pack starts on a fixed date and runs until the next one starts, so
/// there is always exactly one live event.
class SeasonalEvent {
  const SeasonalEvent({
    required this.id,
    required this.startMonth,
    required this.startDay,
    required this.cardColor,
    required this.thumbColor,
    required this.labelColor,
  });

  /// Also the shape pack id.
  final String id;
  final int startMonth;
  final int startDay;

  /// Colours of the event banner.
  final int cardColor;
  final int thumbColor;
  final int labelColor;

  String get nameKey => 'event_$id';

  List<ShapeDef> get shapes => ShapeLibrary.pack(id);

  /// The window that contains [now], or the next one. The end is exclusive.
  (DateTime, DateTime) windowFor(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final next = SeasonalEvents.after(this);
    for (final year in [now.year - 1, now.year, now.year + 1]) {
      final start = DateTime(year, startMonth, startDay);
      final wraps =
          next.startMonth * 100 + next.startDay <= startMonth * 100 + startDay;
      final end = DateTime(
        wraps ? year + 1 : year,
        next.startMonth,
        next.startDay,
      );
      if (!today.isBefore(start) && today.isBefore(end)) return (start, end);
      if (start.isAfter(today)) return (start, end);
    }
    return (
      DateTime(now.year + 1, startMonth, startDay),
      DateTime(now.year + 1, next.startMonth, next.startDay),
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
  /// Today's date for event purposes (replaced in screenshot tooling).
  static DateTime Function() clock = DateTime.now;

  static const love = SeasonalEvent(
    id: 'love',
    startMonth: 2,
    startDay: 1,
    cardColor: 0xFF881337,
    thumbColor: 0xFF9F1239,
    labelColor: 0xFFFECDD3,
  );

  static const bloom = SeasonalEvent(
    id: 'bloom',
    startMonth: 3,
    startDay: 1,
    cardColor: 0xFF14532D,
    thumbColor: 0xFF166534,
    labelColor: 0xFFBBF7D0,
  );

  static const ocean = SeasonalEvent(
    id: 'ocean',
    startMonth: 5,
    startDay: 1,
    cardColor: 0xFF1E3A8A,
    thumbColor: 0xFF1E40AF,
    labelColor: 0xFFBFDBFE,
  );

  static const sunshine = SeasonalEvent(
    id: 'sunshine',
    startMonth: 6,
    startDay: 15,
    cardColor: 0xFF78350F,
    thumbColor: 0xFF92400E,
    labelColor: 0xFFFDE68A,
  );

  static const space = SeasonalEvent(
    id: 'space',
    startMonth: 9,
    startDay: 1,
    cardColor: 0xFF2E1065,
    thumbColor: 0xFF4C1D95,
    labelColor: 0xFFDDD6FE,
  );

  static const harvest = SeasonalEvent(
    id: 'harvest',
    startMonth: 10,
    startDay: 1,
    cardColor: 0xFF431407,
    thumbColor: 0xFF7C2D12,
    labelColor: 0xFFFDBA74,
  );

  static const lights = SeasonalEvent(
    id: 'lights',
    startMonth: 11,
    startDay: 1,
    cardColor: 0xFF7C2D12,
    thumbColor: 0xFF9A3412,
    labelColor: 0xFFFED7AA,
  );

  static const holiday = SeasonalEvent(
    id: 'holiday',
    startMonth: 12,
    startDay: 1,
    cardColor: 0xFF0C4A6E,
    thumbColor: 0xFF075985,
    labelColor: 0xFFBAE6FD,
  );

  /// In calendar order.
  static const all = [
    love,
    bloom,
    ocean,
    sunshine,
    space,
    harvest,
    lights,
    holiday,
  ];

  /// The event that follows [e] in the calendar.
  static SeasonalEvent after(SeasonalEvent e) =>
      all[(all.indexOf(e) + 1) % all.length];

  /// The live event (there is always one).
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
