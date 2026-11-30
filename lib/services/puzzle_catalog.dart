import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';

import '../models/puzzle_record.dart';
import '../models/puzzle_stage.dart';

class PuzzleCatalog {
  PuzzleCatalog._(this._byStage);

  final Map<int, List<PuzzleRecord>> _byStage;

  static Future<PuzzleCatalog> load() async {
    final source = await rootBundle.loadString(
      'assets/puzzles/starter_pack.json',
    );
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic> || decoded['puzzles'] is! List) {
      throw const FormatException('Puzzle seed pack has an invalid format.');
    }

    final records = <PuzzleRecord>[];
    final seenByStage = <int, Set<String>>{};
    for (final value in decoded['puzzles'] as List) {
      if (value is! Map<String, dynamic>) {
        throw const FormatException(
          'Puzzle seed pack contains an invalid row.',
        );
      }
      final puzzle = PuzzleRecord.fromJson(value);
      if (PuzzleStage.byId(puzzle.stageId) == null) {
        throw FormatException(
          'Puzzle ${puzzle.id} refers to an unknown stage.',
        );
      }
      final stageIds = seenByStage.putIfAbsent(
        puzzle.stageId,
        () => <String>{},
      );
      if (!stageIds.add(puzzle.id)) {
        throw FormatException(
          'Puzzle ${puzzle.id} is duplicated in stage ${puzzle.stageId}.',
        );
      }
      records.add(puzzle);
    }

    final grouped = <int, List<PuzzleRecord>>{};
    for (final stage in PuzzleStage.all) {
      final stageRecords = records
          .where((puzzle) => puzzle.stageId == stage.id)
          .toList(growable: false);
      final normal = stageRecords.where((puzzle) => !puzzle.isBoss).length;
      final bosses = stageRecords.where((puzzle) => puzzle.isBoss).length;
      if (normal != stage.normalPuzzleCount || bosses != 1) {
        throw FormatException(
          'Stage ${stage.id} needs ${stage.normalPuzzleCount} normal puzzles and exactly 1 boss.',
        );
      }
      for (final group in stage.normalGroups) {
        final available = stageRecords.where(
          (puzzle) =>
              !puzzle.isBoss &&
              puzzle.themeIds.any(group.themeIds.contains) &&
              !group.excludeThemeIds.any(puzzle.themeIds.contains),
        );
        if (available.length < group.count) {
          throw FormatException(
            'Stage ${stage.id} is short of ${group.themeIds.join('/')} puzzles.',
          );
        }
      }
      grouped[stage.id] = stageRecords;
    }
    return PuzzleCatalog._(grouped);
  }

  List<PuzzleRecord> createSession(
    PuzzleStage stage, {
    Set<String> solvedPuzzleIds = const {},
    Random? random,
  }) {
    final rng = random ?? Random();
    final available = _byStage[stage.id];
    if (available == null) {
      throw StateError('No puzzle data is available for stage ${stage.id}.');
    }

    final selected = <PuzzleRecord>[];
    final selectedIds = <String>{};
    for (final group in stage.normalGroups) {
      final candidates =
          available
              .where(
                (puzzle) =>
                    !puzzle.isBoss &&
                    puzzle.themeIds.any(group.themeIds.contains) &&
                    !group.excludeThemeIds.any(puzzle.themeIds.contains) &&
                    !selectedIds.contains(puzzle.id),
              )
              .toList();
      final fresh =
          candidates
              .where((puzzle) => !solvedPuzzleIds.contains(puzzle.id))
              .toList();
      final previouslySolved =
          candidates
              .where((puzzle) => solvedPuzzleIds.contains(puzzle.id))
              .toList();
      fresh.shuffle(rng);
      previouslySolved.shuffle(rng);
      final preferred = [...fresh, ...previouslySolved];
      if (preferred.length < group.count) {
        throw StateError(
          'Stage ${stage.id} does not have enough unique puzzles for a session.',
        );
      }
      for (final puzzle in preferred.take(group.count)) {
        selected.add(puzzle);
        selectedIds.add(puzzle.id);
      }
    }

    final boss = available.singleWhere((puzzle) => puzzle.isBoss);
    if (selectedIds.contains(boss.id)) {
      throw StateError('The stage boss cannot also be a normal puzzle.');
    }
    selected.add(boss);
    return List.unmodifiable(selected);
  }

  int get totalPuzzleCount =>
      _byStage.values.fold(0, (total, stage) => total + stage.length);
}
