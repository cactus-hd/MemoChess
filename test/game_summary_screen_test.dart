import 'package:chessmemo/models/chess_game.dart';
import 'package:chessmemo/models/coach.dart';
import 'package:chessmemo/models/game_analysis.dart';
import 'package:chessmemo/screens/game_summary_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('game summary shows accuracy, move ratings and starts review', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const move = ChessMove(
      san: 'e4',
      uci: 'e2e4',
      fenBefore: 'start',
      fenAfter: 'after',
      isWhite: true,
      moveNumber: 1,
    );
    const before = EngineEvaluation(
      whiteCentipawns: 25,
      rawScore: 25,
      isMate: false,
      bestMove: 'e2e4',
      variation: ['e2e4'],
      depth: 18,
    );
    const after = EngineEvaluation(
      whiteCentipawns: 20,
      rawScore: 20,
      isMate: false,
      bestMove: 'e7e5',
      variation: ['e7e5'],
      depth: 18,
    );
    const game = ChessGame(
      white: 'White player',
      black: 'Black player',
      result: '1-0',
      date: '2026.11.27',
      event: 'Test match',
      timeControl: '300+0',
      initialFen: 'start',
      positions: ['start', 'after'],
      moves: [move],
      rawPgn: '',
    );
    const moveAnalysis = MoveAnalysis(
      move: move,
      quality: MoveQuality.best,
      centipawnLoss: 0,
      bestMove: 'e2e4',
      bestMoveSan: 'e4',
      bestLineSan: ['e4'],
      before: before,
      after: after,
      accuracyEstimate: 100,
    );
    const report = AnalysisReport(
      game: game,
      evaluations: [before, after],
      moveAnalyses: [moveAnalysis],
      analysisTime: Duration.zero,
    );

    int? startedAtPly;
    await tester.pumpWidget(
      MaterialApp(
        home: GameSummaryScreen(
          report: report,
          coach: Coach.all.first,
          initialPly: 0,
          onStartReview: (ply) => startedAtPly = ply,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Game Review'), findsOneWidget);
    expect(find.byType(GameSummaryScreen), findsOneWidget);
    expect(find.text('Start Review'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Players'),
      260,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Players'), findsOneWidget);
    expect(find.text('Accuracy'), findsOneWidget);
    expect(find.text('White player'), findsOneWidget);
    expect(find.text('Black player'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Move ratings'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Move ratings'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Start Review'));
    await tester.pump();
    expect(startedAtPly, 0);
    expect(tester.takeException(), isNull);
  });
}
