import 'chess_game.dart';

enum MoveQuality {
  best('بهترین', 'best', 'Best'),
  excellent('عالی', 'excellent', 'Excellent'),
  good('خوب', 'good', 'Good'),
  inaccuracy('بی‌دقتی', 'inaccuracy', 'Inaccuracy'),
  mistake('اشتباه', 'mistake', 'Mistake'),
  blunder('اشتباه فاحش', 'blunder', 'Blunder');

  const MoveQuality(this.persianLabel, this.assetName, this.englishLabel);

  final String persianLabel;
  final String assetName;
  final String englishLabel;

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
  final bool isTerminalMate;

  String get display {
    if (isTerminalMate) {
      return whiteCentipawns > 0 ? 'مات به نفع سفید' : 'مات به نفع سیاه';
    }
    if (isMate) {
      final signedMoves = rawScore;
      final side = signedMoves >= 0 ? '+' : '-';
      return 'M$side${signedMoves.abs()}';
    }
    final pawns = whiteCentipawns / 100;
    return '${pawns >= 0 ? '+' : ''}${pawns.toStringAsFixed(2)}';
  }
}

class MoveAnalysis {
  const MoveAnalysis({
    required this.move,
    required this.quality,
    required this.centipawnLoss,
    required this.bestMove,
    required this.before,
    required this.after,
    required this.accuracyEstimate,
  });

  final ChessMove move;
  final MoveQuality quality;
  final int centipawnLoss;
  final String? bestMove;
  final EngineEvaluation before;
  final EngineEvaluation after;
  final int accuracyEstimate;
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

  List<MoveAnalysis> get whiteMoves => moveAnalyses.where((m) => m.move.isWhite).toList();
  List<MoveAnalysis> get blackMoves => moveAnalyses.where((m) => !m.move.isWhite).toList();

  int get whiteAccuracy => _averageAccuracy(whiteMoves);
  int get blackAccuracy => _averageAccuracy(blackMoves);

  int get blunders => moveAnalyses.where((m) => m.quality == MoveQuality.blunder).length;
  int get mistakes => moveAnalyses.where((m) => m.quality == MoveQuality.mistake).length;
  int get inaccuracies => moveAnalyses.where((m) => m.quality == MoveQuality.inaccuracy).length;

  static int _averageAccuracy(List<MoveAnalysis> moves) {
    if (moves.isEmpty) return 0;
    return (moves.fold<int>(0, (sum, move) => sum + move.accuracyEstimate) / moves.length).round();
  }
}
