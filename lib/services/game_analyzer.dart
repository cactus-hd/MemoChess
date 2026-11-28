import 'dart:developer' as developer;
import 'dart:math' as math;

import 'package:dartchess/dartchess.dart';

import '../models/chess_game.dart';
import '../models/game_analysis.dart';
import '../models/lichess_accuracy.dart';
import 'move_rating.dart';
import 'opening_book.dart';
import 'stockfish_service.dart';

class GameAnalyzer {
  static const _standardStartFen =
      'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';
  static String get analysisProfileDescription =>
      StockfishService.profileDescription;
  static int get analysisNodeBudget => StockfishService.analysisNodeBudget;

  static const _expectedPointsEstimator = LichessExpectedScoreProxy();
  static const _openingBook = OpeningBook();

  StockfishService? _engine;
  bool _cancelled = false;

  void cancel() {
    _cancelled = true;
    _engine?.cancelCurrentSearch();
  }

  Future<AnalysisReport> analyze(
    ChessGame game, {
    void Function(int completed, int total, int nodes, int depth)? onProgress,
  }) async {
    final stopwatch = Stopwatch()..start();
    _cancelled = false;
    final engine = StockfishService();
    _engine = engine;
    final evaluations = <EngineEvaluation>[];

    try {
      await engine.start();
      final total = game.positions.length;
      for (var index = 0; index < total; index++) {
        if (_cancelled) throw const AnalysisCancelledException();
        onProgress?.call(index, total, 0, 0);
        final fen = game.positions[index];
        final position = Chess.fromSetup(Setup.parseFen(fen));
        final evaluation =
            position.isCheckmate
                ? _checkmateEvaluation(fen)
                : await engine.analyseFen(
                  fen,
                  initialFen: game.initialFen,
                  historyMoves:
                      game.moves.take(index).map((move) => move.uci).toList(),
                  nodeBudget: StockfishService.analysisNodeBudget,
                  onProgress:
                      (depth, nodes) =>
                          onProgress?.call(index, total, nodes, depth),
                );
        evaluations.add(evaluation);
        onProgress?.call(index + 1, total, 0, 0);
      }

      final deepPositions = _selectDeepPositions(game, evaluations);
      final deepVariationCount =
          deepPositions.values.any((needsAlternatives) => needsAlternatives)
              ? 2
              : 1;
      for (final entry in deepPositions.entries) {
        if (_cancelled) throw const AnalysisCancelledException();
        final index = entry.key;
        if (game.positions[index].isEmpty) continue;
        final fen = game.positions[index];
        final position = Chess.fromSetup(Setup.parseFen(fen));
        if (position.isCheckmate) continue;
        evaluations[index] = await engine.analyseFen(
          fen,
          initialFen: game.initialFen,
          historyMoves: game.moves.take(index).map((move) => move.uci).toList(),
          nodeBudget: StockfishService.deepAnalysisNodeBudget,
          variationCount: deepVariationCount,
          onProgress:
              (depth, nodes) => onProgress?.call(total, total, nodes, depth),
        );
      }

      final sans = game.moves.map((move) => move.san).toList(growable: false);
      final moveAnalyses = <MoveAnalysis>[];
      for (var index = 0; index < game.moves.length; index++) {
        final move = game.moves[index];
        final before = evaluations[index];
        final after = evaluations[index + 1];
        final beforeExpected = _expectedPoints(
          before,
          game,
          move.isWhite,
          index,
        );
        final afterExpected = _expectedPoints(
          after,
          game,
          move.isWhite,
          index + 1,
        );
        final expectedPointsLost =
            (beforeExpected.expectedPoints - afterExpected.expectedPoints)
                .clamp(0.0, 1.0)
                .toDouble();
        final bestMove = before.bestMove;
        final isEngineTopMove =
            bestMove != null &&
            bestMove.toLowerCase() == move.uci.toLowerCase();
        final isBookMove =
            game.initialFen == _standardStartFen &&
            expectedPointsLost <=
                ChessComV2MoveClassifier.excellentUpperBound &&
            _openingBook.isBookMove(sans, index);
        final isBrilliantMove = SpecialMoveDetector.isBrilliant(
          expectedPointsLost: expectedPointsLost,
          isEngineTopMove: isEngineTopMove,
          isConfirmedSacrifice: _isConfirmedSacrifice(move, after),
          expectedPointsBefore: beforeExpected.expectedPoints,
          expectedPointsAfter: afterExpected.expectedPoints,
        );
        final isGreatMove =
            !isBrilliantMove &&
            SpecialMoveDetector.isGreat(
              expectedPointsLost: expectedPointsLost,
              bestCandidateExpectedPoints: beforeExpected.expectedPoints,
              alternativeExpectedPoints: _secondBestExpectedPoints(
                before,
                move.isWhite,
              ),
            );
        final isMiss =
            !isEngineTopMove &&
            index > 0 &&
            _isMiss(
              game,
              evaluations,
              index,
              move.isWhite,
              beforeExpected.expectedPoints,
              afterExpected.expectedPoints,
              expectedPointsLost,
            );
        final mateQuality = MateMoveClassifier.classifyTransition(
          before: before,
          after: after,
          moverIsWhite: move.isWhite,
        );

        final quality =
            mateQuality ??
            (isBookMove
                ? MoveQuality.book
                : isBrilliantMove
                ? MoveQuality.brilliant
                : isGreatMove
                ? MoveQuality.great
                : isMiss
                ? MoveQuality.miss
                : ChessComV2MoveClassifier.classifyBase(expectedPointsLost));
        final moverWinPercentBefore = before.winPercent(move.isWhite);
        final moverWinPercentAfter = after.winPercent(move.isWhite);
        final accuracy = LichessAccuracy.moveAccuracy(
          moverWinPercentBefore,
          moverWinPercentAfter,
        );
        final rawLoss =
            move.isWhite
                ? before.normalizedCentipawns - after.normalizedCentipawns
                : after.normalizedCentipawns - before.normalizedCentipawns;
        final loss = math.max(0, rawLoss).toInt();
        final bestMoveLine = _toSanLine(
          game.positions[index],
          bestMove == null ? const [] : [bestMove],
        );
        final bestLine = _toSanLine(game.positions[index], before.variation);
        final specialReason =
            mateQuality != null
                ? 'A forced mate was created or lost; the mate-specific Lichess thresholds were applied.'
                : isBookMove
                ? OpeningBook.sourceDescription
                : isBrilliantMove
                ? 'Near-best move with a confirmed material sacrifice and adequate compensation.'
                : isGreatMove
                ? 'Near-best move was materially stronger than the next engine candidate.'
                : isMiss
                ? 'A winning opportunity created by the opponent was not converted.'
                : null;

        moveAnalyses.add(
          MoveAnalysis(
            move: move,
            quality: quality,
            centipawnLoss: loss,
            bestMove: bestMove,
            bestMoveSan: bestMoveLine.isEmpty ? null : bestMoveLine.first,
            bestLineSan: bestLine,
            before: before,
            after: after,
            accuracyEstimate: accuracy.round().clamp(0, 100).toInt(),
            expectedPointsBefore: beforeExpected.expectedPoints,
            expectedPointsAfter: afterExpected.expectedPoints,
            expectedPointsLost: expectedPointsLost,
            expectedPointsModelId: beforeExpected.modelId,
            expectedPointsIsRatingAware: beforeExpected.isRatingAware,
            expectedPointsIsFallback: beforeExpected.isFallback,
            lichessWinPercentBefore: moverWinPercentBefore,
            lichessWinPercentAfter: moverWinPercentAfter,
            isEngineTopMove: isEngineTopMove,
            isBookMove: isBookMove,
            bookSource: isBookMove ? OpeningBook.sourceDescription : null,
            specialReason: specialReason,
            classificationConfigVersion: ChessComV2MoveClassifier.configVersion,
            specialHeuristicsVersion: SpecialMoveDetector.configVersion,
          ),
        );
      }

      stopwatch.stop();
      return AnalysisReport(
        game: game,
        evaluations: evaluations,
        moveAnalyses: moveAnalyses,
        analysisTime: stopwatch.elapsed,
      );
    } catch (error, stackTrace) {
      if (error is! AnalysisCancelledException) {
        developer.log(
          'Game analysis failed',
          error: error,
          stackTrace: stackTrace,
        );
      }
      rethrow;
    } finally {
      await engine.dispose();
      if (identical(_engine, engine)) _engine = null;
    }
  }

