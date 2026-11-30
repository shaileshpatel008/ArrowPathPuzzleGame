import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:games_services/games_services.dart';
import 'package:get/get.dart';

import '../../config/games_config.dart';
import '../../core/constants/storage_keys.dart';
import 'storage_service.dart';

/// One row of the Weekly Cup table.
class CupEntry {
  const CupEntry({
    required this.rank,
    required this.name,
    required this.ms,
    required this.isMe,
  });

  final int rank;
  final String name;
  final int ms;
  final bool isMe;
}

/// Thin, fully guarded wrapper around Google Play Games (sign-in,
/// leaderboards, achievements and the cloud save).
///
/// Nothing here may ever crash the game: every call catches errors and
/// times out, and the plugin is only touched after the player chose to
/// connect (or connected before).
class PlayGamesService extends GetxService {
  PlayGamesService(this._storage);

  final StorageService _storage;

  final signedIn = false.obs;
  final playerName = RxnString();
  final busy = false.obs;

  /// Last error shown to the player, for the profile screen.
  final lastError = RxnString();

  static const _timeout = Duration(seconds: 20);

  bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get linked => _storage.readBool(StorageKeys.playGamesLinked);

  /// Run after every successful sign-in (syncs achievements and scores).
  final onSignedIn = <Future<void> Function()>[];

  PlayGamesService init() {
    if (supported && (GamesConfig.projectConfigured || linked)) {
      // Play Games signs returning players in automatically at launch; pick
      // that up once the first screen is showing.
      Future<void>.delayed(const Duration(seconds: 2), _restoreSession);
    }
    return this;
  }

  Future<void> _afterSignIn() async {
    playerName.value = await _call('name', Player.getPlayerName);
    await _storage.write(StorageKeys.playGamesLinked, true);
    for (final f in onSignedIn) {
      try {
        await f();
      } catch (e) {
        _log('sync failed: $e');
      }
    }
  }

  void _log(String m) {
    if (kDebugMode) debugPrint('[PlayGames] $m');
  }

  Future<T?> _call<T>(String name, Future<T?> Function() f) async {
    if (!supported) return null;
    try {
      return await f().timeout(_timeout);
    } catch (e) {
      _log('$name failed: $e');
      lastError.value = '$e';
      return null;
    }
  }

  Future<void> _restoreSession() async {
    final ok = await _call('isSignedIn', () => GameAuth.isSignedIn);
    if (ok == true && !signedIn.value) {
      signedIn.value = true;
      await _afterSignIn();
    }
  }

  /// Interactive sign-in. Returns true when connected.
  Future<bool> signIn() async {
    if (!supported || busy.value) return signedIn.value;
    busy.value = true;
    lastError.value = null;
    try {
      final r = await _call('signIn', GameAuth.signIn);
      final ok =
          r != null ||
          (await _call('isSignedIn', () => GameAuth.isSignedIn) ?? false);
      signedIn.value = ok;
      if (ok) await _afterSignIn();
      return ok;
    } finally {
      busy.value = false;
    }
  }

  Future<void> submitCup(int ms) async {
    if (!signedIn.value ||
        !GamesConfig.isSet(GamesConfig.weeklyCupLeaderboard)) {
      return;
    }
    await _call(
      'submitCup',
      () => Leaderboards.submitScore(
        score: Score(
          androidLeaderboardID: GamesConfig.weeklyCupLeaderboard,
          value: ms,
        ),
      ),
    );
  }

  Future<void> submitEndless(int run) async {
    if (!signedIn.value || !GamesConfig.isSet(GamesConfig.endlessLeaderboard)) {
      return;
    }
    await _call(
      'submitEndless',
      () => Leaderboards.submitScore(
        score: Score(
          androidLeaderboardID: GamesConfig.endlessLeaderboard,
          value: run,
        ),
      ),
    );
  }

  Future<void> unlock(String achievementId) async {
    final id = GamesConfig.achievements[achievementId] ?? '';
    if (!signedIn.value || !GamesConfig.isSet(id)) return;
    await _call(
      'unlock',
      () => Achievements.unlock(achievement: Achievement(androidID: id)),
    );
  }

  /// This week's top players, or null when unavailable.
  Future<List<CupEntry>?> loadCup() async {
    if (!signedIn.value ||
        !GamesConfig.isSet(GamesConfig.weeklyCupLeaderboard)) {
      return null;
    }
    final top = await _call(
      'loadCup',
      () => Leaderboards.loadLeaderboardScores(
        androidLeaderboardID: GamesConfig.weeklyCupLeaderboard,
        scope: PlayerScope.global,
        timeScope: TimeScope.week,
        maxResults: 10,
      ),
    );
    if (top == null) return null;
    final me = playerName.value;
    return [
      for (final s in top)
        CupEntry(
          rank: s.rank,
          name: s.scoreHolder.displayName,
          ms: s.rawScore,
          isMe: me != null && s.scoreHolder.displayName == me,
        ),
    ];
  }

  Future<void> showCupLeaderboard() async {
    if (!GamesConfig.isSet(GamesConfig.weeklyCupLeaderboard)) return;
    await _call(
      'showCup',
      () => Leaderboards.showLeaderboards(
        androidLeaderboardID: GamesConfig.weeklyCupLeaderboard,
        timeScope: TimeScope.week,
      ),
    );
  }

  Future<void> showAchievements() async {
    await _call('showAchievements', Achievements.showAchievements);
  }

  /// Saves [json] to the player's Play Games cloud save.
  Future<bool> backup(String json) async {
    if (!signedIn.value) return false;
    lastError.value = null;
    final r = await _call(
      'backup',
      () => SaveGame.saveGame(
        data: json,
        name: GamesConfig.cloudSaveName,
        description: 'Arrow Path progress',
      ),
    );
    if (r == null && lastError.value != null) return false;
    await _storage.write(
      StorageKeys.cloudSavedAt,
      DateTime.now().toIso8601String(),
    );
    return true;
  }

  Future<String?> restore() async {
    if (!signedIn.value) return null;
    return _call(
      'restore',
      () => SaveGame.loadGame(name: GamesConfig.cloudSaveName),
    );
  }

  DateTime? get lastBackup {
    final s = _storage.readString(StorageKeys.cloudSavedAt);
    return s == null ? null : DateTime.tryParse(s);
  }
}
