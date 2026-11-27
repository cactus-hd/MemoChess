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
      expect(message, isNot(contains('d5')));
      expect(message.split('.').length, lessThanOrEqualTo(3));
    }
  });

  test('best-move advice stays concise and avoids raw engine lines', () {
    final advice =
        Coach.all
            .map((coach) => commentary.bestMoveReason(coach, analysis))
            .toList();

    for (final message in advice) {
      expect(message, contains('d4'));
      expect(message, isNot(contains('cp')));
      expect(message, isNot(contains('d5')));
      expect(message.split('.').length, lessThanOrEqualTo(3));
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

  test('every coach has a bundled voice preview', () async {
    for (final coach in Coach.all) {
      expect(coach.voiceAsset, startsWith('assets/coach/voices/'));
      final voice = await rootBundle.load(coach.voiceAsset);
      expect(voice.lengthInBytes, greaterThan(0), reason: coach.name);
    }
  });
}
