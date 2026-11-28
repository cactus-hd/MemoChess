import 'dart:math' as math;

class LichessAccuracy {
  const LichessAccuracy._();

  static const _logisticFactor = 0.00368208;
  static const _maxWeight = 12.0;
  static const _minWeight = 0.5;

  static double winPercentFromWhiteCp(int whiteCentipawns) {
    final cp = whiteCentipawns.clamp(-1000, 1000).toDouble();
    return 100 / (1 + math.exp(-_logisticFactor * cp));
  }

  static double moveAccuracy(double beforeWinPercent, double afterWinPercent) {
    if (!beforeWinPercent.isFinite || !afterWinPercent.isFinite) return 0;
    final loss = beforeWinPercent - afterWinPercent;
    if (loss <= 0) return 100;
    final raw =
        103.1668100711649 * math.exp(-0.04354415386753951 * loss) -
        3.166924740191411;
    return (raw + 1).clamp(0.0, 100.0).toDouble();
  }

  static int windowSizeForPlyCount(int plyCount) =>
      (plyCount ~/ 10).clamp(2, 8).toInt();

  static double? gameAccuracy({
    required List<double?> whiteWinPercents,
    required List<bool> moverIsWhite,
    required bool forWhite,
  }) {
    final plyCount = math.min(moverIsWhite.length, whiteWinPercents.length - 1);
    if (plyCount <= 0) return null;

    final windowSize = windowSizeForPlyCount(plyCount);
    final availableWindowSize = math.min(windowSize, whiteWinPercents.length);
    final repeatedWindowCount = math.max(0, availableWindowSize - 2);
    final positions = whiteWinPercents
        .take(plyCount + 1)
        .toList(growable: false);
    final windows = <List<double?>>[
      for (var i = 0; i < repeatedWindowCount; i++)
        positions.take(windowSize).toList(growable: false),
      for (var start = 0; start + windowSize <= positions.length; start++)
        positions.sublist(start, start + windowSize),
    ];

    final weights = windows.map(_volatilityWeight).toList(growable: false);
    if (weights.length != plyCount) {
      throw StateError(
        'Expected $plyCount volatility weights, got ${weights.length}.',
      );
    }

    var weightedAccuracySum = 0.0;
    var totalWeight = 0.0;
    var reciprocalAccuracySum = 0.0;
    var validMoveCount = 0;

    for (var i = 0; i < plyCount; i++) {
      if (moverIsWhite[i] != forWhite || weights[i] == null) continue;
      final beforeWhite = whiteWinPercents[i];
      final afterWhite = whiteWinPercents[i + 1];
      if (beforeWhite == null ||
          afterWhite == null ||
          !beforeWhite.isFinite ||
          !afterWhite.isFinite) {
        continue;
      }

      final before = forWhite ? beforeWhite : 100 - beforeWhite;
      final after = forWhite ? afterWhite : 100 - afterWhite;
      final accuracy = moveAccuracy(before, after);
      final weight = weights[i]!;
      weightedAccuracySum += accuracy * weight;
      totalWeight += weight;
      reciprocalAccuracySum += 1 / math.max(1, accuracy);
      validMoveCount++;
    }

    if (validMoveCount == 0 || totalWeight == 0) return null;
    final weightedMean = weightedAccuracySum / totalWeight;
    final harmonicMean = validMoveCount / reciprocalAccuracySum;
    return ((weightedMean + harmonicMean) / 2).clamp(0.0, 100.0).toDouble();
  }

  static double? _volatilityWeight(List<double?> window) {
    if (window.any((value) => value == null || !value.isFinite)) return null;
    final values = window.cast<double>();
    if (values.isEmpty) return null;
    final mean = values.reduce((sum, value) => sum + value) / values.length;
    final populationVariance =
        values
            .map((value) => math.pow(value - mean, 2))
            .reduce((sum, value) => sum + value) /
        values.length;
    final deviation = math.sqrt(populationVariance);
    return deviation.clamp(_minWeight, _maxWeight).toDouble();
  }
}
