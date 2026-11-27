import 'dart:math' as math;
import 'dart:developer' as developer;

import 'package:dartchess/dartchess.dart';

import '../models/chess_game.dart';
import '../models/game_analysis.dart';
import 'stockfish_service.dart';

class GameAnalyzer {
  StockfishService? _engine;
  bool _cancelled = false;

  void cancel() {
    _cancelled = true;
    _engine?.cancelCurrentSearch();
  }

  Future<AnalysisReport> analyze(
    ChessGame game, {
    required int moveTimeMs,
    int multiPv = 1,
    void Function(int completed, int total)? onProgress,
  }) async {
    final stopwatch = Stopwatch()..start();
    _cancelled = false;
    final engine = StockfishService();
    _engine = engine;
    final evaluations = <EngineEvaluation>[];

    try {
      await engine.start(multiPv: multiPv);
      final total = game.positions.length;
      for (var index = 0; index < total; index++) {
        if (_cancelled) throw const AnalysisCancelledException();
        final evaluation = await engine.analyseFen(
          game.positions[index],
          moveTimeMs: moveTimeMs,
        );
        evaluations.add(evaluation);
        onProgress?.call(index + 1, total);
      }

      final moveAnalyses = <MoveAnalysis>[];
      for (var index = 0; index < game.moves.length; index++) {
        final move = game.moves[index];
        final before = evaluations[index];
        final after = evaluations[index + 1];
        final rawLoss =
            move.isWhite
                ? before.whiteCentipawns - after.whiteCentipawns
                : after.whiteCentipawns - before.whiteCentipawns;
        final loss = math.max(0, rawLoss).toInt();
        final isBest = before.bestMove?.toLowerCase() == move.uci.toLowerCase();
        final quality = _quality(loss, isBest);
        final estimate =
            (100 * math.exp(-loss / 360)).round().clamp(0, 100).toInt();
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

  MoveQuality _quality(int loss, bool isBest) {
    if (isBest) return MoveQuality.best;
    if (loss <= 8) return MoveQuality.excellent;
    if (loss <= 25) return MoveQuality.good;
    if (loss <= 60) return MoveQuality.inaccuracy;
    if (loss <= 120) return MoveQuality.mistake;
    return MoveQuality.blunder;
  }
}
