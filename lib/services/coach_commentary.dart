import '../models/chess_game.dart';
import '../models/coach.dart';
import '../models/game_analysis.dart';

class CoachCommentary {
  const CoachCommentary();

  String headline(Coach coach) {
    return switch (coach.id) {
      'nilla' => 'I’ll be kind—and I’ll be honest.',
      'gotham' => 'Critical position. Eyes on the tactics.',
      'gugugulab' => 'What would you try next?',
      'ms_wilson' => 'Shall we make a lovely move, darling?',
      _ => 'Let’s review this together',
    };
  }

  String welcome(Coach coach, ChessGame game) {
    return switch (coach.id) {
      'nilla' =>
        'You showed up; good. Now I expect honest work: we’ll name the missed ideas and practise them until they stick.',
      'gotham' =>
        'Let’s go straight to the critical moments. Spot the threat, calculate checks and captures, and prove the move works.',
      'gugugulab' =>
        'Let’s rewind the interesting turns. Find your own candidate move before peeking at the engine.',
      'ms_wilson' =>
        'Shall we review this together, darling? We’ll find the graceful idea in each position—and the one that needs a little polish.',
      _ =>
        'We’ll turn this game into a few practical lessons, one position at a time.',
    };
  }

  String feedback(Coach coach, MoveAnalysis analysis) {
    final positive = _isPositive(analysis.quality);
    final move = analysis.move.san;
    final candidate = _candidate(analysis);
    final change = _positionChange(analysis);
    final reply = _bestReply(analysis);
    final continuation = _continuation(candidate, reply);
    final moveAction = _moveAction(move);

    return switch (coach.id) {
      'nilla' =>
        positive
            ? 'Good. $move meets the standard: $change. Keep it up by naming the opponent’s best reply, too.'
            : 'I’m going to be firm: $move fell short; $change. Compare it with ${candidate ?? 'the engine’s top choice'} and write down what you missed—no skipping this lesson.',
      'gotham' =>
        positive
            ? 'That’s how you build an advantage: $move is a $moveAction; $change. The line starts $continuation—calculate their forcing reply.'
            : 'Critical moment! $move is a $moveAction; $change. The engine prefers ${candidate ?? 'another move'}. Stop: checks, captures, threats—what’s the forcing reply?',
      'gugugulab' =>
        positive
            ? 'Plot twist: $move worked, and $change. The engine line starts $continuation; can you invent another route?'
            : 'Two routes here: your $move or ${candidate ?? 'the engine’s candidate'}; $change. $continuation—what would you try after that?',
      'ms_wilson' =>
        positive
            ? 'Darling, $move has real elegance; $change. The line begins $continuation. Shall we find an equally lovely reply?'
            : 'Oh, my dear, $move could be more graceful: $change. The engine prefers ${candidate ?? 'another plan'}; let’s find a lovelier continuation, shall we?',
      _ =>
        positive
            ? 'Good choice: $move; $change. The engine’s candidate was ${candidate ?? move}; check the opponent’s best reply.'
            : 'Useful position to revisit: $move changed the game—$change. Compare it with ${candidate ?? 'the engine’s top line'} and find the reply you missed.',
    };
  }

  String bestMoveReason(Coach coach, MoveAnalysis analysis) {
    final recommendation = _candidate(analysis);
    if (recommendation == null || recommendation == analysis.move.san) {
      return feedback(coach, analysis);
    }

    final idea = _engineIdea(recommendation);
    final move = analysis.move.san;
    return switch (coach.id) {
      'nilla' =>
        'I’ll be direct: $recommendation is the better choice than $move; it $idea. Replay the difference and write it down.',
      'gotham' =>
        'Here’s the tactical point: $recommendation beats $move; it $idea. Calculate their forcing reply before you touch another piece.',
      'gugugulab' =>
        'What if you tried $recommendation instead of $move? It $idea. Explore the line and one other candidate.',
      'ms_wilson' =>
        'A more graceful choice is $recommendation, my dear, rather than $move. It $idea. Shall we see how the reply unfolds?',
      _ =>
        'The engine prefers $recommendation to $move because it $idea. Look for what changes after the reply.',
    };
  }

