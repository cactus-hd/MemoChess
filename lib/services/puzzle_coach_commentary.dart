import '../models/coach.dart';
import '../models/puzzle_record.dart';
import '../models/puzzle_stage.dart';

class PuzzleCoachCommentary {
  const PuzzleCoachCommentary._();

  static String stageIntro(Coach coach, PuzzleStage stage) {
    final focus =
        stage.themeIds.isEmpty
            ? 'No theme labels this time: read the position and calculate.'
            : 'Today we are training ${stage.skill.toLowerCase()}.';
    return switch (coach.id) {
      'gotham' => 'All right, tactical mode. $focus Look for forcing moves.',
      'gugugulab' =>
        'Let’s explore this position. $focus There may be a clever idea hiding in plain sight.',
      'ms_wilson' =>
        'Shall we find the elegant idea, darling? $focus Take your time.',
      'nilla' =>
        'Focus. $focus Identify the threat and calculate before you move.',
      _ => focus,
    };
  }

  static String correctMove(Coach coach, PuzzleRecord puzzle) {
    final theme = _themeName(puzzle);
    return switch (coach.id) {
      'gotham' => 'There it is—the $theme idea! Now calculate the reply.',
      'gugugulab' =>
        'Ooh, a lovely $theme idea. Notice what becomes vulnerable next.',
      'ms_wilson' => 'Beautifully found, darling. Your $theme was so graceful.',
      'nilla' =>
        'Correct. Now explain why this $theme works and why the reply fails.',
      _ => 'Correct. Keep calculating the line.',
    };
  }

  static String incorrectMove(Coach coach, PuzzleRecord puzzle) {
    final mixed = puzzle.stageId >= 58;
    return switch (coach.id) {
      'gotham' =>
        mixed
            ? 'Not quite. No theme label this time—compare checks, captures, and threats.'
            : 'Not quite. Pause and compare the checks, captures, and threats.',
      'gugugulab' =>
        'Interesting try, but there is another idea hiding here. Explore again.',
      'ms_wilson' =>
        'Not quite, my dear. Let’s take another careful look before committing.',
      'nilla' =>
        'No. Recheck the opponent’s threat and find your forcing candidate.',
      _ => 'Not quite. Take another look at the position.',
    };
  }

  static String hint(Coach coach, PuzzleRecord puzzle, int level) {
    final theme = puzzle.themeIds.isEmpty ? '' : puzzle.themeIds.first;
    final nudge = switch (theme) {
      'mateIn1' ||
      'mateIn2' ||
      'backRankMate' ||
      'discoveredCheck' => 'Start with checks and the king’s escape squares.',
      'fork' ||
      'pin' ||
      'skewer' ||
      'hangingPiece' => 'Scan for loose pieces and overloaded defenders.',
      'promotion' || 'underPromotion' => 'Calculate every promotion choice.',
      'defensiveMove' ||
      'equality' => 'Find the opponent’s threat before planning an attack.',
      _ => 'Look for the opponent’s most important threat.',
    };
    if (level == 3) {
      return switch (coach.id) {
        'gotham' => 'There is the move. Now watch the forced line unfold.',
        'gugugulab' => 'Here is the hidden idea—let’s see why it works.',
        'ms_wilson' => 'There you are, darling. A lovely move, revealed.',
        'nilla' =>
          'The move is shown. Study the reply and remember the pattern.',
        _ => 'The move is shown. Study the reply.',
      };
    }
    return switch (coach.id) {
      'gotham' => 'Here’s a clue: $nudge',
      'gugugulab' => 'A little nudge: $nudge',
      'ms_wilson' => 'A little clue, darling: $nudge',
      'nilla' => 'Hint: $nudge',
      _ => nudge,
    };
  }

  static String puzzleCompleted(Coach coach, PuzzleRecord puzzle, int stars) {
    final theme = _themeName(puzzle);
    return switch (coach.id) {
      'gotham' =>
        'Brilliant calculation. You spotted the $theme idea and converted it.',
      'gugugulab' =>
        'Lovely discovery! Your $theme idea worked—keep experimenting.',
      'ms_wilson' =>
        'Beautifully found, darling. Your $theme was worth the patience.',
      'nilla' =>
        'Good work: $stars stars. Repeat this $theme pattern until it feels natural.',
      _ => 'Puzzle complete. Keep building your pattern recognition.',
    };
  }

  static String stageCompleted(
    Coach coach,
    PuzzleStage stage,
    int stars,
  ) => switch (coach.id) {
    'gotham' =>
      'What a finish! You conquered ${stage.title} and earned your stars.',
    'gugugulab' =>
      'A whole chapter of clever ${stage.skill.toLowerCase()} ideas explored!',
    'ms_wilson' =>
      'A beautiful performance, darling. ${stage.title} suits you.',
    'nilla' =>
      '$stars stars earned. Keep practising ${stage.skill.toLowerCase()} until it feels natural.',
    _ => 'Stage complete. Your next lesson is ready.',
  };

  static String _themeName(PuzzleRecord puzzle) {
    if (puzzle.themeIds.isEmpty) return 'tactical';
    const labels = {
      'mateIn1': 'mate in one',
      'mateIn2': 'mating net',
      'fork': 'fork',
      'pin': 'pin',
      'skewer': 'skewer',
      'hangingPiece': 'loose-piece',
      'discoveredAttack': 'discovered-attack',
      'backRankMate': 'back-rank',
      'doubleCheck': 'double-check',
      'trappedPiece': 'trapped-piece',
      'capturingDefender': 'defender-removal',
      'deflection': 'deflection',
      'attraction': 'attraction',
      'discoveredCheck': 'discovered-check',
      'promotion': 'promotion',
      'underPromotion': 'underpromotion',
      'defensiveMove': 'defensive',
      'equality': 'defensive',
      'sacrifice': 'sacrifice',
      'clearance': 'clearance',
      'interference': 'interference',
      'quietMove': 'quiet-move',
      'intermezzo': 'in-between',
      'zugzwang': 'zugzwang',
    };
    return labels[puzzle.themeIds.first] ?? 'tactical';
  }
}
