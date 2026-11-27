import '../models/chess_game.dart';
import '../models/coach.dart';
import '../models/game_analysis.dart';

class CoachCommentary {
  const CoachCommentary();

  String headline(Coach coach) {
    switch (coach.id) {
      case 'bob':
        return "Let's get into the game!";
      case 'khook':
        return 'A relaxed look at the position';
      case 'peanut':
        return 'Engine report';
      default:
        return "Let's review this together";
    }
  }

  String welcome(Coach coach, ChessGame game) {
    switch (coach.id) {
      case 'bob':
        return "What a game! We'll find the big moments, strong ideas, and missed chances together.";
      case 'khook':
        return "Take a breath. No blame here—let's just see where a different move could have helped.";
      case 'peanut':
        return 'Every position was evaluated by Stockfish. Move quality is based on the change in evaluation.';
      default:
        return "We'll turn this game into a few practical lessons, starting with the positions worth revisiting.";
    }
  }

  String feedback(Coach coach, MoveAnalysis analysis) {
    final move = analysis.move;
    final moveName =
        '${move.moveNumber}${move.isWhite ? '.' : '...'} ${move.san}';
    final best = _squareArrow(analysis.bestMove);
    final loss = analysis.centipawnLoss;

    switch (coach.id) {
      case 'bob':
        return switch (analysis.quality) {
          MoveQuality.best =>
            'Brilliant! $moveName was the engine\'s top choice. Keep that momentum going!',
          MoveQuality.excellent =>
            'Great find! $moveName was close to the best line, just $loss cp away.',
          MoveQuality.good =>
            'Solid move. There was an even stronger continuation: $best.',
          MoveQuality.inaccuracy =>
            'A small slip here. Compare your move with $best and see how the position changes.',
          MoveQuality.mistake =>
            'This gave your opponent a real chance. Turn it into a puzzle and try again.',
          MoveQuality.blunder =>
            'The game swung here. Scan for your opponent\'s threats before moving. Best was $best.',
        };
      case 'khook':
        return switch (analysis.quality) {
          MoveQuality.best =>
            'Clean move! $moveName was Stockfish\'s first choice. Duck-approved.',
          MoveQuality.excellent =>
            'Nicely played. There was only a small $loss cp gap to the top move.',
          MoveQuality.good =>
            'Totally playable, though $best was a little smoother.',
          MoveQuality.inaccuracy =>
            'We rushed this one a bit. Check which of your pieces is under attack.',
          MoveQuality.mistake =>
            'Things got tricky here. Compare your move with the engine idea: $best.',
          MoveQuality.blunder =>
            'A big chance slipped by. Take another look at the opponent\'s threat.',
        };
      case 'peanut':
        return switch (analysis.quality) {
          MoveQuality.best =>
            '$moveName matches the engine\'s top move. Evaluation loss: $loss cp.',
          MoveQuality.excellent =>
            '$moveName is highly accurate, with a $loss cp difference from the top line.',
          MoveQuality.good =>
            'Playable, but $best was the strongest continuation. Evaluation loss: $loss cp.',
          MoveQuality.inaccuracy =>
            'Inaccuracy: approximately $loss cp lost. Review the engine line from this position.',
          MoveQuality.mistake =>
            'Mistake: approximately $loss cp lost. The engine starts with $best.',
          MoveQuality.blunder =>
            'Blunder: approximately $loss cp lost. Prioritize this position for review.',
        };
      default:
        return switch (analysis.quality) {
          MoveQuality.best =>
            'Excellent choice—the engine found the same move. Remember this pattern.',
          MoveQuality.excellent =>
            'A very strong move. The evaluation barely changed.',
          MoveQuality.good =>
            'A reasonable choice. The alternative $best is worth exploring.',
          MoveQuality.inaccuracy =>
            'A little accuracy was lost. Compare the resulting positions after $best.',
          MoveQuality.mistake =>
            'This gave your opponent an opportunity. Try solving the position again.',
          MoveQuality.blunder =>
            'This is a valuable lesson. Check for immediate threats before you move.',
        };
    }
  }

  String summary(Coach coach, AnalysisReport report) {
    final moves = report.moveAnalyses;
    final critical =
        moves
            .where(
              (m) =>
                  m.quality == MoveQuality.blunder ||
                  m.quality == MoveQuality.mistake,
            )
            .length;
    if (moves.isEmpty) return welcome(coach, report.game);

    switch (coach.id) {
      case 'bob':
        return 'Game over! We found ${report.blunders} blunders and ${report.mistakes} mistakes. Each one is a chance to improve.';
      case 'khook':
        return '$critical key positions are worth another look. Start with one, and take it step by step.';
      case 'peanut':
        return 'Stockfish evaluated ${moves.length} half-moves. Estimated accuracy: White ${report.whiteAccuracy}% · Black ${report.blackAccuracy}%.';
      default:
        return 'Revisit ${report.blunders + report.mistakes} critical positions first, then work through the smaller inaccuracies.';
    }
  }

  String _squareArrow(String? uci) {
    if (uci == null || uci.length < 4) return 'the engine continuation';
    return '${uci.substring(0, 2)} → ${uci.substring(2, 4)}';
  }
}
