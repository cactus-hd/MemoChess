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
}
