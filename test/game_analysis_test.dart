import 'package:chessmemo/models/chess_game.dart';
import 'package:chessmemo/models/game_analysis.dart';
import 'package:chessmemo/services/opening_book.dart';
import 'package:chessmemo/services/pgn_parser.dart';
import 'package:chessmemo/widgets/game_mode_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

ChessGame gameWithTimeControl(String timeControl) => ChessGame(
  white: 'White',
  black: 'Black',
  result: '*',
  date: 'Unknown date',
  event: 'Imported game',
  timeControl: timeControl,
  initialFen: 'start',
  positions: const [],
  moves: const [],
  rawPgn: '',
);

void main() {
  group('MoveQuality.fromWinChanceShift', () {
    test('uses the Lichess expected-score loss thresholds', () {
      expect(
        MoveQuality.fromWinChanceShift(
          hasBetterMove: true,
          isBestMove: true,
          before: 0.4,
          after: 0.39,
        ),
        MoveQuality.best,
      );
      expect(
        MoveQuality.fromWinChanceShift(
          hasBetterMove: true,
          isBestMove: false,
          before: 0.4,
          after: 0.301,
        ),
        MoveQuality.good,
      );
      expect(
        MoveQuality.fromWinChanceShift(
          hasBetterMove: true,
          isBestMove: false,
          before: 0.4,
          after: 0.3,
        ),
        MoveQuality.inaccuracy,
      );
      expect(
        MoveQuality.fromWinChanceShift(
          hasBetterMove: true,
          isBestMove: false,
          before: 0.4,
          after: 0.2,
        ),
        MoveQuality.mistake,
      );
      expect(
        MoveQuality.fromWinChanceShift(
          hasBetterMove: true,
          isBestMove: true,
          before: 0.4,
          after: 0.1,
        ),
        MoveQuality.blunder,
      );
    });

    test(
      'does not overrate small losses or invent a blunder without a best move',
      () {
        expect(
          MoveQuality.fromWinChanceShift(
            hasBetterMove: true,
            isBestMove: false,
            before: 0.9,
            after: 0.801,
          ),
          MoveQuality.good,
        );
        expect(
          MoveQuality.fromWinChanceShift(
            hasBetterMove: false,
            isBestMove: false,
            before: 0.6,
            after: -0.5,
          ),
          MoveQuality.good,
        );
      },
    );

    test('keeps special ratings selective and detects only missed wins', () {
      MoveQuality classify({
        bool isBookMove = false,
        bool isBrilliantMove = false,
        bool isGreatMove = false,
        bool isMiss = false,
        double before = 0.2,
        double after = 0.2,
      }) => MoveQuality.fromWinChanceShift(
        hasBetterMove: true,
        isBestMove: isBrilliantMove || isGreatMove,
        isBookMove: isBookMove,
        isBrilliantMove: isBrilliantMove,
        isGreatMove: isGreatMove,
        isMiss: isMiss,
        before: before,
        after: after,
      );

      expect(classify(isBookMove: true), MoveQuality.book);
      expect(classify(isBrilliantMove: true), MoveQuality.brilliant);
      expect(classify(isGreatMove: true), MoveQuality.great);
      expect(classify(isMiss: true, before: 0.9, after: 0.4), MoveQuality.miss);
      expect(
        classify(isMiss: true, before: 0.7, after: 0.39),
        MoveQuality.blunder,
      );
      expect(classify(before: 0.4, after: 0.39), MoveQuality.excellent);
    });

    test('does not call a lossy engine top move best or brilliant', () {
      expect(
        MoveQuality.fromWinChanceShift(
          hasBetterMove: true,
          isBestMove: true,
          isBrilliantMove: true,
          before: 0.9,
          after: 0.5,
        ),
        MoveQuality.blunder,
      );
    });

    test('does not call a played engine-best move a missed win', () {
      expect(
        MoveQuality.fromWinChanceShift(
          hasBetterMove: true,
          isBestMove: true,
          isMiss: true,
          before: 0.9,
          after: 0.4,
        ),
        MoveQuality.blunder,
      );
    });

    test(
      'does not assign special ratings when no engine move is available',
      () {
        expect(
          MoveQuality.fromWinChanceShift(
            hasBetterMove: false,
            isBestMove: true,
            isBookMove: true,
            isBrilliantMove: true,
            isGreatMove: true,
            before: 0.9,
            after: -0.9,
          ),
          MoveQuality.good,
        );
      },
    );
  });

  test('normalizes mate scores and bounds centipawn loss calculations', () {
    const mate = EngineEvaluation(
      whiteCentipawns: 99900,
      rawScore: 4,
      isMate: true,
      bestMove: 'a1a8',
      variation: ['a1a8'],
      depth: 18,
    );
    const largeAdvantage = EngineEvaluation(
      whiteCentipawns: 2400,
      rawScore: 2400,
      isMate: false,
      bestMove: 'a1a8',
      variation: ['a1a8'],
      depth: 18,
    );

    expect(mate.normalizedCentipawns, 1000);
    expect(largeAdvantage.normalizedCentipawns, 1000);
  });

  test('accuracy estimate falls smoothly with expected-score loss', () {
    final perfect = MoveAnalysis.estimateAccuracyFromWinChanceLoss(0);
    final smallLoss = MoveAnalysis.estimateAccuracyFromWinChanceLoss(0.02);
    final largeLoss = MoveAnalysis.estimateAccuracyFromWinChanceLoss(0.5);

    expect(perfect, 100);
    expect(smallLoss, lessThanOrEqualTo(perfect));
    expect(largeLoss, lessThan(smallLoss));
    expect(MoveAnalysis.estimateAccuracyFromWinChanceLoss(2), 0);
    expect(MoveAnalysis.estimateAccuracyFromWinChanceLoss(double.nan), 0);
  });

  test('converts engine evaluations to side-to-move winning chances', () {
    const equal = EngineEvaluation(
      whiteCentipawns: 0,
      rawScore: 0,
      isMate: false,
      bestMove: null,
      variation: [],
      depth: 12,
    );
    const whiteAdvantage = EngineEvaluation(
      whiteCentipawns: 400,
      rawScore: 400,
      isMate: false,
      bestMove: null,
      variation: [],
      depth: 12,
    );

    expect(equal.winningChances(true), closeTo(0, 0.0001));
    expect(whiteAdvantage.winningChances(true), greaterThan(0));
    expect(whiteAdvantage.winningChances(false), lessThan(0));
  });

  test('treats every forced mate as the same decisive win probability', () {
    const mateInOne = EngineEvaluation(
      whiteCentipawns: 99900,
      rawScore: 1,
      isMate: true,
      bestMove: 'a1a8',
      variation: ['a1a8'],
      depth: 20,
    );
    const mateInTen = EngineEvaluation(
      whiteCentipawns: 99000,
      rawScore: 10,
      isMate: true,
      bestMove: 'a1a8',
      variation: ['a1a8'],
      depth: 20,
    );
    const blackMateInThree = EngineEvaluation(
      whiteCentipawns: -99700,
      rawScore: -3,
      isMate: true,
      bestMove: 'a1a8',
      variation: ['a1a8'],
      depth: 20,
    );

    expect(
      mateInOne.winningChances(true),
      closeTo(mateInTen.winningChances(true), 0.000001),
    );
    expect(mateInOne.winningChances(true), greaterThan(0.95));
    expect(blackMateInThree.winningChances(true), lessThan(-0.95));
  });

  group('ChessGame game mode', () {
    test('retains the PGN time control for mode detection', () {
      const pgn = '''
[Event "Online game"]
[White "White"]
[Black "Black"]
[Result "*"]
[TimeControl "180+2"]

1. e4 e5 *
''';

      expect(const PgnParserService().parse(pgn).gameMode, 'blitz');
    });

    test('classifies estimated time including increment', () {
      expect(gameWithTimeControl('0+1').gameMode, 'bullet');
      expect(gameWithTimeControl('120+1').gameMode, 'bullet');
      expect(gameWithTimeControl('180+0').gameMode, 'blitz');
      expect(gameWithTimeControl('180+2').gameMode, 'blitz');
      expect(gameWithTimeControl('600+0').gameMode, 'rapid');
      expect(gameWithTimeControl('40/7200:3600').gameMode, 'rapid');
      expect(gameWithTimeControl('Unknown').gameMode, isNull);
    });

    testWidgets('shows the matching mode icon and handles unknown controls', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GameModeBadge(game: gameWithTimeControl('300+0')),
          ),
        ),
      );
      expect(find.text('Blitz'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: GameModeBadge(game: gameWithTimeControl('Unknown')),
          ),
        ),
      );
      expect(find.text('Unknown mode'), findsOneWidget);
      expect(find.byIcon(Icons.timer_outlined), findsOneWidget);
    });
  });

  test('opening book only rates known opening continuations', () {
    const book = OpeningBook();
    const theory = ['e4', 'e5', 'Nf3', 'Nc6', 'Bb5'];
    const offbook = ['e4', 'e5', 'a3'];

    expect(book.isBookMove(theory, 0), isTrue);
    expect(book.isBookMove(theory, 4), isTrue);
    expect(book.isBookMove(offbook, 2), isFalse);
    expect(book.isBookMove(theory, 5), isFalse);
  });
}
