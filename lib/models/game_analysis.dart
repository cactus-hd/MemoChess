import 'dart:math' as math;

import 'chess_game.dart';
import 'lichess_accuracy.dart';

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
    this.isTerminalDraw = false,
    this.nodes = 0,
    this.engineVersion = 'Stockfish 19',
    this.profileId = 'stockfish-mobile-default',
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
  final bool isTerminalDraw;
  final int nodes;
  final String engineVersion;
  final String profileId;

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

  double winPercent(bool forWhite) {
    final whitePercent = LichessAccuracy.winPercentFromWhiteCp(
      normalizedCentipawns,
    );
    return forWhite ? whitePercent : 100 - whitePercent;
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
    this.nodes = 0,
  });

  final int rank;
  final int whiteCentipawns;
  final int rawScore;
  final bool isMate;
  final String? bestMove;
  final List<String> moves;
  final int depth;
  final int nodes;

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
    this.expectedPointsBefore,
    this.expectedPointsAfter,
    this.expectedPointsLost,
    this.expectedPointsModelId,
    this.expectedPointsIsRatingAware = false,
    this.expectedPointsIsFallback = true,
    this.lichessWinPercentBefore,
    this.lichessWinPercentAfter,
    this.isEngineTopMove = false,
    this.isBookMove = false,
    this.bookSource,
    this.specialReason,
    this.classificationConfigVersion = 'chessmemo-v2-heuristics-1',
    this.specialHeuristicsVersion = 'special-move-heuristics-1',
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
  final double? expectedPointsBefore;
  final double? expectedPointsAfter;
  final double? expectedPointsLost;
  final String? expectedPointsModelId;
  final bool expectedPointsIsRatingAware;
  final bool expectedPointsIsFallback;
  final double? lichessWinPercentBefore;
  final double? lichessWinPercentAfter;
  final bool isEngineTopMove;
  final bool isBookMove;
  final String? bookSource;
  final String? specialReason;
  final String classificationConfigVersion;
  final String specialHeuristicsVersion;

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

  int get whiteAccuracy => _gameAccuracy(forWhite: true);
  int get blackAccuracy => _gameAccuracy(forWhite: false);

  String get expectedPointsModelId {
    for (final move in moveAnalyses) {
      final modelId = move.expectedPointsModelId;
      if (modelId != null) return modelId;
    }
    return 'lichess-win-percent-proxy-v1';
  }

  bool get expectedPointsIsRatingAware =>
      moveAnalyses.any((move) => move.expectedPointsIsRatingAware);
  bool get usesExpectedPointsFallback =>
      moveAnalyses.any((move) => move.expectedPointsIsFallback);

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

  int _gameAccuracy({required bool forWhite}) {
    final winPercents = evaluations
        .map<double?>((evaluation) => evaluation.winPercent(true))
        .toList(growable: false);
    final accuracy = LichessAccuracy.gameAccuracy(
      whiteWinPercents: winPercents,
      moverIsWhite: game.moves.map((move) => move.isWhite).toList(),
      forWhite: forWhite,
    );
    return (accuracy ?? 0).round().clamp(0, 100).toInt();
  }
}
