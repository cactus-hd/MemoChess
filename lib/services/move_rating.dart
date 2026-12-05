import '../models/game_analysis.dart';
import '../models/lichess_accuracy.dart';

class ExpectedPointsResult {
  const ExpectedPointsResult({
    required this.expectedPoints,
    required this.modelId,
    required this.isRatingAware,
    required this.isFallback,
    this.winProbability,
    this.drawProbability,
    this.lossProbability,
  });

  final double expectedPoints;
  final String modelId;
  final bool isRatingAware;
  final bool isFallback;
  final double? winProbability;
  final double? drawProbability;
  final double? lossProbability;
}

abstract interface class ExpectedPointsEstimator {
  ExpectedPointsResult estimate({
    required int whiteCentipawns,
    required bool forWhite,
    required int? playerElo,
    required int? opponentElo,
    required String? timeControl,
    required int ply,
    bool isTerminalMate = false,
    bool isTerminalDraw = false,
  });
}

class LichessExpectedScoreProxy implements ExpectedPointsEstimator {
  const LichessExpectedScoreProxy();

  static const modelId = 'lichess-win-percent-proxy-v1';

  @override
  ExpectedPointsResult estimate({
    required int whiteCentipawns,
    required bool forWhite,
    required int? playerElo,
    required int? opponentElo,
    required String? timeControl,
    required int ply,
    bool isTerminalMate = false,
    bool isTerminalDraw = false,
  }) {
    if (isTerminalMate) {
      final whiteWon = whiteCentipawns > 0;
      return ExpectedPointsResult(
        expectedPoints: whiteWon == forWhite ? 1 : 0,
        modelId: modelId,
        isRatingAware: false,
        isFallback: true,
      );
    }
    if (isTerminalDraw) {
      return const ExpectedPointsResult(
        expectedPoints: 0.5,
        modelId: modelId,
        isRatingAware: false,
        isFallback: true,
      );
    }
    final whiteWinPercent = LichessAccuracy.winPercentFromWhiteCp(
      whiteCentipawns,
    );
    final playerWinPercent = forWhite ? whiteWinPercent : 100 - whiteWinPercent;
    return ExpectedPointsResult(
      expectedPoints: (playerWinPercent / 100).clamp(0.0, 1.0).toDouble(),
      modelId: modelId,
      isRatingAware: false,
      isFallback: true,
    );
  }
}

class ChessComV2MoveClassifier {
  const ChessComV2MoveClassifier._();

  static const configVersion = 'chessmemo-v2-heuristics-1';
  static const bestEpsilon = 0.0001;
  static const excellentUpperBound = 0.02;
  static const goodUpperBound = 0.05;
  static const inaccuracyUpperBound = 0.10;
  static const mistakeUpperBound = 0.20;

  static MoveQuality classifyBase(double expectedPointsLost) {
    if (!expectedPointsLost.isFinite) return MoveQuality.good;
    final loss = expectedPointsLost.clamp(0.0, 1.0);
    if (loss <= bestEpsilon) return MoveQuality.best;
    if (loss < excellentUpperBound) return MoveQuality.excellent;
    if (loss < goodUpperBound) return MoveQuality.good;
    if (loss < inaccuracyUpperBound) return MoveQuality.inaccuracy;
    if (loss < mistakeUpperBound) return MoveQuality.mistake;
    return MoveQuality.blunder;
  }

  static bool isNearBest(double expectedPointsLost) =>
      expectedPointsLost.isFinite && expectedPointsLost <= excellentUpperBound;

  static bool isNearClassificationBoundary(double expectedPointsLost) {
    if (!expectedPointsLost.isFinite) return false;
    const boundaries = [
      excellentUpperBound,
      goodUpperBound,
      inaccuracyUpperBound,
      mistakeUpperBound,
    ];
    return boundaries.any(
      (boundary) => (expectedPointsLost - boundary).abs() <= 0.012,
    );
  }
}

class SpecialMoveDetector {
  const SpecialMoveDetector._();

