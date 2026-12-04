import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../models/photo_puzzle.dart';
import 'storage_service.dart';

/// Photo Puzzle: picks a photo with the system photo picker (no storage
/// permission) and keeps the player's latest photo board.
class PhotoService extends GetxService {
  PhotoService(this._storage);

  static const _channel = MethodChannel('arrowpath/photo');
  static const _key = 'photo.current';
  static const _countKey = 'photo.count';

  static PhotoService? get maybe =>
      Get.isRegistered<PhotoService>() ? Get.find<PhotoService>() : null;

  final StorageService _storage;
  late final current = Rxn<PhotoPuzzle>(
    PhotoPuzzle.decode(_storage.readString(_key)),
  );

  /// Photo boards made so far.
  int get count => _storage.readInt(_countKey);

  /// The board for photo [number] when it is the one kept.
  PhotoPuzzle? byNumber(int number) {
    final p = current.value;
    return p != null && p.number == number ? p : null;
  }

  /// Opens the photo picker. Null when the player backs out.
  Future<PhotoPuzzle?> pick() async {
    final Uint8List? bytes;
    try {
      bytes = await _channel.invokeMethod<Uint8List>('pick');
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      debugPrint('[Photo] $e');
      rethrow;
    }
    if (bytes == null || bytes.isEmpty) return null;
    return save(await PhotoPuzzle.fromImage(bytes, count + 1));
  }

  Future<PhotoPuzzle> save(PhotoPuzzle p) async {
    await _storage.write(_key, p.encode());
    await _storage.write(_countKey, p.number);
    current.value = p;
    return p;
  }
}
