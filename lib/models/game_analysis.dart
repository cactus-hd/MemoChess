import 'dart:math' as math;

import 'chess_game.dart';

enum MoveQuality {
  book('Book', 'book'),
  brilliant('Brilliant', 'brilliant'),
  great('Great', 'great'),
  best('Best', 'best'),
  excellent('Excellent', 'excellent'),
  good('Good', 'good'),
  inaccuracy('Inaccuracy', 'inaccuracy'),
  mistake('Mistake', 'mistake'),
  miss('Miss', 'miss'),
  blunder('Blunder', 'blunder');

  const MoveQuality(this.englishLabel, this.assetName);

  final String englishLabel;
  final String assetName;

  String get assetPath => 'assets/move_ratings/$assetName.png';

  static MoveQuality fromWinChanceShift({
    required bool hasBetterMove,
    required bool isBestMove,
    bool isBookMove = false,
    bool isBrilliantMove = false,
    bool isGreatMove = false,
    bool isMiss = false,
    required double before,
    required double after,
  }) {
    final shift = before - after;
    if (!shift.isFinite) return MoveQuality.good;
    final loss = math.max(0, shift);

    if (!hasBetterMove) return MoveQuality.good;
    if (isBookMove && loss < 0.02) return MoveQuality.book;
    if (isBrilliantMove && isBestMove && loss < 0.02) {
      return MoveQuality.brilliant;
    }
    if (isGreatMove && isBestMove && loss < 0.02) return MoveQuality.great;
    if (isMiss && !isBestMove && before >= 0.85 && after < 0.5) {
      return MoveQuality.miss;
    }

    if (loss >= 0.3) return MoveQuality.blunder;
    if (loss >= 0.2) return MoveQuality.mistake;
    if (loss >= 0.1) return MoveQuality.inaccuracy;
    if (isBestMove && loss < 0.1) return MoveQuality.best;
    if (loss < 0.02) return MoveQuality.excellent;
    return MoveQuality.good;
  }
}

class EngineEvaluation {
  const EngineEvaluation({
    required this.whiteCentipawns,
    required this.rawScore,
    required this.isMate,
    required this.bestMove,
    required this.variation,
    required this.depth,
    this.alternativeLines = const [],
    this.isTerminalMate = false,
  });

  /// Centipawn score from White's point of view. Mate scores are mapped to a
  /// large signed value so the evaluation graph can render them consistently.
  final int whiteCentipawns;
  final int rawScore;
  final bool isMate;
  final String? bestMove;
  final List<String> variation;
  final int depth;
  final List<EngineVariation> alternativeLines;
  final bool isTerminalMate;

  int get normalizedCentipawns {
    if (isMate) return rawScore.sign.toInt() * 1000;
    return whiteCentipawns.clamp(-1000, 1000).toInt();
  }

  String get display {
    if (isTerminalMate) {
      return whiteCentipawns > 0
          ? 'White wins by checkmate'
          : 'Black wins by checkmate';
    }
    if (isMate) {
      final signedMoves = rawScore;
      final side = signedMoves >= 0 ? '+' : '-';
      return 'M$side${signedMoves.abs()}';
    }
    final pawns = whiteCentipawns / 100;
    return '${pawns >= 0 ? '+' : ''}${pawns.toStringAsFixed(2)}';
  }

  double winningChances(bool forWhite) {
    return _winningChances(whiteCentipawns, rawScore, isMate, forWhite);
  }
}

class EngineVariation {
  const EngineVariation({
    required this.rank,
    required this.whiteCentipawns,
    required this.rawScore,
    required this.isMate,
    required this.bestMove,
    required this.moves,
    required this.depth,
  });

  final int rank;
  final int whiteCentipawns;
  final int rawScore;
  final bool isMate;
  final String? bestMove;
  final List<String> moves;
  final int depth;

