import 'package:dartchess/dartchess.dart';

class PuzzleRecord {
  const PuzzleRecord({
    required this.id,
    required this.stageId,
    required this.isBoss,
    required this.rawFen,
    required this.startFen,
    required this.initialForcedMove,
    required this.solutionMoves,
    required this.solutionSan,
    required this.solverSide,
    required this.rating,
    required this.themeIds,
    required this.originalGameUrl,
  });

  factory PuzzleRecord.fromJson(Map<String, Object?> json) {
    final id = json['id'];
    final stageId = json['stageId'];
    final rawFen = json['rawFen'];
    final rawMoves = json['moves'];
    final rating = json['rating'];
    final rawThemes = json['themeIds'];
    final role = json['role'];
    if (id is! String ||
        stageId is! int ||
        rawFen is! String ||
        rawMoves is! List ||
        rating is! int ||
        rawThemes is! List ||
        role is! String ||
        (role != 'puzzle' && role != 'boss')) {
      throw const FormatException(
        'Puzzle record has missing or invalid fields.',
      );
    }

    final moves = rawMoves
        .map((value) {
          if (value is! String) {
            throw const FormatException('Puzzle moves must be UCI strings.');
          }
          return value;
        })
        .toList(growable: false);
    final themes = rawThemes
        .map((value) {
          if (value is! String) {
            throw const FormatException('Puzzle themes must be strings.');
          }
          return value;
        })
        .toList(growable: false);
    if (moves.length < 2) {
      throw FormatException(
        'Puzzle $id is missing its forced or solution move.',
      );
    }

    try {
      Position position = Chess.fromSetup(Setup.parseFen(rawFen));
      final forcedMove = Move.parse(moves.first);
      if (forcedMove == null || !position.isLegal(forcedMove)) {
        throw FormatException('Puzzle $id has an illegal forced move.');
      }
      position = position.makeSan(forcedMove).$1;
      final startFen = position.fen;
      final solverSide = position.turn;
      final solutionMoves = <String>[];
      final solutionSan = <String>[];

      for (final encodedMove in moves.skip(1)) {
        final move = Move.parse(encodedMove);
        if (move == null || !position.isLegal(move)) {
          throw FormatException(
            'Puzzle $id has an illegal solution move: $encodedMove.',
          );
        }
        final result = position.makeSan(move);
        solutionMoves.add(move.uci);
        solutionSan.add(result.$2);
        position = result.$1;
      }

      return PuzzleRecord(
        id: id,
        stageId: stageId,
        isBoss: role == 'boss',
        rawFen: rawFen,
        startFen: startFen,
        initialForcedMove: forcedMove.uci,
        solutionMoves: List.unmodifiable(solutionMoves),
        solutionSan: List.unmodifiable(solutionSan),
        solverSide: solverSide,
        rating: rating,
        themeIds: List.unmodifiable(themes),
        originalGameUrl:
            json['gameUrl'] is String ? json['gameUrl']! as String : '',
      );
    } on FormatException {
      rethrow;
    } on StateError catch (error) {
      throw FormatException('Puzzle $id could not be normalized: $error');
    }
  }

  final String id;
  final int stageId;
  final bool isBoss;
  final String rawFen;
  final String startFen;
  final String initialForcedMove;
  final List<String> solutionMoves;
  final List<String> solutionSan;
  final Side solverSide;
  final int rating;
  final List<String> themeIds;
  final String originalGameUrl;
}
