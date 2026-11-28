import 'package:chessmemo/models/chess_game.dart';
import 'package:chessmemo/models/game_analysis.dart';
import 'package:chessmemo/models/lichess_accuracy.dart';
import 'package:chessmemo/services/move_rating.dart';
import 'package:chessmemo/services/opening_book.dart';
import 'package:chessmemo/services/pgn_parser.dart';
import 'package:chessmemo/services/stockfish_service.dart';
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
  group('Chess.com V2-like move classification', () {
    test('uses expected-points loss boundaries without rounding', () {
      expect(ChessComV2MoveClassifier.classifyBase(0), MoveQuality.best);
      expect(ChessComV2MoveClassifier.classifyBase(0.0001), MoveQuality.best);
      expect(
        ChessComV2MoveClassifier.classifyBase(0.0199),
        MoveQuality.excellent,
      );
      expect(ChessComV2MoveClassifier.classifyBase(0.02), MoveQuality.good);
      expect(ChessComV2MoveClassifier.classifyBase(0.0499), MoveQuality.good);
      expect(
        ChessComV2MoveClassifier.classifyBase(0.05),
        MoveQuality.inaccuracy,
      );
      expect(
        ChessComV2MoveClassifier.classifyBase(0.0999),
        MoveQuality.inaccuracy,
      );
      expect(ChessComV2MoveClassifier.classifyBase(0.10), MoveQuality.mistake);
      expect(
        ChessComV2MoveClassifier.classifyBase(0.1999),
        MoveQuality.mistake,
      );
      expect(ChessComV2MoveClassifier.classifyBase(0.20), MoveQuality.blunder);
      expect(ChessComV2MoveClassifier.classifyBase(1), MoveQuality.blunder);
    });

    test('invalid EP loss does not produce NaN-dependent behavior', () {
      expect(
        ChessComV2MoveClassifier.classifyBase(double.nan),
        MoveQuality.good,
      );
      expect(
        ChessComV2MoveClassifier.classifyBase(double.infinity),
        MoveQuality.good,
      );
    });
  });

  group('Lichess win percentage and move accuracy', () {
    test('normalizes centipawns, clamps extremes, and converts POV', () {
      expect(LichessAccuracy.winPercentFromWhiteCp(0), 50);
      expect(LichessAccuracy.winPercentFromWhiteCp(100), greaterThan(50));
      expect(LichessAccuracy.winPercentFromWhiteCp(-100), lessThan(50));
      expect(
        LichessAccuracy.winPercentFromWhiteCp(1000),
        closeTo(97.5447, 0.001),
      );
      expect(
        LichessAccuracy.winPercentFromWhiteCp(-1000),
        closeTo(2.4553, 0.001),
      );
      expect(
        LichessAccuracy.winPercentFromWhiteCp(5000),
        LichessAccuracy.winPercentFromWhiteCp(1000),
      );
      const evaluation = EngineEvaluation(
        whiteCentipawns: 250,
        rawScore: 250,
        isMate: false,
        bestMove: null,
        variation: [],
        depth: 10,
      );
      expect(
        evaluation.winPercent(false),
        closeTo(100 - evaluation.winPercent(true), 0.000001),
      );
    });

    test('returns full accuracy for equal or improved positions', () {
      expect(LichessAccuracy.moveAccuracy(50, 50), 100);
      expect(LichessAccuracy.moveAccuracy(45, 50), 100);
    });

    test('larger percentage-point losses reduce move accuracy', () {
      final smallLoss = LichessAccuracy.moveAccuracy(60, 55);
      final largeLoss = LichessAccuracy.moveAccuracy(60, 30);
      expect(smallLoss, lessThan(100));
      expect(largeLoss, lessThan(smallLoss));
      expect(LichessAccuracy.moveAccuracy(double.nan, 40), 0);
    });
  });

  group('Lichess game accuracy', () {
    test('uses volatility-weighted and harmonic means per color', () {
      const positions = [50.0, 30.0, 40.0, 45.0, 50.0];
      const movers = [true, false, true, false];
      final white = LichessAccuracy.gameAccuracy(
        whiteWinPercents: positions,
        moverIsWhite: movers,
        forWhite: true,
      );
      final black = LichessAccuracy.gameAccuracy(
        whiteWinPercents: positions,
        moverIsWhite: movers,
        forWhite: false,
      );
      final whiteMoveAccuracies = [
        LichessAccuracy.moveAccuracy(50, 30),
        LichessAccuracy.moveAccuracy(40, 45),
      ];

      expect(white, isNotNull);
      expect(black, isNotNull);
      expect(white, inInclusiveRange(0, 100));
      expect(black, inInclusiveRange(0, 100));
      expect(
        white,
        isNot(
          closeTo(
            whiteMoveAccuracies.reduce((a, b) => a + b) /
                whiteMoveAccuracies.length,
            0.0001,
          ),
        ),
      );
    });

    test('handles short and long game windows deterministically', () {
      for (final plies in [1, 10, 20, 80, 100]) {
        expect(
          LichessAccuracy.windowSizeForPlyCount(plies),
          inInclusiveRange(2, 8),
        );
        final positions = List<double?>.filled(plies + 1, 50);
        final movers = List<bool>.generate(plies, (index) => index.isEven);
        for (final forWhite in [true, false]) {
          expect(
            LichessAccuracy.gameAccuracy(
              whiteWinPercents: positions,
              moverIsWhite: movers,
              forWhite: forWhite,
            ),
            movers.contains(forWhite) ? closeTo(100, 0.000001) : isNull,
          );
        }
      }
      expect(LichessAccuracy.windowSizeForPlyCount(1), 2);
      expect(LichessAccuracy.windowSizeForPlyCount(20), 2);
      expect(LichessAccuracy.windowSizeForPlyCount(80), 8);
      expect(LichessAccuracy.windowSizeForPlyCount(100), 8);
    });

    test('does not turn missing evaluations into zero-valued positions', () {
      expect(
        LichessAccuracy.gameAccuracy(
          whiteWinPercents: const [50, null, 60],
          moverIsWhite: const [true, false],
          forWhite: true,
        ),
        isNull,
      );
      expect(
        LichessAccuracy.gameAccuracy(
          whiteWinPercents: const [50],
          moverIsWhite: const [],
          forWhite: true,
        ),
        isNull,
      );
    });
  });

  group('Expected points proxy', () {
    const estimator = LichessExpectedScoreProxy();

    test('is monotonic, bounded, and honestly marked as a fallback', () {
      ExpectedPointsResult estimate(int cp) => estimator.estimate(
        whiteCentipawns: cp,
        forWhite: true,
        playerElo: 1800,
        opponentElo: 1800,
        timeControl: '600+0',
        ply: 12,
      );

      final even = estimate(0);
      final positive = estimate(250);
      expect(even.expectedPoints, 0.5);
      expect(positive.expectedPoints, greaterThan(even.expectedPoints));
      expect(estimate(-250).expectedPoints, lessThan(even.expectedPoints));
      expect(estimate(3000).expectedPoints, inInclusiveRange(0, 1));
      expect(even.modelId, 'lichess-win-percent-proxy-v1');
      expect(even.isRatingAware, isFalse);
      expect(even.isFallback, isTrue);
    });

    test('uses terminal checkmate as a decisive result', () {
      final whiteWin = estimator.estimate(
        whiteCentipawns: 100000,
        forWhite: true,
        playerElo: null,
        opponentElo: null,
        timeControl: null,
        ply: 20,
        isTerminalMate: true,
      );
      final blackLoss = estimator.estimate(
        whiteCentipawns: 100000,
        forWhite: false,
        playerElo: null,
        opponentElo: null,
        timeControl: null,
        ply: 20,
        isTerminalMate: true,
      );
      expect(whiteWin.expectedPoints, 1);
      expect(blackLoss.expectedPoints, 0);

      final draw = estimator.estimate(
        whiteCentipawns: 0,
        forWhite: false,
        playerElo: null,
        opponentElo: null,
        timeControl: null,
        ply: 40,
        isTerminalDraw: true,
      );
      expect(draw.expectedPoints, 0.5);
    });
  });

  group('Special move heuristics', () {
    test('a top move alone is not enough for Brilliant or Great', () {
      expect(
        SpecialMoveDetector.isBrilliant(
          expectedPointsLost: 0,
          isEngineTopMove: true,
          isConfirmedSacrifice: false,
          expectedPointsBefore: 0.5,
          expectedPointsAfter: 0.5,
        ),
        isFalse,
      );
      expect(
        SpecialMoveDetector.isGreat(
          expectedPointsLost: 0,
          bestCandidateExpectedPoints: 0.5,
          alternativeExpectedPoints: null,
        ),
        isFalse,
      );
    });

    group('Mate move classification', () {
      test('uses the documented mate-created score thresholds', () {
        expect(MateMoveClassifier.mateCreated(-1000), MoveQuality.inaccuracy);
        expect(MateMoveClassifier.mateCreated(-800), MoveQuality.mistake);
        expect(MateMoveClassifier.mateCreated(-700), MoveQuality.blunder);
        expect(MateMoveClassifier.mateCreated(0), MoveQuality.blunder);
      });

      test('uses the documented mate-lost score thresholds', () {
        expect(MateMoveClassifier.mateLost(1000), MoveQuality.inaccuracy);
        expect(MateMoveClassifier.mateLost(800), MoveQuality.mistake);
        expect(MateMoveClassifier.mateLost(700), MoveQuality.blunder);
        expect(MateMoveClassifier.mateLost(0), MoveQuality.blunder);
      });

      test('detects mate transitions from the moving player perspective', () {
        const whiteCanMate = EngineEvaluation(
          whiteCentipawns: 99900,
          rawScore: 3,
          isMate: true,
          bestMove: 'a1a8',
          variation: ['a1a8'],
          depth: 20,
        );
        const whiteStillBetter = EngineEvaluation(
          whiteCentipawns: 900,
          rawScore: 900,
          isMate: false,
          bestMove: 'a1a8',
          variation: ['a1a8'],
          depth: 20,
        );
        const blackCanMate = EngineEvaluation(
          whiteCentipawns: -99900,
          rawScore: -3,
          isMate: true,
          bestMove: 'h8h1',
          variation: ['h8h1'],
          depth: 20,
        );
        const blackStillBetter = EngineEvaluation(
          whiteCentipawns: -900,
          rawScore: -900,
          isMate: false,
          bestMove: 'h8h1',
          variation: ['h8h1'],
          depth: 20,
        );
        const equal = EngineEvaluation(
          whiteCentipawns: 0,
          rawScore: 0,
          isMate: false,
          bestMove: null,
          variation: [],
          depth: 20,
        );
        const mateForBlack = EngineEvaluation(
          whiteCentipawns: -99900,
          rawScore: -2,
          isMate: true,
          bestMove: 'h8h1',
          variation: ['h8h1'],
          depth: 20,
        );
        const mateForWhite = EngineEvaluation(
          whiteCentipawns: 99900,
          rawScore: 2,
          isMate: true,
          bestMove: 'a1a8',
          variation: ['a1a8'],
          depth: 20,
        );

        expect(
          MateMoveClassifier.classifyTransition(
            before: whiteCanMate,
            after: whiteStillBetter,
            moverIsWhite: true,
          ),
          MoveQuality.mistake,
        );
        expect(
          MateMoveClassifier.classifyTransition(
            before: blackCanMate,
            after: blackStillBetter,
            moverIsWhite: false,
          ),
          MoveQuality.mistake,
        );
        expect(
          MateMoveClassifier.classifyTransition(
            before: equal,
            after: mateForBlack,
            moverIsWhite: true,
          ),
          MoveQuality.blunder,
        );
        expect(
          MateMoveClassifier.classifyTransition(
            before: equal,
            after: mateForWhite,
            moverIsWhite: false,
          ),
          MoveQuality.blunder,
        );
      });
    });

    test(
      'Brilliant requires near-best play, confirmed sacrifice and safety',
      () {
        final result = SpecialMoveDetector.isBrilliant(
          expectedPointsLost: 0.005,
          isEngineTopMove: true,
          isConfirmedSacrifice: true,
          expectedPointsBefore: 0.55,
          expectedPointsAfter: 0.52,
        );
        expect(result, isTrue);
        expect(
          SpecialMoveDetector.isBrilliant(
            expectedPointsLost: 0.005,
            isEngineTopMove: true,
            isConfirmedSacrifice: true,
            expectedPointsBefore: 0.8,
            expectedPointsAfter: 0.52,
          ),
          isFalse,
        );
      },
    );

    test(
      'Great requires a critical alternative gap; Miss needs an opportunity',
      () {
        expect(
          SpecialMoveDetector.isGreat(
            expectedPointsLost: 0.01,
            bestCandidateExpectedPoints: 0.56,
            alternativeExpectedPoints: 0.42,
          ),
          isTrue,
        );
        expect(
          SpecialMoveDetector.isMiss(
            isEngineTopMove: false,
            previousOpponentExpectedPointsLost: 0.08,
            expectedPointsBefore: 0.78,
            expectedPointsAfter: 0.50,
            expectedPointsLost: 0.28,
          ),
          isTrue,
        );
        expect(
          SpecialMoveDetector.isMiss(
            isEngineTopMove: false,
            previousOpponentExpectedPointsLost: 0.02,
            expectedPointsBefore: 0.78,
            expectedPointsAfter: 0.50,
            expectedPointsLost: 0.28,
          ),
          isFalse,
        );
      },
    );
  });

  test('normalizes mate and large centipawn scores', () {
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

  test('parses valid PGN Elo headers and rejects invalid ratings', () {
    const pgn = '''
[Event "Rating test"]
[White "White"]
[Black "Black"]
[WhiteElo "1842"]
[BlackElo "?"]
[Result "*"]

1. e4 e5 *
''';
    const invalidPgn = '''
[Event "Invalid rating"]
[White "White"]
[Black "Black"]
[WhiteElo "0"]
[BlackElo "9000"]
[Result "*"]

1. d4 d5 *
''';

    final game = const PgnParserService().parse(pgn);
    expect(game.whiteElo, 1842);
    expect(game.blackElo, isNull);
    final invalid = const PgnParserService().parse(invalidPgn);
    expect(invalid.whiteElo, isNull);
    expect(invalid.blackElo, isNull);
  });

  test('builds UCI position commands with full game history', () {
    const initialFen =
        'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';
    expect(
      StockfishService.positionCommand(
        fen: 'current-fen',
        initialFen: initialFen,
        historyMoves: const ['e2e4', 'e7e5', 'g1f3'],
      ),
      'position fen $initialFen moves e2e4 e7e5 g1f3',
    );
    expect(
      StockfishService.positionCommand(fen: initialFen),
      'position fen $initialFen',
    );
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
    expect(OpeningBook.sourceDescription, contains('limited'));
  });
}
