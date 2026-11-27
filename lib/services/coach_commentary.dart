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
    final observation = _observation(analysis);
    final prompt = _coachingPrompt(coach, analysis, positive: positive);
    return '${_lead(coach, positive)} $observation $prompt';
  }

  String bestMoveReason(Coach coach, MoveAnalysis analysis) {
    final recommendation = analysis.bestMoveSan;
    if (recommendation == null || recommendation == analysis.move.san) {
      return feedback(coach, analysis);
    }

    final idea = _engineIdea(recommendation);
    final prompt = switch (coach.id) {
      'bob' => 'Can you spot the threat and their best defense?',
      'khook' => 'Pause and ask what it improves before choosing.',
      'peanut' => 'Compare the evaluation after the strongest reply.',
      'nilla' => 'What small idea can you take from this position?',
      'gotham' => 'Now calculate their checks, captures, and threats.',
      'gugugulab' => 'Find a second candidate plan before moving on.',
      'ms_wilson' => 'Name the threat, defense, or piece improvement.',
      _ => 'Look for what the move attacks, protects, or makes possible.',
    };
    return '${_lead(coach, _isPositive(analysis.quality))} The engine prefers $recommendation to '
        '${analysis.move.san}: $idea. $prompt';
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

  String _lead(Coach coach, bool positive) {
    return switch (coach.id) {
      'bob' => positive ? 'Huge find:' : 'Quick reset:',
      'khook' => positive ? 'Steady and strong:' : 'No stress:',
      'peanut' => positive ? 'Engine read:' : 'Position report:',
      'nilla' =>
        positive ? 'That took good judgment:' : 'Every game teaches us:',
      'gotham' => positive ? 'You found it:' : 'Critical moment:',
      'gugugulab' => positive ? 'Creative solution:' : 'Try another angle:',
      'ms_wilson' => positive ? 'Good habit:' : 'Training cue:',
      _ => positive ? 'Nice work:' : 'Next lesson:',
    };
  }

  String _observation(MoveAnalysis analysis) {
    final move = analysis.move.san;
    final recommendation = analysis.bestMoveSan;
    return switch (analysis.quality) {
      MoveQuality.book =>
        '$move matches a recognized opening continuation; keep developing and contest the center.',
      MoveQuality.brilliant =>
        '$move is a verified sacrifice that remains the engine’s top choice after the reply.',
      MoveQuality.great =>
        '$move was the engine’s top choice at a critical turning point.',
      MoveQuality.best =>
        '$move matched the engine’s top choice and preserved your position.',
      MoveQuality.excellent =>
        '$move stayed very close to the engine’s choice with little expected-score loss.',
      MoveQuality.good when recommendation != null && recommendation != move =>
        '$move stayed playable; the engine slightly preferred $recommendation.',
      MoveQuality.good =>
        '$move kept your advantage, even if it was not the engine’s first choice.',
      MoveQuality.inaccuracy =>
        '$move gave away some of your expected score; this is a useful moment to revisit.',
      MoveQuality.mistake =>
        '$move gave your opponent a clear chance to improve their position.',
      MoveQuality.miss =>
        'You were winning, but $move let that advantage slip toward equality or worse.',
      MoveQuality.blunder =>
        '$move gave away a decisive share of your expected score.',
    };
  }

  String _coachingPrompt(
    Coach coach,
    MoveAnalysis analysis, {
    required bool positive,
  }) {
    final move = analysis.move.san;
    final candidate =
        analysis.bestMoveSan != null && analysis.bestMoveSan != move
            ? analysis.bestMoveSan!
            : move;
    if (positive) {
      return switch (coach.id) {
        'bob' => 'Now spot what $candidate threatens.',
        'khook' => 'Give your opponent a moment to find their best reply.',
        'peanut' => 'Check the strongest reply before trusting the first idea.',
        'nilla' => 'Keep the useful idea and be gentle with the rest.',
        'gotham' => 'Calculate their forcing response before you celebrate.',
        'gugugulab' => 'Can you find a second candidate with the same idea?',
        'ms_wilson' =>
          'Write down why it worked, then look for that pattern again.',
        _ => 'Keep looking for the idea that made this move work.',
      };
    }

    return switch (coach.id) {
      'bob' => 'Rewind to $candidate and scan checks, captures, and threats.',
      'khook' => 'Pause on $candidate; ask what changed after the reply.',
      'peanut' =>
        'Compare $candidate with $move, then inspect the strongest reply.',
      'nilla' => 'Try $candidate next time; one new habit is plenty.',
      'gotham' =>
        'Calculate $candidate, then test checks, captures, and threats.',
      'gugugulab' =>
        'Explore $candidate and one alternative before the engine line.',
      'ms_wilson' =>
        'Replay $candidate, then use a checks-captures-threats checklist.',
      _ => 'Pause and scan the opponent’s checks, captures, and threats.',
    };
  }

  String _engineIdea(String san) {
    if (san.contains('#')) {
      return 'it forces checkmate.';
    }
    if (san.contains('+')) {
      return 'it starts with check and demands a response.';
    }
    if (san.contains('x')) {
      return 'it starts with a capture; check the recapture.';
    }
    if (san.contains('=')) {
      return 'it promotes a pawn.';
    }
    if (san.startsWith('O-O')) {
      return 'it castles and improves king safety.';
    }
    return 'it keeps the strongest line; look for what it attacks or frees.';
  }
}