  Map<int, bool> _selectDeepPositions(
    ChessGame game,
    List<EngineEvaluation> evaluations,
  ) {
    final selected = <int, bool>{};
    for (var index = 0; index < game.moves.length; index++) {
      final move = game.moves[index];
      final before = evaluations[index];
      final after = evaluations[index + 1];
      final beforeExpected = _expectedPoints(before, game, move.isWhite, index);
      final afterExpected = _expectedPoints(
        after,
        game,
        move.isWhite,
        index + 1,
      );
      final loss =
          (beforeExpected.expectedPoints - afterExpected.expectedPoints)
              .clamp(0.0, 1.0)
              .toDouble();
      final needsBoundaryReview =
          ChessComV2MoveClassifier.isNearClassificationBoundary(loss);
      final bestMove = before.bestMove;
      final isTopMove =
          bestMove != null && bestMove.toLowerCase() == move.uci.toLowerCase();
      final potentialBrilliant =
          isTopMove &&
          ChessComV2MoveClassifier.isNearBest(loss) &&
          beforeExpected.expectedPoints <= 0.70 &&
          afterExpected.expectedPoints >= 0.45 &&
          _isConfirmedSacrifice(move, after);
      final potentialGreat =
          isTopMove &&
          ChessComV2MoveClassifier.isNearBest(loss) &&
          beforeExpected.expectedPoints >= 0.45 &&
          beforeExpected.expectedPoints <= 0.58 &&
          _isForcingCandidate(move);
      final potentialMiss =
          !isTopMove &&
          index > 0 &&
          _isMiss(
            game,
            evaluations,
            index,
            move.isWhite,
            beforeExpected.expectedPoints,
            afterExpected.expectedPoints,
            loss,
          );
      final potentialMate = before.isMate || after.isMate;

      if (needsBoundaryReview ||
          potentialBrilliant ||
          potentialGreat ||
          potentialMiss ||
          potentialMate) {
        _addDeepPosition(selected, index, potentialBrilliant || potentialGreat);
        _addDeepPosition(
          selected,
          index + 1,
          potentialBrilliant || potentialGreat,
        );
      }
    }
    return selected;
  }

