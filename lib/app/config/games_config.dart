/// Google Play Games Services ids.
///
/// Create them in Play Console → Grow users → Play Games Services → Setup and
/// management, then paste the ids here (they look like `CgkI...EAIQAQ`).
/// Also put the numeric project id in
/// `android/app/src/main/res/values/games-ids.xml`. See README.md.
abstract final class GamesConfig {
  /// Set to true once the Play Games project id is in games-ids.xml and the
  /// APP_ID meta-data in AndroidManifest.xml is uncommented. Players who
  /// already use Play Games are then signed in silently at launch.
  static const projectConfigured = false;

  /// Weekly Star Cup leaderboard. Set it to "smaller is better" and format
  /// "Time (milliseconds)".
  static const weeklyCupLeaderboard = 'REPLACE_WEEKLY_CUP_LEADERBOARD_ID';

  /// Longest Endless run ("larger is better", numeric).
  static const endlessLeaderboard = 'REPLACE_ENDLESS_LEADERBOARD_ID';

  /// Achievement ids by local achievement id (see `Achievements.all`).
  static const achievements = <String, String>{
    'first_picture': 'REPLACE_ACH_FIRST_PICTURE',
    'flawless_10': 'REPLACE_ACH_FLAWLESS_10',
    'week_streak': 'REPLACE_ACH_WEEK_STREAK',
    'zen_master': 'REPLACE_ACH_ZEN_MASTER',
    'speedster': 'REPLACE_ACH_SPEEDSTER',
    'collector': 'REPLACE_ACH_COLLECTOR',
    'century': 'REPLACE_ACH_CENTURY',
    'big_board': 'REPLACE_ACH_BIG_BOARD',
  };

  /// Name of the saved game that holds the cloud backup.
  static const cloudSaveName = 'arrow_path_progress';

  static bool isSet(String id) => id.isNotEmpty && !id.startsWith('REPLACE');
}
