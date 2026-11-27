import 'package:chessmemo/models/chess_game.dart';
import 'package:chessmemo/models/game_analysis.dart';
import 'package:chessmemo/widgets/review_move_timeline.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('timeline scrolls the selected move into view', (tester) async {
    var selectedPly = 0;
    late StateSetter updateParent;
    final moves = List.generate(
      40,
      (index) => MoveAnalysis(
        move: ChessMove(
          san: index.isEven ? 'Nf3' : 'Nf6',
          uci: index.isEven ? 'g1f3' : 'g8f6',
          fenBefore: 'before',
          fenAfter: 'after',
          isWhite: index.isEven,
          moveNumber: index ~/ 2 + 1,
        ),
        quality: MoveQuality.good,
        centipawnLoss: 12,
        bestMove: 'g1f3',
        bestMoveSan: 'Nf3',
        bestLineSan: const ['Nf3', 'Nf6'],
        before: const EngineEvaluation(
          whiteCentipawns: 20,
          rawScore: 20,
          isMate: false,
          bestMove: 'g1f3',
          variation: ['g1f3'],
          depth: 12,
        ),
        after: const EngineEvaluation(
          whiteCentipawns: 8,
          rawScore: 8,
          isMate: false,
          bestMove: 'g8f6',
          variation: ['g8f6'],
          depth: 12,
        ),
        accuracyEstimate: 96,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              updateParent = setState;
              return SizedBox(
                width: 300,
                child: ReviewMoveTimeline(
                  moves: moves,
                  selectedPly: selectedPly,
                  onSelect: (ply) => setState(() => selectedPly = ply),
                ),
              );
            },
          ),
        ),
      ),
    );

    updateParent(() => selectedPly = 26);
    await tester.pumpAndSettle();

    final selectedMove = find.text('13... Nf6');
    expect(selectedMove, findsOneWidget);
    expect(tester.getTopLeft(selectedMove).dx, greaterThanOrEqualTo(0));
    expect(tester.getTopRight(selectedMove).dx, lessThanOrEqualTo(300));
    expect(tester.takeException(), isNull);
  });
}
