import 'package:arrowpathpuzzle/app/core/constants/storage_keys.dart';
import 'package:arrowpathpuzzle/app/data/services/player_stats_service.dart';
import 'package:arrowpathpuzzle/app/data/services/progress_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/test_app.dart';

void main() {
  test('v1 players get pictures for the levels they already cleared', () {
    final storage = MemoryStorage()..m[StorageKeys.highestCleared] = 23;
    final progress = ProgressService(storage).init();
    final stats = PlayerStatsService(storage, progress).init();
    expect(stats.albumCount, 23);
    expect(stats.isCollected('heart'), isTrue);
    expect(stats.s.boards, 23);
    expect(storage.m[StorageKeys.player], isNotNull);

    // Runs only once: a second start keeps the saved album as it is.
    final again = PlayerStatsService(storage, progress).init();
    expect(again.albumCount, 23);
  });

  test('new players start with an empty album', () {
    final storage = MemoryStorage();
    final progress = ProgressService(storage).init();
    final stats = PlayerStatsService(storage, progress).init();
    expect(stats.albumCount, 0);
  });
}