  String get display {
    if (isMate) {
      final sign = rawScore >= 0 ? '+' : '-';
      return 'M$sign${rawScore.abs()}';
    }
    final pawns = whiteCentipawns / 100;
    return '${pawns >= 0 ? '+' : ''}${pawns.toStringAsFixed(2)}';
  }

  double winningChances(bool forWhite) {
    return _winningChances(whiteCentipawns, rawScore, isMate, forWhite);
  }
}

double _winningChances(
  int whiteCentipawns,
  int rawScore,
  bool isMate,
  bool forWhite,
) {
  // Forced mates map to the same decisive score in Lichess's win model.
  final score =
      isMate
          ? 1000 * (rawScore >= 0 ? 1 : -1)
          : whiteCentipawns.clamp(-1000, 1000);
  final whiteChances = 2 / (1 + math.exp(-0.00368208 * score)) - 1;
  return forWhite ? whiteChances : -whiteChances;
}

class MoveAnalysis {
  const MoveAnalysis({
    required this.move,
    required this.quality,
    required this.centipawnLoss,
    required this.bestMove,
    required this.bestMoveSan,
    required this.bestLineSan,
    required this.before,
    required this.after,
    required this.accuracyEstimate,
  });

  final ChessMove move;
  final MoveQuality quality;
  final int centipawnLoss;
  final String? bestMove;
  final String? bestMoveSan;
  final List<String> bestLineSan;
  final EngineEvaluation before;
  final EngineEvaluation after;
  final int accuracyEstimate;

  int get evaluationForMover =>
      move.isWhite ? after.whiteCentipawns : -after.whiteCentipawns;

  static int estimateAccuracyFromWinChanceLoss(double loss) {
    if (!loss.isFinite) return 0;
    final percentagePointLoss = loss.clamp(0.0, 2.0) * 50;
    final estimate =
        103.1668100711649 *
            math.exp(-0.04354415386753951 * percentagePointLoss) -
        3.166924740191411 +
        1;
    return estimate.round().clamp(0, 100).toInt();
  }

  double get winningChancesBefore => before.winningChances(move.isWhite);
  double get winningChancesAfter => after.winningChances(move.isWhite);
  double get winningChancesLoss =>
      math.max(0, winningChancesBefore - winningChancesAfter);
}

class AnalysisReport {
  const AnalysisReport({
    required this.game,
    required this.evaluations,
    required this.moveAnalyses,
    required this.analysisTime,
  });

  final ChessGame game;
  final List<EngineEvaluation> evaluations;
  final List<MoveAnalysis> moveAnalyses;
  final Duration analysisTime;

  List<MoveAnalysis> get whiteMoves =>
      moveAnalyses.where((m) => m.move.isWhite).toList();
  List<MoveAnalysis> get blackMoves =>
      moveAnalyses.where((m) => !m.move.isWhite).toList();

  int get whiteAccuracy => _averageAccuracy(whiteMoves);
  int get blackAccuracy => _averageAccuracy(blackMoves);

  int get bookMoves =>
      moveAnalyses.where((m) => m.quality == MoveQuality.book).length;
  int get brilliantMoves =>
      moveAnalyses.where((m) => m.quality == MoveQuality.brilliant).length;
  int get greatMoves =>
      moveAnalyses.where((m) => m.quality == MoveQuality.great).length;
  int get blunders =>
      moveAnalyses.where((m) => m.quality == MoveQuality.blunder).length;
  int get misses =>
      moveAnalyses.where((m) => m.quality == MoveQuality.miss).length;
  int get mistakes =>
      moveAnalyses.where((m) => m.quality == MoveQuality.mistake).length;
  int get inaccuracies =>
      moveAnalyses.where((m) => m.quality == MoveQuality.inaccuracy).length;

  static int _averageAccuracy(List<MoveAnalysis> moves) {
    if (moves.isEmpty) return 0;
    return (moves.fold<int>(0, (sum, move) => sum + move.accuracyEstimate) /
            moves.length)
        .round();
  }
}
