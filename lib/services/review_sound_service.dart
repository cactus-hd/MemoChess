import 'dart:developer' as developer;

import 'package:audioplayers/audioplayers.dart';

class ReviewSoundService {
  final AudioPlayer _player = AudioPlayer();
  bool _disposed = false;

  Future<void> play(String sound) async {
    if (_disposed) return;
    try {
      await _player.play(AssetSource('sounds/$sound.mp3'));
    } catch (error, stackTrace) {
      developer.log(
        'Could not play review sound "$sound".',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    try {
      await _player.dispose();
    } catch (error, stackTrace) {
      developer.log(
        'Could not dispose the review audio player.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