  void _addDeepPosition(
    Map<int, bool> selected,
    int index,
    bool needsAlternatives,
  ) {
    selected[index] = (selected[index] ?? false) || needsAlternatives;
  }

  ExpectedPointsResult _expectedPoints(
    EngineEvaluation evaluation,
    ChessGame game,
    bool forWhite,
    int ply,
  ) {
    final playerElo = forWhite ? game.whiteElo : game.blackElo;
    final opponentElo = forWhite ? game.blackElo : game.whiteElo;
    return _expectedPointsEstimator.estimate(
      whiteCentipawns: evaluation.normalizedCentipawns,
      forWhite: forWhite,
      playerElo: playerElo,
      opponentElo: opponentElo,
      timeControl: game.timeControl == 'Unknown' ? null : game.timeControl,
      ply: ply,
      isTerminalMate: evaluation.isTerminalMate,
      isTerminalDraw: evaluation.isTerminalDraw,
    );
  }

  EngineEvaluation _checkmateEvaluation(String fen) {
    final fenParts = fen.trim().split(RegExp(r'\s+'));
    final rawScore = fenParts.length > 1 && fenParts[1] == 'b' ? 1 : -1;
    return EngineEvaluation(
      whiteCentipawns: rawScore * 100000,
      rawScore: rawScore,
      isMate: true,
      bestMove: null,
      variation: const [],
      depth: 0,
      isTerminalMate: true,
      engineVersion: 'Stockfish 19',
      profileId: 'terminal-position',
    );
  }

