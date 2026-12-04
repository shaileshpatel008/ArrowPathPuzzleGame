import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/constants/storage_keys.dart';
import '../../core/theme/skins.dart';
import 'storage_service.dart';

/// Player preferences. Every field is reactive and persisted on change.
class SettingsService extends GetxService {
  SettingsService(this._storage);

  final StorageService _storage;

  late final RxString skinId;
  late final RxBool aimByDefault;
  late final RxBool sound;
  late final RxBool music;

  /// Each arrow plays a note, so a board plays a little tune.
  late final RxBool musical;
  late final RxBool haptics;
  late final RxBool colorBlind;
  late final RxBool reduceMotion;

  /// Draw arrows in four colours, one per direction.
  late final RxBool colourByDirection;

  /// Arrow line thickness: 0 = auto (by difficulty), 1 thin, 2 normal,
  /// 3 bold.
  late final RxInt lineThickness;

  /// Chosen language code ("de"), or null to follow the phone.
  late final RxnString languageCode;

  SettingsService init() {
    skinId = (_storage.readString(StorageKeys.skinId) ?? Skins.daylight.id).obs;
    aimByDefault = _bool(StorageKeys.aimByDefault, false);
    sound = _bool(StorageKeys.sound, true);
    music = _bool(StorageKeys.music, false);
    musical = _bool(StorageKeys.musical, true);
    haptics = _bool(StorageKeys.haptics, true);
    colorBlind = _bool(StorageKeys.colorBlind, false);
    reduceMotion = _bool(StorageKeys.reduceMotion, false);
    colourByDirection = _bool(StorageKeys.colourByDirection, false);
    lineThickness = _storage.readInt(StorageKeys.lineThickness).obs;
    ever<int>(
      lineThickness,
      (v) => _storage.write(StorageKeys.lineThickness, v),
    );
    languageCode = RxnString(_storage.readString(StorageKeys.languageCode));
    ever<String?>(languageCode, (v) {
      if (v == null) {
        _storage.remove(StorageKeys.languageCode);
      } else {
        _storage.write(StorageKeys.languageCode, v);
      }
    });
    ever<String>(skinId, (v) => _storage.write(StorageKeys.skinId, v));
    return this;
  }

  Skin get skin => Skins.byId(skinId.value);

  RxBool _bool(String key, bool fallback) {
    final rx = _storage.readBool(key, fallback: fallback).obs;
    ever<bool>(rx, (v) => _storage.write(key, v));
    return rx;
  }

  // ----- Haptics --------------------------------------------------------------

  void tick() {
    if (haptics.value) HapticFeedback.selectionClick();
  }

  void lightImpact() {
    if (haptics.value) HapticFeedback.lightImpact();
  }

  void heavyImpact() {
    if (haptics.value) HapticFeedback.heavyImpact();
  }

  void success() {
    if (haptics.value) HapticFeedback.mediumImpact();
  }
}
