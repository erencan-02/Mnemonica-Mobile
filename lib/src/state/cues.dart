/// Sound and vibration cues for right and wrong answers and the timer's last seconds.
library;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// What each cue sounds like (assets/sounds, made by tool/make_sounds.mjs) and feels like.
/// Add a cue by adding a value.
enum Cue {
  /// Rising two-note chime, a light tap.
  correct('sounds/correct.wav', [HapticFeedback.lightImpact]),

  /// Low buzz, two firm taps.
  wrong('sounds/wrong.wav', [HapticFeedback.heavyImpact, HapticFeedback.heavyImpact]),

  /// Short click for the last seconds of the timer.
  tick('sounds/tick.wav', [HapticFeedback.selectionClick]);

  const Cue(this.sound, this.haptics);

  final String sound;
  final List<Future<void> Function()> haptics;
}

class Cues {
  final _players = <Cue, AudioPlayer>{};
  bool _configured = false;

  Future<void> play(Cue cue, {required bool sound, required bool vibration}) async {
    if (vibration) _vibrate(cue);
    if (sound) await _sound(cue);
  }

  Future<void> _vibrate(Cue cue) async {
    for (final (i, haptic) in cue.haptics.indexed) {
      if (i > 0) await Future<void>.delayed(const Duration(milliseconds: 120));
      await haptic();
    }
  }

  Future<void> _sound(Cue cue) async {
    try {
      if (!_configured) {
        _configured = true;
        // Play along with other apps' audio (music keeps playing) and respect the silent switch.
        await AudioPlayer.global.setAudioContext(
          AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
        );
      }
      final player = _players[cue] ??= AudioPlayer()..setPlayerMode(PlayerMode.lowLatency);
      await player.stop();
      await player.play(AssetSource(cue.sound), volume: 0.8);
    } catch (_) {
      // A missing audio device must never break the game.
    }
  }
}