  double? _secondBestExpectedPoints(EngineEvaluation before, bool isWhite) {
    EngineVariation? secondLine;
    for (final line in before.alternativeLines) {
      if (line.rank == 2) {
        secondLine = line;
        break;
      }
    }
    if (secondLine == null) return null;
    return _expectedPointsForScore(
      secondLine.whiteCentipawns,
      isWhite,
      isTerminalMate: false,
    );
  }

  double _expectedPointsForScore(
    int whiteCentipawns,
    bool forWhite, {
    required bool isTerminalMate,
  }) =>
      _expectedPointsEstimator
          .estimate(
            whiteCentipawns: whiteCentipawns,
            forWhite: forWhite,
            playerElo: null,
            opponentElo: null,
            timeControl: null,
            ply: 0,
            isTerminalMate: isTerminalMate,
          )
          .expectedPoints;

  bool _isMiss(
    ChessGame game,
    List<EngineEvaluation> evaluations,
    int moveIndex,
    bool moverIsWhite,
    double currentBestExpectedPoints,
    double playedExpectedPoints,
    double expectedPointsLost,
  ) {
    final opponent = !moverIsWhite;
    final opponentBefore = _expectedPoints(
      evaluations[moveIndex - 1],
      game,
      opponent,
      moveIndex - 1,
    );
    final opponentAfter = _expectedPoints(
      evaluations[moveIndex],
      game,
      opponent,
      moveIndex,
    );
    return SpecialMoveDetector.isMiss(
      isEngineTopMove: false,
      previousOpponentExpectedPointsLost:
          opponentBefore.expectedPoints - opponentAfter.expectedPoints,
      expectedPointsBefore: currentBestExpectedPoints,
      expectedPointsAfter: playedExpectedPoints,
      expectedPointsLost: expectedPointsLost,
    );
  }

  bool _isForcingCandidate(ChessMove move) =>
      move.san.contains('x') ||
      move.san.contains('+') ||
      move.san.contains('#') ||
      move.san.contains('=');

  bool _isConfirmedSacrifice(ChessMove move, EngineEvaluation reply) {
    if (reply.variation.length < 2) return false;
    try {
      final materialBefore = _materialBalance(move.fenBefore, move.isWhite);
      Position position = Chess.fromSetup(Setup.parseFen(move.fenAfter));
      for (final uci in reply.variation.take(2)) {
        final engineMove = Move.parse(uci);
        if (engineMove == null || !position.isLegal(engineMove)) return false;
        position = position.makeSan(engineMove).$1;
      }
      final materialAfter = _materialBalance(position.fen, move.isWhite);
      return materialBefore - materialAfter >= 300;
    } on FormatException {
      return false;
    } on StateError {
      return false;
    }
  }

  int _materialBalance(String fen, bool forWhite) {
    const pieceValues = {'p': 100, 'n': 320, 'b': 330, 'r': 500, 'q': 900};
    var balance = 0;
    for (final piece in fen.split(RegExp(r'\s+')).first.split('')) {
      if (int.tryParse(piece) != null || piece == '/') continue;
      final value = pieceValues[piece.toLowerCase()] ?? 0;
      final isWhite = piece == piece.toUpperCase();
      balance += isWhite == forWhite ? value : -value;
    }
    return balance;
  }

  List<String> _toSanLine(String fen, List<String> uciMoves) {
    if (uciMoves.isEmpty) return const [];
    try {
      Position position = Chess.fromSetup(Setup.parseFen(fen));
      final sanMoves = <String>[];
      for (final uci in uciMoves) {
        final move = Move.parse(uci);
        if (move == null) break;
        final result = position.makeSan(move);
        sanMoves.add(result.$2);
        position = result.$1;
      }
      return sanMoves;
    } on FormatException {
      return const [];
    } on StateError {
      return const [];
    }
  }
}
