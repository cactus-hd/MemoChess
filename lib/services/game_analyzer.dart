import 'dart:math' as math;
import 'dart:developer' as developer;

import 'package:dartchess/dartchess.dart';

import '../models/chess_game.dart';
import '../models/game_analysis.dart';
import 'opening_book.dart';
import 'stockfish_service.dart';

class GameAnalyzer {
  static const _standardStartFen =
      'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';
  static String get analysisProfileDescription =>
      StockfishService.profileDescription;
  static int get analysisNodeBudget => StockfishService.analysisNodeBudget;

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
                  onProgress:
                      (depth, nodes) =>
                          onProgress?.call(index, total, nodes, depth),
                );
        evaluations.add(evaluation);
        onProgress?.call(index + 1, total, 0, 0);
      }

      final moveAnalyses = <MoveAnalysis>[];
      final sans = game.moves.map((move) => move.san).toList(growable: false);
      const openingBook = OpeningBook();
      for (var index = 0; index < game.moves.length; index++) {
        final move = game.moves[index];
        final before = evaluations[index];
        final after = evaluations[index + 1];
        final rawLoss =
            move.isWhite
                ? before.normalizedCentipawns - after.normalizedCentipawns
                : after.normalizedCentipawns - before.normalizedCentipawns;
        final loss = math.max(0, rawLoss).toInt();
        final bestMove = before.bestMove;
        final isBest =
            bestMove != null &&
            bestMove.toLowerCase() == move.uci.toLowerCase();
        final winningChancesBefore = before.winningChances(move.isWhite);
        final winningChancesAfter = after.winningChances(move.isWhite);
        final winningChancesLoss = math
            .max(0.0, winningChancesBefore - winningChancesAfter)
            .clamp(0.0, 2.0);
        final isBookMove =
            game.initialFen == _standardStartFen &&
            winningChancesLoss < 0.02 &&
            openingBook.isBookMove(sans, index);
        final isBrilliantMove =
            isBest &&
            winningChancesLoss < 0.02 &&
            _isConfirmedSacrifice(move, after);
        final isGreatMove =
            isBest &&
            winningChancesLoss < 0.02 &&
            _isGreatMove(before, move.isWhite);
        final isMiss =
            winningChancesBefore >= 0.85 && winningChancesAfter < 0.5;
        final quality = MoveQuality.fromWinChanceShift(
          hasBetterMove: bestMove != null,
          isBestMove: isBest,
          isBookMove: isBookMove,
          isBrilliantMove: isBrilliantMove,
          isGreatMove: isGreatMove,
          isMiss: isMiss,
          before: winningChancesBefore,
          after: winningChancesAfter,
        );
        final estimate = MoveAnalysis.estimateAccuracyFromWinChanceLoss(
          winningChancesLoss,
        );
        final bestMoveLine = _toSanLine(
          game.positions[index],
          before.bestMove == null ? const [] : [before.bestMove!],
        );
        final bestLine = _toSanLine(game.positions[index], before.variation);

        moveAnalyses.add(
          MoveAnalysis(
            move: move,
            quality: quality,
            centipawnLoss: loss,
            bestMove: before.bestMove,
            bestMoveSan: bestMoveLine.isEmpty ? null : bestMoveLine.first,
            bestLineSan: bestLine,
            before: before,
            after: after,
            accuracyEstimate: estimate,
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
    );
  }

  bool _isGreatMove(EngineEvaluation before, bool isWhite) {
    final beforeChances = before.winningChances(isWhite);
    if (beforeChances > 0.15) return false;
    EngineVariation? bestLine;
    for (final line in before.alternativeLines) {
      if (line.rank == 1) bestLine = line;
      if (line.rank == 2) {
        final bestChances = bestLine?.winningChances(isWhite) ?? beforeChances;
        final secondBestChances = line.winningChances(isWhite);
        return bestChances >= -0.12 &&
            secondBestChances <= -0.3 &&
            bestChances - secondBestChances >= 0.2;
      }
    }
    return false;
  }

  bool _isConfirmedSacrifice(ChessMove move, EngineEvaluation reply) {
    if (reply.variation.isEmpty) return false;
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
