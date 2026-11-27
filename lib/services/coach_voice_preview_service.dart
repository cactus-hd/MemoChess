import 'dart:developer' as developer;

import 'package:audioplayers/audioplayers.dart';

class CoachVoicePreviewService {
  final AudioPlayer _player = AudioPlayer();
  int _request = 0;
  bool _disposed = false;

  Future<void> play(String assetPath) async {
    if (_disposed) return;
    final request = ++_request;
    try {
      await _player.stop();
      if (_disposed || request != _request) return;
      final sourcePath = assetPath.replaceFirst(RegExp(r'^assets/'), '');
      await _player.play(AssetSource(sourcePath));
    } catch (error, stackTrace) {
      developer.log(
        'Could not play coach voice preview "$assetPath".',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _request++;
    try {
      await _player.dispose();
    } catch (error, stackTrace) {
      developer.log(
        'Could not dispose the coach voice preview player.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
