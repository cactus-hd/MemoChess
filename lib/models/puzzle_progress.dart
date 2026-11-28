import 'dart:convert';

class PuzzleProgress {
  PuzzleProgress({
    this.unlockedStageId = 1,
    this.lastOpenedStageId = 1,
    Set<int> completedStageIds = const {},
    Map<int, int> stageStarsById = const {},
    Map<String, int> puzzleAttemptsById = const {},
    Map<String, int> puzzleBestStarsById = const {},
    Set<String> solvedPuzzleIds = const {},
    Set<String> hintedPuzzleIds = const {},
    this.totalPuzzlesSolved = 0,
  }) : completedStageIds = Set.unmodifiable(completedStageIds),
       stageStarsById = Map.unmodifiable(stageStarsById),
       puzzleAttemptsById = Map.unmodifiable(puzzleAttemptsById),
       puzzleBestStarsById = Map.unmodifiable(puzzleBestStarsById),
       solvedPuzzleIds = Set.unmodifiable(solvedPuzzleIds),
       hintedPuzzleIds = Set.unmodifiable(hintedPuzzleIds);

  factory PuzzleProgress.fromJson(Map<String, dynamic> json) {
    int readInt(Object? value, int fallback) =>
        value is int && value >= 0 ? value : fallback;
    Set<int> readIntSet(Object? value) =>
        value is List
            ? value.whereType<int>().where((item) => item > 0).toSet()
            : <int>{};
    Set<String> readStringSet(Object? value) =>
        value is List ? value.whereType<String>().toSet() : <String>{};
    Map<int, int> readIntMap(Object? value) {
      if (value is! Map) return <int, int>{};
      return value.map((key, item) {
        final parsedKey = int.tryParse(key.toString());
        return MapEntry(parsedKey ?? 0, item is int && item >= 0 ? item : 0);
      })..removeWhere((key, _) => key <= 0);
    }

    Map<String, int> readStringIntMap(Object? value) {
      if (value is! Map) return <String, int>{};
      return value.map(
        (key, item) =>
            MapEntry(key.toString(), item is int && item >= 0 ? item : 0),
      );
    }

    return PuzzleProgress(
      unlockedStageId: readInt(json['unlockedStageId'], 1).clamp(1, 20).toInt(),
      lastOpenedStageId:
          readInt(json['lastOpenedStageId'], 1).clamp(1, 20).toInt(),
      completedStageIds: readIntSet(json['completedStageIds']),
      stageStarsById: readIntMap(json['stageStarsById']),
      puzzleAttemptsById: readStringIntMap(json['puzzleAttemptsById']),
      puzzleBestStarsById: readStringIntMap(json['puzzleBestStarsById']),
      solvedPuzzleIds: readStringSet(json['solvedPuzzleIds']),
      hintedPuzzleIds: readStringSet(json['hintedPuzzleIds']),
      totalPuzzlesSolved: readInt(json['totalPuzzlesSolved'], 0),
    );
  }

  factory PuzzleProgress.fromJsonString(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Puzzle progress has an invalid format.');
    }
    return PuzzleProgress.fromJson(decoded);
  }

  final int unlockedStageId;
  final int lastOpenedStageId;
  final Set<int> completedStageIds;
  final Map<int, int> stageStarsById;
  final Map<String, int> puzzleAttemptsById;
  final Map<String, int> puzzleBestStarsById;
  final Set<String> solvedPuzzleIds;
  final Set<String> hintedPuzzleIds;
  final int totalPuzzlesSolved;

  int get totalStars =>
      stageStarsById.values.fold(0, (total, stars) => total + stars);

  Map<String, Object> toJson() => {
    'unlockedStageId': unlockedStageId,
    'lastOpenedStageId': lastOpenedStageId,
    'completedStageIds': completedStageIds.toList()..sort(),
    'stageStarsById': stageStarsById.map(
      (key, value) => MapEntry(key.toString(), value),
    ),
    'puzzleAttemptsById': puzzleAttemptsById,
    'puzzleBestStarsById': puzzleBestStarsById,
    'solvedPuzzleIds': solvedPuzzleIds.toList()..sort(),
    'hintedPuzzleIds': hintedPuzzleIds.toList()..sort(),
    'totalPuzzlesSolved': totalPuzzlesSolved,
  };

  String toJsonString() => jsonEncode(toJson());

  PuzzleProgress openedStage(int stageId) => _copy(lastOpenedStageId: stageId);

  PuzzleProgress recordedAttempt(String puzzleId) {
    final attempts = Map<String, int>.of(puzzleAttemptsById);
    attempts.update(puzzleId, (value) => value + 1, ifAbsent: () => 1);
    return _copy(puzzleAttemptsById: attempts);
  }

  PuzzleProgress recordedHint(String puzzleId) =>
      _copy(hintedPuzzleIds: {...hintedPuzzleIds, puzzleId});

  PuzzleProgress recordedPuzzleResult(String puzzleId, int stars) {
    if (stars <= 0) return this;
    final bestStars = Map<String, int>.of(puzzleBestStarsById);
    final previousStars = bestStars[puzzleId] ?? 0;
    bestStars[puzzleId] = stars > previousStars ? stars : previousStars;
    final isFirstSolve = !solvedPuzzleIds.contains(puzzleId);
    return _copy(
      puzzleBestStarsById: bestStars,
      solvedPuzzleIds: {...solvedPuzzleIds, puzzleId},
      totalPuzzlesSolved: totalPuzzlesSolved + (isFirstSolve ? 1 : 0),
    );
  }

  PuzzleProgress completedStage(int stageId, int stars) {
    if (stars <= 0) return this;
    final updatedStars = Map<int, int>.of(stageStarsById);
    final previousStars = updatedStars[stageId] ?? 0;
    updatedStars[stageId] = stars > previousStars ? stars : previousStars;
    return _copy(
      completedStageIds: {...completedStageIds, stageId},
      stageStarsById: updatedStars,
      unlockedStageId:
          stageId < 20 && stageId >= unlockedStageId
              ? stageId + 1
              : unlockedStageId,
    );
  }

  PuzzleProgress _copy({
    int? unlockedStageId,
    int? lastOpenedStageId,
    Set<int>? completedStageIds,
    Map<int, int>? stageStarsById,
    Map<String, int>? puzzleAttemptsById,
    Map<String, int>? puzzleBestStarsById,
    Set<String>? solvedPuzzleIds,
    Set<String>? hintedPuzzleIds,
    int? totalPuzzlesSolved,
  }) => PuzzleProgress(
    unlockedStageId: unlockedStageId ?? this.unlockedStageId,
    lastOpenedStageId: lastOpenedStageId ?? this.lastOpenedStageId,
    completedStageIds: completedStageIds ?? this.completedStageIds,
    stageStarsById: stageStarsById ?? this.stageStarsById,
    puzzleAttemptsById: puzzleAttemptsById ?? this.puzzleAttemptsById,
    puzzleBestStarsById: puzzleBestStarsById ?? this.puzzleBestStarsById,
    solvedPuzzleIds: solvedPuzzleIds ?? this.solvedPuzzleIds,
    hintedPuzzleIds: hintedPuzzleIds ?? this.hintedPuzzleIds,
    totalPuzzlesSolved: totalPuzzlesSolved ?? this.totalPuzzlesSolved,
  );
}
