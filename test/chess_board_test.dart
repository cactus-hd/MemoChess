import 'package:chessmemo/widgets/chess_board.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a move rating badge is attached to the destination square', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              child: ChessBoard(
                fen:
                    'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e3 0 1',
                boardAsset: 'assets/boards/green.png',
                pieceSet: 'main',
                lastMove: 'e2e4',
                moveRatingAsset: 'assets/move_ratings/blunder.png',
                moveRatingLabel: 'Blunder',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.image(const AssetImage('assets/pieces/main/wk.png')),
      findsOneWidget,
    );
    expect(find.byTooltip('Blunder'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a captured piece fades as the moving piece reaches its square', (
    tester,
  ) async {
    const before =
        'rnbqkbnr/pppp1ppp/8/3p4/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2';
    const after = 'rnbqkbnr/pppp1ppp/8/3P4/8/8/PPPP1PPP/RNBQKBNR b KQkq - 0 2';

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              child: ChessBoard(
                fen: before,
                boardAsset: 'assets/boards/green.png',
                pieceSet: 'main',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              child: ChessBoard(
                fen: after,
                boardAsset: 'assets/boards/green.png',
                pieceSet: 'main',
                lastMove: 'e4d5',
                transitionFromFen: before,
                animatedMove: 'e4d5',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(Opacity), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(Opacity), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('interactive board maps taps to the correct square when flipped', (
    tester,
  ) async {
    String? tappedSquare;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              child: ChessBoard(
                fen: '8/8/8/8/8/8/8/4k2K b - - 0 1',
                boardAsset: 'assets/boards/green.png',
                pieceSet: 'main',
                flipped: true,
                selectedSquare: 'e8',
                legalTargets: const ['e7'],
                onSquareTap: (square) => tappedSquare = square,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final boardRect = tester.getRect(find.byType(ChessBoard));
    final cell = boardRect.width / 8;
    await tester.tapAt(boardRect.topLeft + Offset(cell / 2, cell / 2));
    expect(tappedSquare, 'h1');
    expect(tester.takeException(), isNull);
  });
}
