import 'package:chessmemo/models/chess_game.dart';
import 'package:chessmemo/models/coach.dart';
import 'package:chessmemo/models/game_analysis.dart';
import 'package:chessmemo/services/coach_commentary.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const commentary = CoachCommentary();

  const move = ChessMove(
    san: 'Nf3',
    uci: 'g1f3',
    fenBefore: 'start',
    fenAfter: 'after',
    isWhite: true,
    moveNumber: 1,
  );
  const game = ChessGame(
    white: 'White',
    black: 'Black',
    result: '*',
    date: 'Unknown date',
    event: 'Imported game',
    timeControl: 'Unknown',
    initialFen: 'start',
    positions: ['start', 'after'],
    moves: [move],
    rawPgn: '',
  );
  const before = EngineEvaluation(
    whiteCentipawns: 35,
    rawScore: 35,
    isMate: false,
    bestMove: 'd2d4',
    variation: ['d2d4', 'd7d5', 'c2c4'],
    depth: 14,
  );
  const after = EngineEvaluation(
    whiteCentipawns: -40,
    rawScore: -40,
    isMate: false,
    bestMove: 'd7d5',
    variation: ['d7d5'],
    depth: 14,
  );
  const analysis = MoveAnalysis(
    move: move,
    quality: MoveQuality.mistake,
    centipawnLoss: 75,
    bestMove: 'd2d4',
    bestMoveSan: 'd4',
    bestLineSan: ['d4', 'd5', 'c4'],
    before: before,
    after: after,
    accuracyEstimate: 81,
  );

  test('each coach gives a distinct, position-specific explanation', () {
    final feedback =
        Coach.all.map((coach) => commentary.feedback(coach, analysis)).toList();

    expect(feedback.toSet(), hasLength(Coach.all.length));
    for (final message in feedback) {
      expect(message, contains('Nf3'));
      expect(message, contains('d4'));
      expect(message, isNot(contains('75 cp')));
      expect(message.length, lessThan(220));
    }
    expect(
      feedback.first,
      contains('slightly favorable range to the slightly unfavorable range'),
    );
    expect(feedback[2], contains('0.75 pawns'));
    expect(feedback[5], contains('Two routes'));
    expect(feedback[0], startsWith('No excuses'));
    expect(feedback[1], contains('Uh-oh'));
    expect(feedback[2], contains('Snack emergency'));
    expect(feedback[3], contains('be firm'));
    expect(feedback[4], contains('Critical moment'));
    expect(feedback[6], contains('my dear'));
  });

  test(
    'every coach still has useful feedback when the engine line is empty',
    () {
      const withoutEngineLine = MoveAnalysis(
        move: move,
        quality: MoveQuality.inaccuracy,
        centipawnLoss: 30,
        bestMove: null,
        bestMoveSan: null,
        bestLineSan: [],
        before: before,
        after: after,
        accuracyEstimate: 92,
      );
      final feedback =
          Coach.all
              .map((coach) => commentary.feedback(coach, withoutEngineLine))
              .toList();

      expect(feedback.toSet(), hasLength(Coach.all.length));
      for (final message in feedback) {
        expect(message, contains('Nf3'));
        expect(message, isNot(contains('null')));
        expect(message, isNotEmpty);
      }
    },
  );

  test('positive move feedback stays specific to each coach', () {
    const bestMove = MoveAnalysis(
      move: move,
      quality: MoveQuality.best,
      centipawnLoss: 0,
      bestMove: 'g1f3',
      bestMoveSan: 'Nf3',
      bestLineSan: ['Nf3', 'd5', 'g3'],
      before: before,
      after: before,
      accuracyEstimate: 100,
    );
    final feedback =
        Coach.all.map((coach) => commentary.feedback(coach, bestMove)).toList();

    expect(feedback.toSet(), hasLength(Coach.all.length));
    for (final message in feedback) {
      expect(message, contains('Nf3'));
      expect(message, isNotEmpty);
      expect(message.length, lessThan(220));
    }
    expect(feedback[2], contains('0.00 pawns'));
    expect(feedback[0], startsWith('Good.'));
    expect(feedback[1], contains('Yesss'));
    expect(feedback[2], startsWith('Snack report'));
    expect(feedback[3], contains('meets the standard'));
    expect(feedback[4], contains('build an advantage'));
    expect(feedback[6], startsWith('Darling'));
  });

  test('best-move advice stays concise and avoids raw engine lines', () {
    final advice =
        Coach.all
            .map((coach) => commentary.bestMoveReason(coach, analysis))
            .toList();

    for (final message in advice) {
      expect(message, contains('d4'));
      expect(message, isNot(contains('cp')));
      expect(message.length, lessThan(220));
    }
    expect(advice[0], startsWith('No free pass'));
    expect(advice[1], contains('victory flap'));
    expect(advice[2], startsWith('Hungry verdict'));
    expect(advice[3], startsWith('I’ll be direct'));
    expect(advice[4], startsWith('Here’s the tactical point'));
    expect(advice[6], startsWith('A more graceful choice'));
  });

  test('best-move advice explains a forcing move without dumping the PV', () {
    final checkingMove = MoveAnalysis(
      move: move,
      quality: MoveQuality.mistake,
      centipawnLoss: 75,
      bestMove: 'h8h7',
      bestMoveSan: 'Qh7#',
      bestLineSan: const ['Qh7#', 'Kxh7'],
      before: before,
      after: after,
      accuracyEstimate: 60,
    );
    final advice = commentary.bestMoveReason(Coach.all.first, checkingMove);

    expect(advice, contains('Qh7#'));
    expect(advice, contains('checkmate'));
    expect(advice, isNot(contains('Kxh7')));
  });

  test('coach summaries focus on the largest swing in their own voice', () {
    final report = AnalysisReport(
      game: game,
      evaluations: const [before, after],
      moveAnalyses: const [analysis],
      analysisTime: Duration.zero,
    );
    final summaries =
        Coach.all.map((coach) => commentary.summary(coach, report)).toList();

    expect(summaries.toSet(), hasLength(Coach.all.length));
    for (final summary in summaries) {
      expect(summary, contains('Nf3'));
      expect(summary.length, lessThan(220));
    }
    expect(summaries[0], contains('No excuses'));
    expect(summaries[1], contains('tumble'));
    expect(summaries[2], contains('grab a snack'));
    expect(summaries[3], contains('I expect you'));
    expect(summaries[4], contains('calculate the reply'));
    expect(summaries[6], startsWith('Darling'));
  });

  test('every coach has a distinct summary when the game had no big swing', () {
    const steadyMove = MoveAnalysis(
      move: move,
      quality: MoveQuality.best,
      centipawnLoss: 0,
      bestMove: 'g1f3',
      bestMoveSan: 'Nf3',
      bestLineSan: ['Nf3'],
      before: before,
      after: before,
      accuracyEstimate: 100,
    );
    final report = AnalysisReport(
      game: game,
      evaluations: const [before, before],
      moveAnalyses: const [steadyMove],
      analysisTime: Duration.zero,
    );
    final summaries =
        Coach.all.map((coach) => commentary.summary(coach, report)).toList();

    expect(summaries.toSet(), hasLength(Coach.all.length));
    for (final summary in summaries) {
      expect(summary, isNotEmpty);
      expect(summary.length, lessThan(220));
    }
  });

  test('new coaches have unique identities and bundled character art', () {
    final ids = Coach.all.map((coach) => coach.id).toSet();

    expect(ids, containsAll(['gotham', 'gugugulab', 'ms_wilson']));
    expect(ids, hasLength(Coach.all.length));
    expect(
      Coach.all
          .where((coach) => ids.contains(coach.id))
          .every((coach) => coach.asset.startsWith('assets/coach/')),
      isTrue,
    );
  });

  test('coach profiles clearly identify their requested personalities', () {
    expect(Coach.byId('bob')!.style, contains('Strict'));
    expect(Coach.byId('nilla')!.style, contains('strict'));
    expect(Coach.byId('khook')!.style, contains('goofy'));
    expect(Coach.byId('peanut')!.style, contains('hungry'));
    expect(Coach.byId('gotham')!.style, contains('tactical'));
    expect(Coach.byId('ms_wilson')!.style, contains('romantic'));
  });

  test('every coach has a bundled voice preview', () async {
    for (final coach in Coach.all) {
      expect(coach.voiceAsset, startsWith('assets/coach/voices/'));
      final voice = await rootBundle.load(coach.voiceAsset);
      expect(voice.lengthInBytes, greaterThan(0), reason: coach.name);
    }
  });
}
