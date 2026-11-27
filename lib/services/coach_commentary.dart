import '../models/chess_game.dart';
import '../models/coach.dart';
import '../models/game_analysis.dart';

class CoachCommentary {
  const CoachCommentary();

  String headline(Coach coach) {
    return switch (coach.id) {
      'bob' => "Let's find the big moments!",
      'khook' => 'A calm look at the position',
      'peanut' => 'Position report',
      'gotham' => 'Time to calculate',
      'gugugulab' => 'Let’s explore the possibilities',
      'ms_wilson' => 'One position, one lesson',
      _ => "Let's review this together",
    };
  }

  String welcome(Coach coach, ChessGame game) {
    final moves = game.moves.length;
    return switch (coach.id) {
      'bob' =>
        'We have $moves moves to unpack. Let’s spot the turning points, celebrate the good ideas, and learn from the swings.',
      'khook' =>
        'No pressure and no blame. We’ll take this game one position at a time and find a practical next step.',
      'peanut' =>
        'Stockfish has evaluated ${game.positions.length} positions. Select a move to inspect its evaluation, best alternative, and principal line.',
      'gotham' =>
        '$moves moves, plenty of chances to calculate. We’ll focus on the moments where a forcing move changes everything.',
      'gugugulab' =>
        'Let’s rewind the interesting turns. Before peeking at the engine, see how many candidate moves you can find.',
      'ms_wilson' =>
        'We’ll review this game in three steps: identify the decision, compare the engine choice, and keep one lesson for next time.',
      _ =>
        'We’ll turn this game into a few practical lessons, starting with the positions worth revisiting.',
    };
  }

  String feedback(Coach coach, MoveAnalysis analysis) {
    final move = analysis.move.san;
    final recommendation = analysis.bestMoveSan;
    final observation = switch (analysis.quality) {
      MoveQuality.book =>
        '$move followed a recognized opening-book continuation.',
      MoveQuality.brilliant =>
        '$move was a sound sacrifice confirmed by the engine’s best line.',
      MoveQuality.great =>
        '$move was a standout choice in a critical position.',
      MoveQuality.best =>
        '$move matched the engine’s top choice and kept your position on track.',
      MoveQuality.excellent =>
        '$move was an excellent choice that kept the position steady.',
      MoveQuality.good when analysis.winningChancesLoss < 0.05 =>
        recommendation != null && recommendation != move
            ? '$move stayed close to the engine’s first choice, $recommendation; the difference was small.'
            : '$move kept the position steady with little change in your winning chances.',
      MoveQuality.good =>
        '$move was not the engine’s first choice, but your advantage remains winning.',
      MoveQuality.inaccuracy =>
        '$move let the position slip; this is a useful moment to look at again.',
      MoveQuality.mistake =>
        '$move gave your opponent a much better chance to turn the game.',
      MoveQuality.miss => '$move missed a chance to keep a winning position.',
      MoveQuality.blunder =>
        '$move changed the game sharply and gave away a major advantage.',
    };
    return '$observation ${_coachingPrompt(coach, analysis.quality, recommendation)}';
  }

  String bestMoveReason(Coach coach, MoveAnalysis analysis) {
    if (analysis.quality == MoveQuality.best) {
      return feedback(coach, analysis);
    }
    final recommendation = analysis.bestMoveSan;
    if (recommendation == null || recommendation == analysis.move.san) {
      return feedback(coach, analysis);
    }
    final observation =
        'The engine prefers $recommendation to ${analysis.move.san}; it keeps more of your position intact.';
    return '$observation ${_coachingPrompt(coach, analysis.quality, recommendation)}';
  }

  String summary(Coach coach, AnalysisReport report) {
    final moves = report.moveAnalyses;
    if (moves.isEmpty) return welcome(coach, report.game);

    final critical = report.blunders + report.mistakes;
    final white = report.whiteAccuracy;
    final black = report.blackAccuracy;
    return switch (coach.id) {
      'bob' =>
        'Game complete! White scored $white% accuracy and Black $black%. We found ${report.blunders} blunders and ${report.mistakes} mistakes—let’s turn those swings into your next breakthrough.',
      'khook' =>
        '$critical positions deserve a second look. White: $white% accuracy; Black: $black%. Pick one moment, breathe, and work out what changed.',
      'peanut' =>
        'Across ${moves.length} half-moves: White accuracy $white%, Black $black%; ${report.blunders} blunders, ${report.mistakes} mistakes, and ${report.inaccuracies} inaccuracies. Sort by the largest evaluation losses first.',
      'gotham' =>
        'Accuracy: White $white%, Black $black%. There were $critical major swings. Start with the biggest one and calculate the forcing moves you both missed.',
      'gugugulab' =>
        'White finished at $white% accuracy and Black at $black%. There are $critical turning points to revisit. Try solving each one before opening the engine line.',
      'ms_wilson' =>
        'Your review has three useful checkpoints: ${report.blunders} blunders, ${report.mistakes} mistakes, and ${report.inaccuracies} inaccuracies. Begin with the largest swing, compare the best line, then write down one habit to practise.',
      _ =>
        'Revisit $critical critical positions first, then work through the smaller inaccuracies.',
    };
  }

  String _coachingPrompt(
    Coach coach,
    MoveQuality quality,
    String? recommendation,
  ) {
    final isPositive =
        quality == MoveQuality.book ||
        quality == MoveQuality.brilliant ||
        quality == MoveQuality.great ||
        quality == MoveQuality.best ||
        quality == MoveQuality.excellent ||
        quality == MoveQuality.good;
    if (isPositive) {
      return switch (coach.id) {
        'bob' => 'Great find—keep spotting that idea.',
        'khook' => 'Keep that calm decision-making in your toolkit.',
        'peanut' =>
          'Practical takeaway: trust the move that preserves your position.',
        'gotham' => 'Now calculate the opponent’s best reply before moving on.',
        'gugugulab' => 'Can you find another candidate with the same idea?',
        'ms_wilson' =>
          'Note why it worked, then look for that pattern next game.',
        _ => 'Keep looking for the idea that made this move work.',
      };
    }

    return switch (coach.id) {
      'bob' => _prompt(
        recommendation,
        'Let’s rewind and spot the threat you missed.',
        'let’s rewind and spot the threat you missed.',
      ),
      'khook' => _prompt(
        recommendation,
        'Pause and check the opponent’s forcing replies.',
        'pause and check the opponent’s forcing replies.',
      ),
      'peanut' => _prompt(
        recommendation,
        'Compare candidate moves, then predict the reply.',
        'compare candidate moves, then predict the reply.',
      ),
      'gotham' => _prompt(
        recommendation,
        'Calculate checks, captures, and threats before moving.',
        'calculate checks, captures, and threats before moving.',
      ),
      'gugugulab' => _prompt(
        recommendation,
        'Rewind and find two candidate moves before checking the engine.',
        'rewind and find two candidate moves before checking the engine.',
      ),
      'ms_wilson' => _prompt(
        recommendation,
        'Make a habit of checking forcing replies first.',
        'make a habit of checking forcing replies first.',
      ),
      _ => _prompt(
        recommendation,
        'Pause and scan checks, captures, and threats.',
        'pause and scan checks, captures, and threats.',
      ),
    };
  }

  String _prompt(
    String? recommendation,
    String withoutRecommendation,
    String withRecommendation,
  ) {
    if (recommendation == null) return withoutRecommendation;
    return 'The engine preferred $recommendation; $withRecommendation';
  }
}
