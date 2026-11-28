class PuzzleThemeGroup {
  const PuzzleThemeGroup({
    required this.themeIds,
    required this.count,
    this.excludeThemeIds = const [],
  });

  final List<String> themeIds;
  final int count;
  final List<String> excludeThemeIds;
}

class PuzzleStage {
  const PuzzleStage({
    required this.id,
    required this.title,
    required this.chapter,
    required this.skill,
    required this.description,
    required this.lesson,
    required this.themeIds,
    required this.ratingMin,
    required this.ratingMax,
    required this.normalGroups,
  });

  final int id;
  final String title;
  final String chapter;
  final String skill;
  final String description;
  final String lesson;
  final List<String> themeIds;
  final int ratingMin;
  final int ratingMax;
  final List<PuzzleThemeGroup> normalGroups;

  int get normalPuzzleCount =>
      normalGroups.fold(0, (total, group) => total + group.count);

  static const all = <PuzzleStage>[
    PuzzleStage(
      id: 1,
      title: 'Mate in One',
      chapter: 'Tactical Basics',
      skill: 'Spot the immediate checkmate',
      description: 'Find the final move and count every king escape.',
      lesson:
          'A check is not always checkmate. Check the king’s escapes, captures, and blocks.',
      themeIds: ['mateIn1'],
      ratingMin: 600,
      ratingMax: 850,
      normalGroups: [
        PuzzleThemeGroup(themeIds: ['mateIn1'], count: 6),
      ],
    ),
    PuzzleStage(
      id: 2,
      title: 'Loose Pieces',
      chapter: 'Tactical Basics',
      skill: 'Find undefended material',
      description: 'Scan for pieces that are loose or defended too few times.',
      lesson: 'Count attackers and defenders before you capture.',
      themeIds: ['hangingPiece'],
      ratingMin: 650,
      ratingMax: 900,
      normalGroups: [
        PuzzleThemeGroup(themeIds: ['hangingPiece'], count: 6),
      ],
    ),
    PuzzleStage(
      id: 3,
      title: 'Fork Finder',
      chapter: 'Tactical Basics',
      skill: 'Create two threats at once',
      description: 'Look for a move that attacks more than one target.',
      lesson:
          'A fork works because one reply cannot save every attacked target.',
      themeIds: ['fork'],
      ratingMin: 700,
      ratingMax: 950,
      normalGroups: [
        PuzzleThemeGroup(themeIds: ['fork'], count: 6),
      ],
    ),
    PuzzleStage(
      id: 4,
      title: 'Pin Power',
      chapter: 'Tactical Basics',
      skill: 'Exploit a pinned piece',
      description:
          'Look along files and diagonals for a piece that cannot safely move.',
      lesson:
          'A pinned piece may be unable to move safely. Attack the pin or overload its defender.',
      themeIds: ['pin'],
      ratingMin: 750,
      ratingMax: 1000,
      normalGroups: [
        PuzzleThemeGroup(themeIds: ['pin'], count: 6),
      ],
    ),
    PuzzleStage(
      id: 5,
      title: 'Skewer Shot',
      chapter: 'Tactical Basics',
      skill: 'Win what lies behind a target',
      description: 'Attack a valuable piece to reveal another one behind it.',
      lesson:
          'A skewer attacks the front target first, then collects what is revealed behind it.',
      themeIds: ['skewer'],
      ratingMin: 800,
      ratingMax: 1050,
      normalGroups: [
        PuzzleThemeGroup(themeIds: ['skewer'], count: 6),
      ],
    ),
    PuzzleStage(
      id: 6,
      title: 'Hidden Attack',
      chapter: 'Discover & Mate',
      skill: 'Reveal a line attack',
      description: 'Move a blocker and uncover the piece behind it.',
      lesson:
          'Inspect the line behind a moving piece; a second attacker may suddenly become active.',
      themeIds: ['discoveredAttack'],
      ratingMin: 850,
      ratingMax: 1100,
      normalGroups: [
        PuzzleThemeGroup(themeIds: ['discoveredAttack'], count: 6),
      ],
    ),
    PuzzleStage(
      id: 7,
      title: 'Back Rank Trap',
      chapter: 'Discover & Mate',
      skill: 'Use a king’s restricted escape',
      description: 'Check whether the king’s own pawns have become a prison.',
      lesson: 'A locked pawn shield can turn the back rank into a mating net.',
      themeIds: ['backRankMate'],
      ratingMin: 900,
      ratingMax: 1150,
      normalGroups: [
        PuzzleThemeGroup(themeIds: ['backRankMate'], count: 6),
      ],
    ),
    PuzzleStage(
      id: 8,
      title: 'Mate in Two',
      chapter: 'Discover & Mate',
      skill: 'Build an unavoidable mating net',
      description: 'Find the move that makes checkmate unavoidable next.',
      lesson:
          'Calculate the opponent’s strongest defence, not just the easiest reply.',
      themeIds: ['mateIn2'],
      ratingMin: 950,
      ratingMax: 1200,
      normalGroups: [
        PuzzleThemeGroup(themeIds: ['mateIn2'], count: 6),
      ],
    ),
    PuzzleStage(
      id: 9,
      title: 'Double Trouble',
      chapter: 'Discover & Mate',
      skill: 'Calculate a double check',
      description: 'Two pieces check at once; work out where the king can go.',
      lesson:
          'Blocking or capturing only one attacker is not enough against a double check.',
      themeIds: ['doubleCheck'],
      ratingMin: 1000,
      ratingMax: 1250,
      normalGroups: [
        PuzzleThemeGroup(themeIds: ['doubleCheck'], count: 6),
      ],
    ),
    PuzzleStage(
      id: 10,
      title: 'No Escape',
      chapter: 'Discover & Mate',
      skill: 'Trap a piece by removing its squares',
      description: 'Restrict the target before trying to capture it.',
      lesson:
          'A trapped piece is won by restricting its future, not always by attacking it immediately.',
      themeIds: ['trappedPiece'],
      ratingMin: 1050,
      ratingMax: 1300,
      normalGroups: [
        PuzzleThemeGroup(themeIds: ['trappedPiece'], count: 6),
      ],
    ),
    PuzzleStage(
      id: 11,
      title: 'Remove the Guard',
      chapter: 'Tactical Removal',
      skill: 'Capture a key defender',
      description: 'Find the piece holding the position together.',
      lesson: 'Remove the guard before taking the prize.',
      themeIds: ['capturingDefender'],
      ratingMin: 1100,
      ratingMax: 1350,
      normalGroups: [
        PuzzleThemeGroup(themeIds: ['capturingDefender'], count: 6),
      ],
    ),
    PuzzleStage(
      id: 12,
      title: 'Deflect the Defender',
      chapter: 'Tactical Removal',
      skill: 'Make a defender abandon its job',
      description: 'Create a threat that forces a defender away.',
      lesson: 'Make a defender choose, then exploit the duty it abandons.',
      themeIds: ['deflection'],
      ratingMin: 1150,
      ratingMax: 1400,
      normalGroups: [
        PuzzleThemeGroup(themeIds: ['deflection'], count: 6),
      ],
    ),
    PuzzleStage(
      id: 13,
      title: 'Lure to Danger',
      chapter: 'Tactical Removal',
      skill: 'Attract a target to a vulnerable square',
      description: 'Change the opponent’s position before the follow-up.',
      lesson:
          'Attraction works by changing the opponent’s position so the next tactic can reach it.',
      themeIds: ['attraction'],
      ratingMin: 1200,
      ratingMax: 1450,
      normalGroups: [
        PuzzleThemeGroup(themeIds: ['attraction'], count: 6),
      ],
    ),
    PuzzleStage(
      id: 14,
      title: 'Reveal the Check',
      chapter: 'Tactical Removal',
      skill: 'Uncover check with tempo',
      description: 'Move the blocker while exposing the enemy king.',
      lesson:
          'A discovered check gains time because the opponent must answer the king threat first.',
      themeIds: ['discoveredCheck'],
      ratingMin: 1250,
      ratingMax: 1500,
      normalGroups: [
        PuzzleThemeGroup(themeIds: ['discoveredCheck'], count: 6),
      ],
    ),
    PuzzleStage(
      id: 15,
      title: 'Choose Your Promotion',
      chapter: 'Tactical Removal',
      skill: 'Promote to the right piece',
      description:
          'A queen is strong, but sometimes a knight or rook is the only move.',
      lesson:
          'Promotion is about the position, not just material; another piece may be the only winning choice.',
      themeIds: ['promotion', 'underPromotion'],
      ratingMin: 1300,
      ratingMax: 1550,
      normalGroups: [
        PuzzleThemeGroup(
          themeIds: ['promotion'],
          count: 4,
          excludeThemeIds: ['underPromotion'],
        ),
        PuzzleThemeGroup(themeIds: ['underPromotion'], count: 2),
      ],
    ),
    PuzzleStage(
      id: 16,
      title: 'The Only Defence',
      chapter: 'Advanced Calculation',
      skill: 'Find the move that saves the position',
      description:
          'Before attacking, identify and neutralize the opponent’s threat.',
      lesson:
          'Good defence is active calculation: find the threat, then neutralize it.',
      themeIds: ['defensiveMove', 'equality'],
      ratingMin: 1350,
      ratingMax: 1600,
      normalGroups: [
        PuzzleThemeGroup(themeIds: ['defensiveMove', 'equality'], count: 6),
      ],
    ),
    PuzzleStage(
      id: 17,
      title: 'Calculate the Sacrifice',
      chapter: 'Advanced Calculation',
      skill: 'Prove the return for a sacrifice',
      description: 'Calculate the forcing line before giving up material.',
      lesson:
          'A sound sacrifice gains something concrete: mate, material, or a decisive position.',
      themeIds: ['sacrifice'],
      ratingMin: 1400,
      ratingMax: 1650,
      normalGroups: [
        PuzzleThemeGroup(themeIds: ['sacrifice'], count: 6),
      ],
    ),
    PuzzleStage(
      id: 18,
      title: 'Open the Line',
      chapter: 'Advanced Calculation',
      skill: 'Clear or interrupt a line',
      description:
          'Open a route for your piece or break a defensive connection.',
      lesson: 'Clearance opens a route; interference breaks one.',
      themeIds: ['clearance', 'interference'],
      ratingMin: 1450,
      ratingMax: 1700,
      normalGroups: [
        PuzzleThemeGroup(themeIds: ['clearance'], count: 3),
        PuzzleThemeGroup(themeIds: ['interference'], count: 3),
      ],
    ),
    PuzzleStage(
      id: 19,
      title: 'The Unexpected Move',
      chapter: 'Advanced Calculation',
      skill: 'Find a quiet or in-between move',
      description:
          'The obvious move may not be the strongest; inspect the full candidate list.',
      lesson:
          'Strong calculation includes quiet moves and in-between moves that are easy to miss.',
      themeIds: ['quietMove', 'intermezzo', 'zugzwang'],
      ratingMin: 1500,
      ratingMax: 1750,
      normalGroups: [
        PuzzleThemeGroup(themeIds: ['quietMove'], count: 2),
        PuzzleThemeGroup(themeIds: ['intermezzo'], count: 2),
        PuzzleThemeGroup(themeIds: ['zugzwang'], count: 2),
      ],
    ),
    PuzzleStage(
      id: 20,
      title: 'The Final Trial',
      chapter: 'Advanced Calculation',
      skill: 'Recognize a motif without a label',
      description:
          'Read the position, choose a candidate move, and calculate the reply.',
      lesson: 'Train mixed patterns so you can recognize them in real games.',
      themeIds: [],
      ratingMin: 1100,
      ratingMax: 1850,
      normalGroups: [
        PuzzleThemeGroup(
          themeIds: ['mateIn1', 'mateIn2', 'backRankMate'],
          count: 1,
        ),
        PuzzleThemeGroup(themeIds: ['fork', 'pin', 'skewer'], count: 1),
        PuzzleThemeGroup(
          themeIds: ['discoveredAttack', 'capturingDefender'],
          count: 1,
        ),
        PuzzleThemeGroup(themeIds: ['defensiveMove', 'deflection'], count: 1),
        PuzzleThemeGroup(themeIds: ['promotion', 'sacrifice'], count: 1),
        PuzzleThemeGroup(
          themeIds: ['quietMove', 'intermezzo', 'zugzwang'],
          count: 1,
        ),
      ],
    ),
  ];

  static PuzzleStage? byId(int id) {
    for (final stage in all) {
      if (stage.id == id) return stage;
    }
    return null;
  }
}
