import '../models/chess_game.dart';
import '../models/coach.dart';
import '../models/game_analysis.dart';

class CoachCommentary {
  const CoachCommentary();

  String headline(Coach coach) {
    return switch (coach.id) {
      'bob' => 'Ready for the big moments?',
      'khook' => 'Let’s take this one move at a time',
      'peanut' => 'Position report',
      'nilla' => 'Let’s find one kind thing to learn',
      'gotham' => 'Find the turning point',
      'gugugulab' => 'What would you try next?',
      'ms_wilson' => 'One position, one useful habit',
      _ => 'Let’s review this together',
    };
  }

  String welcome(Coach coach, ChessGame game) {
    final moves = game.moves.length;
    return switch (coach.id) {
      'bob' =>
        '$moves moves, plenty of chances to spot a great idea. Let’s find the moment that changed the game.',
      'khook' =>
        'No blame and no rush. We’ll find one useful moment and a practical next step.',
      'peanut' =>
        '${game.positions.length} positions analyzed. Pick a move to compare the played choice with the engine’s candidate.',
      'nilla' =>
        'You put in the work by playing the game. Let’s find one encouraging idea to carry into the next one.',
      'gotham' =>
        'We’re hunting the critical turn. Start with the moves where checks, captures, or threats mattered.',
      'gugugulab' =>
        'Let’s rewind the interesting turns. Find your own candidate move before peeking at the engine.',
      'ms_wilson' =>
        'We’ll identify the decision, compare the alternatives, and finish with one habit to practise.',
      _ =>
        'We’ll turn this game into a few practical lessons, one position at a time.',
    };
  }

  String feedback(Coach coach, MoveAnalysis analysis) {
    final positive = _isPositive(analysis.quality);
    final move = analysis.move.san;
    final candidate = _candidate(analysis);
    final change = _positionChange(analysis);
    final agreement =
        candidate == null
            ? 'the strongest continuation'
            : candidate == move
            ? 'the engine agreed with $move'
            : 'the engine preferred $candidate';
    final reply = _bestReply(analysis);
    final continuation =
        reply == null
            ? 'the engine line starts with ${candidate ?? 'its top choice'}'
            : 'the line starts ${candidate ?? 'with its top choice'}, then $reply';
    final moveAction = _moveAction(move);

    return switch (coach.id) {
      'bob' =>
        positive
            ? 'Yes! Nice $moveAction with $move; $change. $agreement—now spot what it threatens.'
            : 'Oof, $move changed things: $change. The engine preferred ${candidate ?? 'a different plan'}; rewind and find why.',
      'khook' =>
        positive
            ? 'Nice and steady. After $move, $change. The engine’s choice was ${candidate ?? move}; what would be their most annoying reply?'
            : 'No panic: after $move, $change. The engine liked ${candidate ?? 'another continuation'}; pause and ask what it improves.',
      'peanut' =>
        positive
            ? 'Engine read: after $move, $change (${(analysis.centipawnLoss / 100).toStringAsFixed(2)} pawns lost). $continuation; test the opponent’s reply.'
            : 'Engine read: $move cost ${(analysis.centipawnLoss / 100).toStringAsFixed(2)} pawns of evaluation; $change. $continuation; compare the reply with your move.',
      'nilla' =>
        positive
            ? 'You made a thoughtful choice with $move. $change. Keep that idea; what reply would you prepare for next?'
            : 'One move doesn’t define your game. After $move, $change. Next time, compare it with ${candidate ?? 'the engine’s top choice'} and look for the opponent’s reply.',
      'gotham' =>
        positive
            ? 'Good find: $move is a $moveAction; $change. The engine backs ${candidate ?? move}; calculate their strongest reply.'
            : 'Critical turn: $move was a $moveAction; $change. The engine picked ${candidate ?? 'another move'}; run checks, captures, threats before moving.',
      'gugugulab' =>
        positive
            ? 'Nice idea: $move; $change. The engine’s line starts ${candidate ?? 'with its top choice'}; can you find another route?'
            : 'Two routes here: your $move or ${candidate ?? 'the engine’s candidate'}; $change. $continuation—what would you try after that?',
      'ms_wilson' =>
        positive
            ? 'Good habit: $move; $change. Compare it with ${candidate ?? 'the engine’s choice'} and note what you can repeat.'
            : 'Lesson from $move: $change. The engine’s candidate is ${candidate ?? 'not available'}; compare both moves, then name one habit to practise.',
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
    final reply = _bestReply(analysis);
    final followUp =
        reply == null
            ? 'then find their strongest reply'
            : 'then expect $reply';
    return switch (coach.id) {
      'bob' =>
        'Rewind: the engine chose $recommendation over $move because it $idea. Can you spot the threat and best defense?',
      'khook' =>
        'Try $recommendation instead of $move. It $idea; take a breath and ask what changes after the reply.',
      'peanut' =>
        'Compare $move with $recommendation: it $idea. The principal line continues $recommendation, $followUp.',
      'nilla' =>
        'A useful alternative is $recommendation, not $move. It $idea. Keep just one idea from the comparison.',
      'gotham' =>
        'The forcing choice was $recommendation, not $move: it $idea. Calculate the reply before you move on.',
      'gugugulab' =>
        'What if you tried $recommendation instead of $move? It $idea. Explore the line and one other candidate.',
      'ms_wilson' =>
        'Practice cue: compare $recommendation with $move. It $idea. Then write down the opponent’s best reply.',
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
    final played =
        '${turningPoint.move.moveNumber}'
        '${turningPoint.move.isWhite ? '.' : '...'} ${turningPoint.move.san}';
    final candidate = turningPoint.bestMoveSan;
    return switch (coach.id) {
      'bob' =>
        'The biggest swing came at $played. Rewind there and catch the idea you can use next game.',
      'khook' =>
        'Start with $played. Take a breath, look at the position, and find one calmer alternative.',
      'peanut' =>
        'Largest expected-score swing: $played. White ${report.whiteAccuracy}%, Black ${report.blackAccuracy}%; compare it with ${candidate ?? 'the engine line'}.',
      'nilla' =>
        'You have already made progress by reviewing. Start with $played and choose one small idea to practise.',
      'gotham' =>
        '$played was the turning point. Calculate the forcing reply before you replay the rest.',
      'gugugulab' =>
        'Try solving $played without the engine, then compare your candidate with ${candidate ?? 'the top line'}.',
      'ms_wilson' =>
        'Practise $played: write down one candidate, the opponent’s best reply, and what you learned.',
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

  String _positionChange(MoveAnalysis analysis) {
    final before = _positionLabel(analysis.winningChancesBefore);
    final after = _positionLabel(analysis.winningChancesAfter);
    return before == after
        ? 'your position stayed $after'
        : 'your position shifted from $before to $after';
  }

  String _positionLabel(double chances) {
    if (chances >= 0.65) return 'winning';
    if (chances >= 0.25) return 'clearly better';
    if (chances >= 0.04) return 'slightly better';
    if (chances > -0.04) return 'roughly equal';
    if (chances > -0.25) return 'slightly worse';
    if (chances > -0.65) return 'in trouble';
    return 'near lost';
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
