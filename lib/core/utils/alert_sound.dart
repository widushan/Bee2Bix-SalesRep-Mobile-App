import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

class BeeAlertSound {
  BeeAlertSound._();

  static final AudioPlayer _player = AudioPlayer();
  static bool enabled = true;

  static Future<void> playDispatchChime({bool force = false}) async {
    if (!enabled && !force) return;
    try {
      await _player.stop();
      await _player.setVolume(1.0);
      await _player.play(AssetSource('sounds/delivery-alert.wav'));
      HapticFeedback.mediumImpact();
    } catch (_) {
      try {
        await SystemSound.play(SystemSoundType.alert);
      } catch (_) {}
    }
  }
}
