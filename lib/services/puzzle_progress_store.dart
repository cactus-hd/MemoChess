import 'package:shared_preferences/shared_preferences.dart';

import '../models/puzzle_progress.dart';

class PuzzleProgressStore {
  PuzzleProgressStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  static const _storageKey = 'puzzle_progress_v1';
  final SharedPreferencesAsync _preferences;

  Future<PuzzleProgress> load() async {
    final stored = await _preferences.getString(_storageKey);
    if (stored == null) return PuzzleProgress();
    return PuzzleProgress.fromJsonString(stored);
  }

  Future<void> save(PuzzleProgress progress) =>
      _preferences.setString(_storageKey, progress.toJsonString());
}