  static const configVersion = 'special-move-heuristics-1';
  static const brilliantMaxLoss = 0.01;
  static const brilliantMinAfter = 0.45;
  static const brilliantMaxBefore = 0.70;
  static const greatMinBest = 0.52;
  static const greatMaxAlternative = 0.44;
  static const greatMinCandidateGap = 0.08;
  static const missMinOpportunity = 0.70;
  static const missMaxPlayedPosition = 0.55;
  static const missMinMoveLoss = 0.10;
  static const missMinPriorOpponentLoss = 0.06;

  static bool isBrilliant({
    required double expectedPointsLost,
    required bool isEngineTopMove,
    required bool isConfirmedSacrifice,
    required double expectedPointsBefore,
    required double expectedPointsAfter,
  }) =>
      ChessComV2MoveClassifier.isNearBest(expectedPointsLost) &&
      (isEngineTopMove || expectedPointsLost <= brilliantMaxLoss) &&
      isConfirmedSacrifice &&
      expectedPointsBefore <= brilliantMaxBefore &&
      expectedPointsAfter >= brilliantMinAfter;

  static bool isGreat({
    required double expectedPointsLost,
    required double bestCandidateExpectedPoints,
    required double? alternativeExpectedPoints,
  }) =>
      ChessComV2MoveClassifier.isNearBest(expectedPointsLost) &&
      alternativeExpectedPoints != null &&
      bestCandidateExpectedPoints <= brilliantMaxBefore &&
      bestCandidateExpectedPoints >= greatMinBest &&
      alternativeExpectedPoints <= greatMaxAlternative &&
      bestCandidateExpectedPoints - alternativeExpectedPoints >=
          greatMinCandidateGap;

  static bool isMiss({
    required bool isEngineTopMove,
    required double previousOpponentExpectedPointsLost,
    required double expectedPointsBefore,
    required double expectedPointsAfter,
    required double expectedPointsLost,
  }) =>
      !isEngineTopMove &&
      previousOpponentExpectedPointsLost >= missMinPriorOpponentLoss &&
      expectedPointsBefore >= missMinOpportunity &&
      expectedPointsAfter < missMaxPlayedPosition &&
      expectedPointsLost >= missMinMoveLoss;
}

class MateMoveClassifier {
  const MateMoveClassifier._();

  static MoveQuality mateCreated(double moverScoreBefore) {
    if (moverScoreBefore < -999) return MoveQuality.inaccuracy;
    if (moverScoreBefore < -700) return MoveQuality.mistake;
    return MoveQuality.blunder;
  }

  static MoveQuality mateLost(double moverScoreAfter) {
    if (moverScoreAfter > 999) return MoveQuality.inaccuracy;
    if (moverScoreAfter > 700) return MoveQuality.mistake;
    return MoveQuality.blunder;
  }

  static MoveQuality? classifyTransition({
    required EngineEvaluation before,
    required EngineEvaluation after,
    required bool moverIsWhite,
  }) {
    final beforeHasMoverMate = _hasForcedMateFor(before, moverIsWhite);
    final afterHasMoverMate = _hasForcedMateFor(after, moverIsWhite);
    final beforeHasOpponentMate = _hasForcedMateFor(before, !moverIsWhite);
    final afterHasOpponentMate = _hasForcedMateFor(after, !moverIsWhite);

    if (afterHasOpponentMate && !beforeHasOpponentMate) {
      return mateCreated(_scoreForMover(before, moverIsWhite));
    }
    if (beforeHasMoverMate && !afterHasMoverMate) {
      return mateLost(_scoreForMover(after, moverIsWhite));
    }
    return null;
  }

  static bool _hasForcedMateFor(EngineEvaluation evaluation, bool forWhite) =>
      evaluation.isMate &&
      evaluation.rawScore != 0 &&
      (evaluation.rawScore > 0) == forWhite;

  static double _scoreForMover(EngineEvaluation evaluation, bool moverIsWhite) {
    if (evaluation.isMate) {
      return _hasForcedMateFor(evaluation, moverIsWhite) ? 1000 : -1000;
    }
    return moverIsWhite
        ? evaluation.whiteCentipawns.toDouble()
        : -evaluation.whiteCentipawns.toDouble();
  }
}
