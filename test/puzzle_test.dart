import 'dart:math';

import 'package:chessmemo/models/puzzle_progress.dart';
import 'package:chessmemo/models/puzzle_record.dart';
import 'package:chessmemo/models/puzzle_stage.dart';
import 'package:chessmemo/services/puzzle_catalog.dart';
import 'package:chessmemo/services/puzzle_session_controller.dart';
import 'package:dartchess/dartchess.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'all 60 stages have complete, unique themed puzzle sessions',
    () async {
      final catalog = await PuzzleCatalog.load();
      expect(catalog.totalPuzzleCount, 260);

      expect(PuzzleStage.all, hasLength(60));
      expect(PuzzleStage.all.map((stage) => stage.id).toSet(), hasLength(60));
      final allPuzzleIds = <String>{};
      for (final stage in PuzzleStage.all) {
        final session = catalog.createSession(stage, random: Random(stage.id));
        expect(
          session,
          hasLength(stage.normalPuzzleCount + 1),
          reason: 'Stage ${stage.id}',
        );
        expect(session.last.isBoss, isTrue, reason: 'Stage ${stage.id}');
        expect(session.map((puzzle) => puzzle.id).toSet(), hasLength(session.length));
        expect(session.where((puzzle) => puzzle.isBoss), hasLength(1));
        for (final puzzle in session) {
          expect(allPuzzleIds.add(puzzle.id), isTrue, reason: 'Duplicate ${puzzle.id}');
        }
        for (final group in stage.normalGroups) {
          expect(
            session
                .take(stage.normalPuzzleCount)
                .where(
                  (puzzle) =>
                      puzzle.themeIds.any(group.themeIds.contains) &&
                      !group.excludeThemeIds.any(puzzle.themeIds.contains),
                )
                .length,
            greaterThanOrEqualTo(group.count),
            reason: 'Stage ${stage.id}, ${group.themeIds}',
          );
        }
      }

      final promotionStages = [43, 44, 45];
      for (final stageId in promotionStages) {
        final promotionSession = catalog.createSession(
          PuzzleStage.byId(stageId)!,
          random: Random(stageId),
        );
        expect(promotionSession.last.isBoss, isTrue);
        expect(
          promotionSession.take(promotionSession.length - 1).every(
            (puzzle) =>
                puzzle.themeIds.contains('promotion') ||
                puzzle.themeIds.contains('underPromotion') ||
                puzzle.themeIds.contains('endgame') ||
                puzzle.themeIds.contains('advancedPawn') ||
                puzzle.themeIds.contains('mate') ||
                puzzle.themeIds.contains('crushing'),
          ),
          isTrue,
        );
      }
    },
  );

  test('normalizes the forced move once and validates special legal moves', () {
    final record = PuzzleRecord.fromJson({
      'id': 'castle-test',
      'stageId': 3,
      'role': 'puzzle',
      'rawFen': 'r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1',
      'moves': ['e1g1', 'e8c8'],
      'rating': 900,
      'themeIds': ['fork'],
      'gameUrl': '',
    });
    expect(record.solverSide, Side.black);
    expect(record.startFen.split(' ')[0], 'r3k2r/8/8/8/8/8/8/R4RK1');
    expect(record.solutionMoves, ['e8c8']);

    final promotion = PuzzleRecord.fromJson({
      'id': 'underpromotion-test',
      'stageId': 15,
      'role': 'puzzle',
      'rawFen': '4k3/P7/8/8/8/8/8/4K3 b - - 0 1',
      'moves': ['e8d7', 'a7a8n'],
      'rating': 1450,
      'themeIds': ['promotion', 'underPromotion'],
      'gameUrl': '',
    });
    expect(promotion.solutionMoves, ['a7a8n']);
    expect(promotion.solutionSan.single, contains('N'));
  });

  test(
    'session rejects a wrong legal move, autoplays the reply, and awards stars',
    () async {
      final catalog = await PuzzleCatalog.load();
      final stage = PuzzleStage.byId(3)!;
      final puzzles = catalog.createSession(stage, random: Random(3));
      final session = PuzzleSessionController(stage: stage, puzzles: puzzles);
      addTearDown(session.dispose);

      final first = session.currentPuzzle.solutionMoves.first;
      final from = first.substring(0, 2);
      final to = first.substring(2, 4);
      final before = session.fen;
      String? wrongFrom;
      String? wrongTo;
      for (final square in Square.values) {
        for (final target in session.legalTargetsFrom(square.name)) {
          if (square.name != from || target != to) {
            wrongFrom = square.name;
            wrongTo = target;
            break;
          }
        }
        if (wrongFrom != null) break;
      }
      expect(wrongFrom, isNotNull);

      expect(
        await session.submitMove(wrongFrom!, wrongTo!),
        PuzzleMoveResult.incorrect,
      );
      expect(session.fen, before);

      PuzzleMoveResult? result;
      for (
        var index = 0;
        index < session.currentPuzzle.solutionMoves.length &&
            !session.isCompleted;
        index += 2
      ) {
        final move = session.currentPuzzle.solutionMoves[index];
        result = await session.submitMove(
          move.substring(0, 2),
          move.substring(2, 4),
          promotion: move.length == 5 ? move.substring(4) : 'q',
        );
      }
      expect(session.isCompleted, isTrue);
      expect(result, PuzzleMoveResult.solved);
      expect(session.results.last.stars, 2);
      expect(session.results.last.mistakes, 1);
    },
  );

  test('progress round-trips and advances the recommended path', () {
    final progress = PuzzleProgress()
        .recordedAttempt('puzzle-1')
        .recordedHint('puzzle-1')
        .recordedPuzzleResult('puzzle-1', 2)
        .completedStage(1, 2);
    final restored = PuzzleProgress.fromJsonString(progress.toJsonString());

    expect(restored.unlockedStageId, 2);
    expect(restored.completedStageIds, contains(1));
    expect(restored.stageStarsById[1], 2);
    expect(restored.puzzleAttemptsById['puzzle-1'], 1);
    expect(restored.puzzleBestStarsById['puzzle-1'], 2);
    expect(restored.solvedPuzzleIds, contains('puzzle-1'));
    expect(restored.hintedPuzzleIds, contains('puzzle-1'));
    expect(restored.totalPuzzlesSolved, 1);
  });

  test('legacy 20-stage progress migrates to the new 60-stage path', () {
    final migrated = PuzzleProgress.fromJson({
      'unlockedStageId': 2,
      'lastOpenedStageId': 3,
      'completedStageIds': [1],
      'stageStarsById': {'1': 2},
    });
    expect(migrated.unlockedStageId, 4);
    expect(migrated.lastOpenedStageId, 7);
    expect(migrated.completedStageIds, contains(1));
    expect(migrated.stageStarsById[1], 2);
  });

  test('a stage completion advances even with zero earned stars', () {
    final progress = PuzzleProgress().completedStage(1, 0);
    expect(progress.completedStageIds, contains(1));
    expect(progress.unlockedStageId, 2);
    expect(progress.stageStarsById[1], 0);
    expect(PuzzleStage.byId(60), isNotNull);
  });


  test('skipping puzzles still completes the session without a boss gate', () async {
    final catalog = await PuzzleCatalog.load();
    final stage = PuzzleStage.byId(1)!;
    final puzzles = catalog.createSession(stage, random: Random(1));
    final session = PuzzleSessionController(stage: stage, puzzles: puzzles);
    addTearDown(session.dispose);

    while (!session.isSessionComplete) {
      session.skipPuzzle();
      session.nextPuzzle();
    }

    expect(session.results, hasLength(stage.normalPuzzleCount + 1));
    expect(session.results.every((result) => !result.solved), isTrue);
    final progress = PuzzleProgress().completedStage(stage.id, 0);
    expect(progress.completedStageIds, contains(stage.id));
    expect(progress.unlockedStageId, stage.id + 1);
  });

}
