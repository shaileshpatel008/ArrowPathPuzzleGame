import 'player_stats.dart';

/// One line of the weekly brain report: this week's value and the change
/// from the week before (null when either week has too little play).
typedef ReportLine = ({
  String key,
  String value,
  double? change,
  bool upIsGood,
});

/// "Your week": boards, arrows, play time, planning and speed, compared
/// with the week before, plus one tip for the weakest skill.
class WeeklyReport {
  WeeklyReport(this.now, this.before);

  final WeekStats now;
  final WeekStats before;

  bool get hasPlay => now.boards > 0 || now.taps > 0;

  static String minutes(int ms) {
    final m = (ms / 60000).round();
    return m < 60 ? '$m min' : '${m ~/ 60} h ${m % 60} min';
  }

  List<ReportLine> get lines {
    final p = now.planning, pb = before.planning;
    final s = now.secondsPerArrow, sb = before.secondsPerArrow;
    double? diff(num a, num b) => b == 0 ? null : (a - b).toDouble();
    return [
      (
        key: 'report_boards',
        value: '${now.boards}',
        change: diff(now.boards, before.boards),
        upIsGood: true,
      ),
      (
        key: 'report_arrows',
        value: '${now.arrows}',
        change: diff(now.arrows, before.arrows),
        upIsGood: true,
      ),
      (
        key: 'report_time',
        value: minutes(now.playMs),
        change: before.playMs == 0
            ? null
            : ((now.playMs - before.playMs) / 60000).roundToDouble(),
        upIsGood: true,
      ),
      (
        key: 'skill_planning',
        value: p == null ? '–' : '${(p * 100).round()}%',
        change: p == null || pb == null
            ? null
            : ((p - pb) * 100).roundToDouble(),
        upIsGood: true,
      ),
      (
        key: 'skill_speed',
        value: s == null ? '–' : '${s.toStringAsFixed(1)} s',
        change: s == null || sb == null
            ? null
            : double.parse((s - sb).toStringAsFixed(1)),
        upIsGood: false,
      ),
    ];
  }

  /// Translation key of this week's tip.
  String get tipKey {
    final p = now.planning, s = now.secondsPerArrow;
    if (!hasPlay) return 'tip_start';
    if (p != null && p < .85) return 'tip_planning';
    if (s != null && s > 3) return 'tip_speed';
    if (now.boards < before.boards) return 'tip_more';
    return 'tip_great';
  }
}
