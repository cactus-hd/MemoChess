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
    final move = analysis.move;
    final moveName =
        '${move.moveNumber}${move.isWhite ? '.' : '...'} ${move.san}';
    final best = analysis.bestMoveSan ?? _squareArrow(analysis.bestMove);
    final line = analysis.bestLineSan.take(5).join(' ');
    final playedScore = _score(analysis.evaluationForMover);
    final evaluationSentence =
        'After your move, the position is $playedScore from your side.';
    final comparison =
        line.isEmpty
            ? 'The engine’s strongest alternative is $best.'
            : 'The strongest line starts $best: $line.';
    final lesson = _lesson(analysis.quality);

    final voice = switch (coach.id) {
      'bob' => _bobFeedback(
        moveName,
        analysis,
        evaluationSentence,
        comparison,
        lesson,
      ),
      'khook' => _khookFeedback(
        moveName,
        analysis,
        evaluationSentence,
        comparison,
        lesson,
      ),
      'peanut' => _peanutFeedback(
        moveName,
        analysis,
        evaluationSentence,
        comparison,
        lesson,
      ),
      'gotham' => _gothamFeedback(
        moveName,
        analysis,
        evaluationSentence,
        comparison,
        lesson,
      ),
      'gugugulab' => _guguFeedback(
        moveName,
        analysis,
        evaluationSentence,
        comparison,
        lesson,
      ),
      'ms_wilson' => _wilsonFeedback(
        moveName,
        analysis,
        evaluationSentence,
        comparison,
        lesson,
      ),
      _ => _supportiveFeedback(
        moveName,
        analysis,
        evaluationSentence,
        comparison,
        lesson,
      ),
    };
    final evaluationLoss =
        analysis.centipawnLoss == 0
            ? 'The evaluation stayed level with the top move.'
            : 'Compared with the top move, this choice costs about ${analysis.centipawnLoss} cp.';
    return '$voice $evaluationLoss';
  }

  String bestMoveReason(Coach coach, MoveAnalysis analysis) {
    final recommended = analysis.bestMoveSan ?? _squareArrow(analysis.bestMove);
    final line = analysis.bestLineSan.take(6).join(' ');
    if (analysis.quality == MoveQuality.best) {
      return switch (coach.id) {
        'peanut' =>
          'The engine confirms ${analysis.move.san} as the top move. There is no stronger alternative in this position.',
        'gugugulab' =>
          '${analysis.move.san} is already the engine’s favourite. Explore the next few moves to see what made this idea work.',
        'ms_wilson' =>
          'Your move matches the engine’s first choice. Review the continuation, then identify the threat it creates.',
        _ =>
          'You found the engine’s top move: ${analysis.move.san}. There is no stronger alternative here.',
      };
    }

    final continuation = line.isEmpty ? '' : ' One engine line is: $line.';
    final reason =
        'The engine prefers $recommended to ${analysis.move.san}; it keeps about ${analysis.centipawnLoss} cp more evaluation in this position.$continuation';
    return switch (coach.id) {
      'bob' =>
        'Here’s the stronger idea! $reason Replay it and watch the opponent’s reply.',
      'khook' =>
        'Try this calmer route instead: $reason Take your time with the reply.',
      'peanut' => reason,
      'gotham' =>
        'Best move: $recommended. $reason Calculate the forcing reply before moving on.',
      'gugugulab' =>
        'What changes if you choose $recommended? $reason Find the opponent’s best response.',
      'ms_wilson' =>
        'First compare ${analysis.move.san} with $recommended. $reason Then follow the line one move at a time.',
      _ => reason,
    };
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

  String _bobFeedback(
    String move,
    MoveAnalysis analysis,
    String evaluation,
    String comparison,
    String lesson,
  ) {
    if (analysis.quality == MoveQuality.best ||
        analysis.quality == MoveQuality.excellent) {
      return 'Big find! $move was ${analysis.quality.englishLabel.toLowerCase()}. $evaluation $lesson';
    }
    return 'Here’s the turning point: $move cost about ${analysis.centipawnLoss} cp. $comparison $evaluation $lesson';
  }

  String _khookFeedback(
    String move,
    MoveAnalysis analysis,
    String evaluation,
    String comparison,
    String lesson,
  ) {
    if (analysis.quality == MoveQuality.best ||
        analysis.quality == MoveQuality.excellent) {
      return '$move was a lovely choice—${analysis.quality.englishLabel.toLowerCase()}, even by the engine. $evaluation Keep that idea in your pocket.';
    }
    return '$move made things harder, but that’s useful information—not a disaster. $comparison $evaluation $lesson';
  }

  String _peanutFeedback(
    String move,
    MoveAnalysis analysis,
    String evaluation,
    String comparison,
    String lesson,
  ) {
    return 'Move: $move · ${analysis.quality.englishLabel} · ${analysis.centipawnLoss} cp lost. $evaluation $comparison $lesson';
  }

  String _gothamFeedback(
    String move,
    MoveAnalysis analysis,
    String evaluation,
    String comparison,
    String lesson,
  ) {
    if (analysis.quality == MoveQuality.best) {
      return '$move is the engine’s top move. Great calculation. $evaluation Now find the threat that makes it work.';
    }
    return '$move? This is where the evaluation swung by about ${analysis.centipawnLoss} cp. $comparison $evaluation $lesson';
  }

  String _guguFeedback(
    String move,
    MoveAnalysis analysis,
    String evaluation,
    String comparison,
    String lesson,
  ) {
    if (analysis.quality == MoveQuality.best ||
        analysis.quality == MoveQuality.excellent) {
      return 'Nice idea: $move is ${analysis.quality.englishLabel.toLowerCase()}. $evaluation What other candidate moves did you consider?';
    }
    return 'Let’s rewind $move. The engine found a different route: $comparison $evaluation $lesson';
  }

  String _wilsonFeedback(
    String move,
    MoveAnalysis analysis,
    String evaluation,
    String comparison,
    String lesson,
  ) {
    return 'Step 1 — You played $move (${analysis.quality.englishLabel.toLowerCase()}). Step 2 — $comparison Step 3 — $evaluation $lesson';
  }

  String _supportiveFeedback(
    String move,
    MoveAnalysis analysis,
    String evaluation,
    String comparison,
    String lesson,
  ) {
    return '$move was ${analysis.quality.englishLabel.toLowerCase()}. $comparison $evaluation $lesson';
  }

  String _lesson(MoveQuality quality) {
    return switch (quality) {
      MoveQuality.best =>
        'Pause and name the threat or positional improvement before moving on.',
      MoveQuality.excellent =>
        'Compare the candidate moves and notice what your choice keeps safe.',
      MoveQuality.good =>
        'There was another playable idea; compare its follow-up before deciding.',
      MoveQuality.inaccuracy =>
        'Next time, check your opponent’s forcing replies before committing.',
      MoveQuality.mistake =>
        'Recalculate checks, captures, and threats for both sides in this position.',
      MoveQuality.blunder =>
        'Replay the position and scan every forcing reply—especially checks and captures—before choosing.',
    };
  }

  String _score(int whiteCentipawns) {
    final pawns = whiteCentipawns / 100;
    return '${pawns >= 0 ? '+' : ''}${pawns.toStringAsFixed(2)} pawns';
  }

  String _squareArrow(String? uci) {
    if (uci == null || uci.length < 4) return 'no clear engine alternative';
    return '${uci.substring(0, 2)} → ${uci.substring(2, 4)}';
  }
}
