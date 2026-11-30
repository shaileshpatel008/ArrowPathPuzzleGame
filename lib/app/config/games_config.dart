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
  static const projectConfigured = true;

  /// Weekly Star Cup leaderboard. Set it to "smaller is better" and format
  /// "Time (milliseconds)".
  static const weeklyCupLeaderboard = 'CgkI-5iewfIXEAIQAQ';

  /// Longest Endless run ("larger is better", numeric).
  static const endlessLeaderboard = 'CgkI-5iewfIXEAIQAg';

  /// Achievement ids by local achievement id (see `Achievements.all`).
  static const achievements = <String, String>{
    'first_picture': 'CgkI-5iewfIXEAIQAw',
    'flawless_10': 'CgkI-5iewfIXEAIQBA',
    'week_streak': 'CgkI-5iewfIXEAIQBQ',
    'zen_master': 'CgkI-5iewfIXEAIQBg',
    'speedster': 'CgkI-5iewfIXEAIQBw',
    'collector': 'CgkI-5iewfIXEAIQCA',
    'century': 'CgkI-5iewfIXEAIQCQ',
    'big_board': 'CgkI-5iewfIXEAIQCg',
  };

  /// Name of the saved game that holds the cloud backup.
  static const cloudSaveName = 'arrow_path_progress';

  static bool isSet(String id) => id.isNotEmpty && !id.startsWith('REPLACE');
}
