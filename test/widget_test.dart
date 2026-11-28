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
    expect(find.text('Analyze game'), findsOneWidget);
    BoxDecoration depthDecoration(String key) =>
        tester.widget<AnimatedContainer>(find.byKey(ValueKey(key))).decoration
            as BoxDecoration;
    final balancedBefore = depthDecoration('analysis-depth-Balanced');
    final deepBefore = depthDecoration('analysis-depth-Deep');

    await tester.tap(find.text('Deep'));
    await tester.pumpAndSettle();
    expect(
      depthDecoration('analysis-depth-Balanced'),
      isNot(equals(balancedBefore)),
    );
    expect(depthDecoration('analysis-depth-Deep'), isNot(equals(deepBefore)));

    final oneLineBefore =
        tester
                .widget<AnimatedContainer>(
                  find.byKey(const ValueKey('engine-lines-1')),
                )
                .decoration
            as BoxDecoration;
    final twoLinesBefore =
        tester
                .widget<AnimatedContainer>(
                  find.byKey(const ValueKey('engine-lines-2')),
                )
                .decoration
            as BoxDecoration;
    await tester.tap(find.text('2 lines'));
    await tester.pumpAndSettle();
    expect(
      (tester
              .widget<AnimatedContainer>(
                find.byKey(const ValueKey('engine-lines-1')),
              )
              .decoration
          as BoxDecoration),
      isNot(equals(oneLineBefore)),
    );
    expect(
      (tester
              .widget<AnimatedContainer>(
                find.byKey(const ValueKey('engine-lines-2')),
              )
              .decoration
          as BoxDecoration),
      isNot(equals(twoLinesBefore)),
    );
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
}
