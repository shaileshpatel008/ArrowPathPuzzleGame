import '../../config/app_config.dart';
import '../game/level_catalog.dart';
import '../game/shape_library.dart';
import 'level_result.dart';

/// "Beat my time on this board": a board plus a time, packed into a short
/// code such as `L112.83` (level 112 in 83 s) or `D20261204.95`. Boards
/// are generated from the code, so no server is needed.
class Challenge {
  const Challenge(this.args, this.seconds);

  final GameArgs args;
  final int seconds;

  String get code => '${boardKey(args)}.$seconds';

  /// Link to the page that opens the app with this challenge.
  String get link => '${AppConfig.challengePageUrl}?c=$code';

  /// Stable id of a board (also used for ghost runs).
  static String boardKey(GameArgs a) => switch (a.mode) {
    GameMode.campaign => 'L${a.level}',
    GameMode.daily =>
      'D${a.date!.year}${_two(a.date!.month)}${_two(a.date!.day)}',
    GameMode.endless => 'E${a.index}',
    GameMode.zen => 'Z${a.index}',
    GameMode.timed => 'T${a.index}',
    GameMode.weekly => 'W${a.level}-${a.index}',
    GameMode.event => 'S${a.shapeId}',
    GameMode.photo => 'P${a.index}-${a.level}',
  };

  static String _two(int n) => n.toString().padLeft(2, '0');

  static final _code = RegExp(r'^([LDEZTWS])([A-Za-z0-9_-]+)\.(\d{1,5})$');

  /// Reads a code, or a link that contains one (`...c.html?c=CODE` or
  /// `arrowpath://challenge/CODE`). Null when invalid.
  static Challenge? parse(String raw) {
    var text = raw.trim();
    final uri = Uri.tryParse(text);
    if (uri != null && uri.hasScheme) {
      text =
          uri.queryParameters['c'] ??
          (uri.pathSegments.isEmpty ? '' : uri.pathSegments.last);
    }
    final m = _code.firstMatch(text.trim());
    if (m == null) return null;
    final kind = m.group(1)!;
    final body = m.group(2)!;
    final seconds = int.parse(m.group(3)!);
    if (seconds <= 0 || seconds > 99999) return null;
    final n = int.tryParse(body);
    GameArgs? args;
    switch (kind) {
      case 'L':
        if (n != null && n >= 1 && n <= LevelCatalog.totalLevels) {
          args = GameArgs.campaign(n);
        }
      case 'D':
        if (body.length == 8 && n != null) {
          final y = n ~/ 10000, mo = n ~/ 100 % 100, d = n % 100;
          final date = DateTime(y, mo, d);
          if (date.year == y && date.month == mo && date.day == d) {
            args = GameArgs.daily(date);
          }
        }
      case 'E' || 'Z' || 'T':
        if (n != null && n >= 0 && n < 100000) {
          args = switch (kind) {
            'E' => GameArgs.endless(n),
            'Z' => GameArgs.zen(n),
            _ => GameArgs.timed(n),
          };
        }
      case 'W':
        final parts = body.split('-');
        final week = parts.length == 2 ? int.tryParse(parts[0]) : null;
        final board = parts.length == 2 ? int.tryParse(parts[1]) : null;
        if (week != null &&
            board != null &&
            board >= 0 &&
            board < LevelCatalog.weeklyBoards) {
          args = GameArgs.weekly(week, board);
        }
      case 'S':
        if (ShapeLibrary.exists(body)) args = GameArgs.event(body);
    }
    return args == null ? null : Challenge(args.asChallenge(seconds), seconds);
  }
}
