import 'dart:convert';

/// Numbers collected for one ISO week.
class WeekStats {
  WeekStats({
    this.taps = 0,
    this.safeTaps = 0,
    this.playMs = 0,
    this.arrows = 0,
    this.boards = 0,
  });

  factory WeekStats.fromJson(Map<String, dynamic> j) => WeekStats(
    taps: _int(j['taps']),
    safeTaps: _int(j['safe']),
    playMs: _int(j['ms']),
    arrows: _int(j['arrows']),
    boards: _int(j['boards']),
  );

  int taps;
  int safeTaps;
  int playMs;
  int arrows;
  int boards;

  /// Share of taps that removed an arrow (0..1), or null with no data.
  double? get planning => taps < 5 ? null : safeTaps / taps;

  /// Average seconds per cleared arrow, or null with no data.
  double? get secondsPerArrow => arrows < 5 ? null : playMs / 1000 / arrows;

  Map<String, dynamic> toJson() => {
    'taps': taps,
    'safe': safeTaps,
    'ms': playMs,
    'arrows': arrows,
    'boards': boards,
  };
}

/// Progress through the current Weekly Cup.
class CupRun {
  CupRun({this.board = 0, this.ms = 0, this.bestMs = 0});

  factory CupRun.fromJson(Map<String, dynamic> j) => CupRun(
    board: _int(j['board']),
    ms: _int(j['ms']),
    bestMs: _int(j['best']),
  );

  /// Next board to play (0..4); 5 means the run is finished.
  int board;

  /// Time of the run in progress, crash penalties included.
  int ms;

  /// Best finished run this week (0 = none yet).
  int bestMs;

  Map<String, dynamic> toJson() => {'board': board, 'ms': ms, 'best': bestMs};
}

/// Everything v2 tracks beyond the campaign: the album, brain stats, mode
/// records and achievements. Stored as one JSON document.
class PlayerStats {
  PlayerStats();

  factory PlayerStats.decode(String? raw) {
    final s = PlayerStats();
    if (raw == null || raw.isEmpty) return s;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      s.album.addAll((j['album'] as List? ?? const []).map((e) => '$e'));
      s.achievements.addAll(
        (j['achievements'] as List? ?? const []).map((e) => '$e'),
      );
      s.totalTaps = _int(j['taps']);
      s.totalSafe = _int(j['safe']);
      s.focusRun = _int(j['focusRun']);
      s.focusBest = _int(j['focusBest']);
      s.boards = _int(j['boards']);
      s.bigBoards = _int(j['bigBoards']);
      s.endlessNext = _int(j['endlessNext']);
      s.endlessRun = _int(j['endlessRun']);
      s.endlessBest = _int(j['endlessBest']);
      s.zenNext = _int(j['zenNext']);
      s.zenCleared = _int(j['zenCleared']);
      s.timedNext = _int(j['timedNext']);
      s.timedWins = _int(j['timedWins']);
      s.timedBestMs = _int(j['timedBestMs']);
      (j['weeks'] as Map? ?? const {}).forEach((k, v) {
        s.weeks[int.parse('$k')] = WeekStats.fromJson(
          Map<String, dynamic>.from(v as Map),
        );
      });
      (j['cup'] as Map? ?? const {}).forEach((k, v) {
        s.cup[int.parse('$k')] = CupRun.fromJson(
          Map<String, dynamic>.from(v as Map),
        );
      });
    } catch (_) {
      // A damaged document must never stop the game: start fresh.
      return PlayerStats();
    }
    return s;
  }

  final album = <String>{};
  final achievements = <String>{};
  int totalTaps = 0;
  int totalSafe = 0;

  /// Safe taps in a row right now, and the best run ever.
  int focusRun = 0;
  int focusBest = 0;

  /// Boards cleared in every mode.
  int boards = 0;

  /// Boards of 20×20 or more cleared.
  int bigBoards = 0;

  int endlessNext = 0;
  int endlessRun = 0;
  int endlessBest = 0;
  int zenNext = 0;
  int zenCleared = 0;
  int timedNext = 0;
  int timedWins = 0;
  int timedBestMs = 0;
  final weeks = <int, WeekStats>{};
  final cup = <int, CupRun>{};

  WeekStats week(int index) => weeks.putIfAbsent(index, WeekStats.new);

  CupRun cupFor(int index) => cup.putIfAbsent(index, CupRun.new);

  /// Keeps only recent weeks so the document stays small.
  void prune(int currentWeek) {
    weeks.removeWhere((k, _) => k < currentWeek - 3);
    cup.removeWhere((k, _) => k < currentWeek - 1);
  }

  String encode() => jsonEncode({
    'album': album.toList(),
    'achievements': achievements.toList(),
    'taps': totalTaps,
    'safe': totalSafe,
    'focusRun': focusRun,
    'focusBest': focusBest,
    'boards': boards,
    'bigBoards': bigBoards,
    'endlessNext': endlessNext,
    'endlessRun': endlessRun,
    'endlessBest': endlessBest,
    'zenNext': zenNext,
    'zenCleared': zenCleared,
    'timedNext': timedNext,
    'timedWins': timedWins,
    'timedBestMs': timedBestMs,
    'weeks': weeks.map((k, v) => MapEntry('$k', v.toJson())),
    'cup': cup.map((k, v) => MapEntry('$k', v.toJson())),
  });
}

int _int(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
