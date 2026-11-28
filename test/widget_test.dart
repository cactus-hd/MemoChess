import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:chessmemo/app.dart';
import 'package:chessmemo/widgets/chess_board.dart';

void main() {
  testWidgets('home preview smoothly advances through the sample game', (
    tester,
  ) async {
    await tester.pumpWidget(const ChessMemoApp(initialCoachId: 'gotham'));
    await tester.pumpAndSettle();

    final boardBefore = tester.widget<ChessBoard>(find.byType(ChessBoard));
    expect(boardBefore.animatedMove, isNull);

    await tester.pump(const Duration(seconds: 2));
    final boardAfter = tester.widget<ChessBoard>(find.byType(ChessBoard));

    expect(boardAfter.fen, isNot(boardBefore.fen));
    expect(boardAfter.animatedMove, 'e2e4');
    expect(boardAfter.transitionFromFen, boardBefore.fen);
    await tester.pump(const Duration(milliseconds: 350));
    expect(tester.takeException(), isNull);
  });

  testWidgets('home is English and opens the PGN import sheet', (tester) async {
    await tester.pumpWidget(const ChessMemoApp(initialCoachId: 'gotham'));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.locale, const Locale('en'));
    expect(find.text('Make your next move better.'), findsOneWidget);
    expect(find.text('Review a game'), findsOneWidget);
    expect(
      find.image(const AssetImage('assets/pieces/main/wk.png')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Review a game'));
    await tester.pumpAndSettle();

    expect(
      find.text('Paste a PGN from Chess.com or another chess site.'),
      findsOneWidget,
    );
    expect(find.text('Consistent on-device analysis'), findsOneWidget);
    expect(
      find.text(
<<<<<<< HEAD
        'Stockfish 19 · up to depth 18 · 600 ms/position · 3 lines · on device',
=======
        'Stockfish 19 · 8k quick / 20k targeted nodes · 1 line · on device',
>>>>>>> 461ef3975dea6801165e4d99c289b0d5edf83092
      ),
      findsOneWidget,
    );
    expect(find.text('Analyze game'), findsOneWidget);
    for (final option in ['Quick', 'Balanced', 'Deep', '1 line', '2 lines']) {
      expect(find.text(option), findsNothing);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('home exposes the active coach and coach selection', (
    tester,
  ) async {
    await tester.pumpWidget(const ChessMemoApp(initialCoachId: 'gotham'));
    await tester.pumpAndSettle();

    expect(find.text('Gotham Chess'), findsOneWidget);
    await tester.tap(find.byTooltip('Change coach'));
    await tester.pumpAndSettle();

    expect(find.text('Choose your coach'), findsOneWidget);
    expect(find.text('1 / 4'), findsOneWidget);
    expect(find.text('The Tactical Showman'), findsOneWidget);

    await tester.drag(find.text('Gotham Chess'), const Offset(-500, 0));
    await tester.pumpAndSettle();

    expect(find.text('2 / 4'), findsOneWidget);
    expect(find.text('The Creative Challenger'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home exposes the puzzle training entry point', (tester) async {
    await tester.pumpWidget(const ChessMemoApp(initialCoachId: 'gotham'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Puzzle training'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
