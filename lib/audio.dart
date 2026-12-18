import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';

enum Cue { mirror, valve, day, night, hint, reset, bloom, finish }

class GardenAudio {
  final _music = AudioPlayer();
  final _effects = <Cue, AudioPlayer>{};
  late final AppLifecycleListener _listener;
  bool _active = true,
      _disposed = false,
      _musicEnabled = true,
      _effectsEnabled = true;
  bool _loaded = false;

  GardenAudio(bool music, bool effects) {
    _active =
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _listener = AppLifecycleListener(
      onStateChange: (state) {
        _active = state == AppLifecycleState.resumed;
        configure(_musicEnabled, _effectsEnabled);
      },
    );
    configure(music, effects);
    _prepare();
  }

  Future<void> _prepare() async {
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(respectSilence: true).build(),
      );
      if (_disposed) return;
      await _music.setReleaseMode(ReleaseMode.loop);
      await _music.setVolume(.46);
      await _music.setSource(AssetSource('audio/garden.m4a'));
      if (_disposed) return;
      _loaded = true;
      configure(_musicEnabled, _effectsEnabled);
    } catch (e) {
      debugPrint('Music unavailable: $e');
    }
    for (final cue in Cue.values) {
      if (_disposed) return;
      final player = AudioPlayer();
      try {
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setSource(AssetSource('audio/${cue.name}.wav'));
        if (!_disposed) {
          _effects[cue] = player;
          continue;
        }
      } catch (e) {
        debugPrint('Could not load $cue: $e');
      }
      await player.dispose();
    }
  }

  void configure(bool music, bool effects) {
    _musicEnabled = music;
    _effectsEnabled = effects;
    if (_disposed) return;
    if (_loaded) _guard(_active && music ? _music.resume() : _music.pause());
    if (!_active || !effects) {
      for (final player in _effects.values) {
        if (player.state == PlayerState.playing) _guard(player.stop());
      }
    }
  }

  void play(Cue cue) {
    final player = _effects[cue];
    if (_disposed || !_active || !_effectsEnabled || player == null) return;
    _guard(_play(player));
  }

  Future<void> _play(AudioPlayer player) async {
    if (player.state == PlayerState.playing) await player.stop();
    if (!_disposed && _active && _effectsEnabled) await player.resume();
  }

  void _guard(Future<void> action) {
    unawaited(
      action.catchError((Object e) => debugPrint('Audio playback error: $e')),
    );
  }

  void dispose() {
    _disposed = true;
    _listener.dispose();
    for (final player in [_music, ..._effects.values]) {
      _guard(player.dispose());
    }
  }
}
