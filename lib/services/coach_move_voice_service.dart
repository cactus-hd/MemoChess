import 'dart:developer' as developer;

import 'package:audioplayers/audioplayers.dart';

import '../models/coach.dart';
import '../models/game_analysis.dart';

class CoachMoveVoiceService {
  final AudioPlayer _player = AudioPlayer();
  int _request = 0;
  bool _disposed = false;

  Future<void> playRating(Coach coach, MoveQuality quality) async {
    if (_disposed) return;
    final request = ++_request;
    final assetPath = '${coach.ratingVoiceDirectory}/${quality.assetName}.mp3';
    try {
      await _player.stop();
      if (_disposed || request != _request) return;
      await _player.play(
        AssetSource(assetPath.replaceFirst(RegExp(r'^assets/'), '')),
      );
    } catch (error, stackTrace) {
      developer.log(
        'Could not play coach move rating "$assetPath".',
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
        'Could not dispose the coach move voice player.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
