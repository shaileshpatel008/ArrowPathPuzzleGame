import 'package:get/get.dart';

import 'storage_service.dart';

/// One exit of a recorded run: which arrow, and when (ms after the start).
typedef GhostExit = ({int id, int ms});

/// The player's best run on each board, for the ghost race.
class GhostService extends GetxService {
  GhostService(this._storage);

  final StorageService _storage;

  static GhostService? get maybe =>
      Get.isRegistered<GhostService>() ? Get.find<GhostService>() : null;

  static String _key(String board) => 'ghost.$board';

  /// Best run on [board], or null when there is none yet.
  List<GhostExit>? best(String board) {
    final raw = _storage.readString(_key(board));
    if (raw == null || raw.isEmpty) return null;
    final exits = <GhostExit>[];
    for (final part in raw.split(',')) {
      final bits = part.split(':');
      if (bits.length != 2) return null;
      final id = int.tryParse(bits[0]), ms = int.tryParse(bits[1]);
      if (id == null || ms == null) return null;
      exits.add((id: id, ms: ms));
    }
    return exits.isEmpty ? null : exits;
  }

  /// Saves [exits] when it beats the stored run. Returns the previous best
  /// time in ms (null when this was the first run).
  Future<int?> offer(String board, List<GhostExit> exits) async {
    if (exits.isEmpty) return null;
    final previous = best(board)?.last.ms;
    if (previous == null || exits.last.ms < previous) {
      await _storage.write(
        _key(board),
        exits.map((e) => '${e.id}:${e.ms}').join(','),
      );
    }
    return previous;
  }
}