  String summary(Coach coach, AnalysisReport report) {
    final moves = report.moveAnalyses;
    if (moves.isEmpty) return welcome(coach, report.game);

    var turningPoint = moves.first;
    for (final move in moves.skip(1)) {
      if (move.winningChancesLoss > turningPoint.winningChancesLoss) {
        turningPoint = move;
      }
    }
    if (turningPoint.winningChancesLoss < 0.02) {
      return switch (coach.id) {
        'nilla' =>
          'No decisive collapse, good. Still, keep the standard high: review one move and write the habit you’ll improve.',
        'gotham' =>
          'No major swing. Don’t switch off: scan a critical position for checks, captures, and threats.',
        'gugugulab' =>
          'No huge swing! Find a quiet move and imagine a different plan before checking the engine.',
        'ms_wilson' =>
          'No heartbreak this time, darling. Let’s inspect one quiet decision and find its most elegant continuation.',
        _ =>
          'No major swing. Review one position and compare your move with the engine.',
      };
    }
    final played =
        '${turningPoint.move.moveNumber}'
        '${turningPoint.move.isWhite ? '.' : '...'} ${turningPoint.move.san}';
    final candidate = turningPoint.bestMoveSan;
    return switch (coach.id) {
      'nilla' =>
        'Start with $played. I expect you to name the missed idea and practise it; effort is good, improvement is the standard.',
      'gotham' =>
        '$played changed the game. Find the forcing move, calculate the reply, and prove why the alternative works.',
      'gugugulab' =>
        'Try solving $played without the engine. What if you played ${candidate ?? 'a different candidate'}—where does that path lead?',
      'ms_wilson' =>
        'Darling, $played was the turning point. Let’s compare it with ${candidate ?? 'the best line'} and find a more graceful reply.',
      _ =>
        'Revisit $played first, then compare your choice with ${candidate ?? 'the engine line'}.',
    };
  }

  bool _isPositive(MoveQuality quality) => switch (quality) {
    MoveQuality.book ||
    MoveQuality.brilliant ||
    MoveQuality.great ||
    MoveQuality.best ||
    MoveQuality.excellent ||
    MoveQuality.good => true,
    _ => false,
  };

  String? _candidate(MoveAnalysis analysis) {
    if (analysis.bestMoveSan != null) return analysis.bestMoveSan;
    if (analysis.bestLineSan.isNotEmpty) return analysis.bestLineSan.first;
    return null;
  }

  String? _bestReply(MoveAnalysis analysis) {
    return analysis.bestLineSan.length > 1 ? analysis.bestLineSan[1] : null;
  }

  String _continuation(String? candidate, String? reply) {
    final firstMove = candidate ?? 'the engine’s top move';
    return reply == null ? firstMove : '$firstMove, then $reply';
  }

  String _positionChange(MoveAnalysis analysis) {
    final before = _positionLabel(analysis.winningChancesBefore);
    final after = _positionLabel(analysis.winningChancesAfter);
    return before == after
        ? 'the position stayed in the $after'
        : 'the evaluation moved from the $before to the $after';
  }

  String _positionLabel(double chances) {
    if (chances >= 0.65) return 'winning range';
    if (chances >= 0.25) return 'clearly favorable range';
    if (chances >= 0.04) return 'slightly favorable range';
    if (chances > -0.04) return 'roughly equal range';
    if (chances > -0.25) return 'slightly unfavorable range';
    if (chances > -0.65) return 'difficult range';
    return 'near-lost range';
  }

  String _moveAction(String san) {
    if (san.contains('#')) return 'mating move';
    if (san.contains('+')) return 'checking move';
    if (san.contains('=')) return 'promotion';
    if (san.contains('x')) return 'capture';
    if (san.startsWith('O-O')) return 'castle';
    return 'quiet move';
  }

  String _engineIdea(String san) {
    if (san.contains('#')) {
      return 'forces checkmate';
    }
    if (san.contains('+')) {
      return 'starts with check';
    }
    if (san.contains('=')) {
      return 'promotes a pawn';
    }
    if (san.contains('x')) {
      return 'starts with a capture';
    }
    if (san.startsWith('O-O')) {
      return 'improves king safety by castling';
    }
    return 'keeps the engine’s top continuation';
  }
}
