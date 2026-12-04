import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import 'settings_service.dart';

enum Sfx {
  tap('tap.wav', 0.55),
  whoosh('whoosh.wav', 0.6),
  crash('crash.wav', 0.8),
  hint('hint.wav', 0.7),
  star('star.wav', 0.6),
  win('win.wav', 0.75),
  reward('reward.wav', 0.7);

  const Sfx(this.file, this.volume);
  final String file;
  final double volume;
}

/// Sound effects + optional background music.
///
/// Audio mixes with other apps (it never stops the player's own music) and
/// pauses when the app goes to the background.
class AudioService extends GetxService with WidgetsBindingObserver {
  AudioService(this._settings);

  final SettingsService _settings;
  final _pools = <Sfx, AudioPool>{};

  /// Notes for musical boards, loaded the first time one is needed.
  final _notes = <int, AudioPool>{};
  static const noteCount = 15;

  /// Which note an arrow plays: the tune climbs with the board's progress
  /// ([cleared] of [total]) and the last arrow lands on the top note.
  static int noteFor(int cleared, int total) {
    if (total <= 1 || cleared >= total) return noteCount - 1;
    const wiggle = [0, 2, 1, 3, 2, 4];
    final base = (cleared - 1).clamp(0, total) * 10 ~/ (total - 1);
    return (base + wiggle[(cleared - 1) % wiggle.length]).clamp(
      0,
      noteCount - 2,
    );
  }

  AudioPlayer? _music;
  bool _inForeground = true;

  Future<AudioService> init() async {
    try {
      AudioCache.instance = AudioCache(prefix: 'assets/audio/');
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
            .build(),
      );
      for (final s in Sfx.values) {
        _pools[s] = await AudioPool.create(
          source: AssetSource(s.file),
          maxPlayers: s == Sfx.tap || s == Sfx.whoosh ? 4 : 2,
          playerMode: PlayerMode.lowLatency,
        );
      }
      _music = AudioPlayer(playerId: 'music');
      await _music!.setReleaseMode(ReleaseMode.loop);
      await _music!.setVolume(0.32);
    } catch (e) {
      debugPrint('AudioService init failed: $e');
    }
    WidgetsBinding.instance.addObserver(this);
    ever<bool>(_settings.music, (_) => _syncMusic());
    unawaited(_syncMusic());
    return this;
  }

  void play(Sfx sfx) {
    if (!_settings.sound.value) return;
    final pool = _pools[sfx];
    if (pool == null) return;
    unawaited(_start(pool, sfx.volume));
  }

  /// Plays note [i] (0 = lowest) of the musical-board scale.
  void playNote(int i, {double volume = 0.6}) {
    if (!_settings.sound.value) return;
    final n = i.clamp(0, noteCount - 1);
    final pool = _notes[n];
    if (pool != null) {
      unawaited(_start(pool, volume));
      return;
    }
    unawaited(() async {
      try {
        final p = _notes[n] ??= await AudioPool.create(
          source: AssetSource('note_${n.toString().padLeft(2, '0')}.wav'),
          maxPlayers: 2,
          playerMode: PlayerMode.lowLatency,
        );
        await _start(p, volume);
      } catch (e) {
        debugPrint('note: $e');
      }
    }());
  }

  /// Like [play], at a different volume.
  void playAt(Sfx sfx, double volume) {
    if (!_settings.sound.value) return;
    final pool = _pools[sfx];
    if (pool != null) unawaited(_start(pool, volume));
  }

  Future<void> _start(AudioPool pool, double volume) async {
    try {
      await pool.start(volume: volume);
    } catch (e) {
      debugPrint('sfx: $e');
    }
  }

  Future<void> _syncMusic() async {
    final player = _music;
    if (player == null) return;
    try {
      if (_settings.music.value && _inForeground) {
        if (player.state != PlayerState.playing) {
          await player.play(AssetSource('music_loop.wav'));
        }
      } else if (player.state == PlayerState.playing) {
        await player.pause();
      }
    } catch (e) {
      debugPrint('music: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _inForeground = state == AppLifecycleState.resumed;
    unawaited(_syncMusic());
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final p in [..._pools.values, ..._notes.values]) {
      unawaited(p.dispose());
    }
    unawaited(_music?.dispose());
    super.onClose();
  }
}
