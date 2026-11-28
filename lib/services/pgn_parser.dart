import 'package:dartchess/dartchess.dart';

import '../models/chess_game.dart';

class PgnParserService {
  const PgnParserService();

  ChessGame parse(String rawPgn) {
    final cleaned = rawPgn.trim();
    if (cleaned.isEmpty) {
      throw const FormatException('Paste a PGN game to get started.');
    }

    try {
      final parsedGames = PgnGame.parseMultiGamePgn(cleaned);
      if (parsedGames.isEmpty) {
        throw const FormatException('No valid game was found in this PGN.');
      }
      if (parsedGames.length > 1) {
        throw const FormatException(
          'Import one game at a time. This PGN contains multiple games.',
        );
      }

      final parsed = parsedGames.first;
      final variant = (parsed.headers['Variant'] ?? 'Standard').toLowerCase();
      if (variant != 'standard' && variant != 'chess') {
        throw FormatException(
          'Only standard chess is supported. Found variant: $variant.',
        );
      }

      var position = PgnGame.startingPosition(parsed.headers);
      final initialFen = position.fen;
      final positions = <String>[initialFen];
      final moves = <ChessMove>[];
      final nodes = parsed.moves.mainline().toList(growable: false);

      if (nodes.isEmpty) {
        throw const FormatException('This PGN does not contain any moves.');
      }

      for (var index = 0; index < nodes.length; index++) {
        final node = nodes[index];
        final move = position.parseSan(node.san);
        if (move == null) {
          throw FormatException(
            'Move ${index + 1} (${node.san}) is illegal in this position.',
          );
        }

        final before = position;
        final sanResult = before.makeSan(move);
        final nextPosition = sanResult.$1;
        final comments = <String>[...?node.startingComments, ...?node.comments];
        moves.add(
          ChessMove(
            san: sanResult.$2,
            uci: move.uci,
            fenBefore: before.fen,
            fenAfter: nextPosition.fen,
            isWhite: before.turn == Side.white,
            moveNumber: before.fullmoves,
            comments: comments,
          ),
        );
        position = nextPosition;
        positions.add(position.fen);
      }

      return ChessGame(
        white: parsed.headers['White'] ?? 'White',
        black: parsed.headers['Black'] ?? 'Black',
        result: parsed.headers['Result'] ?? '*',
        date: parsed.headers['Date'] ?? 'Unknown date',
        event: parsed.headers['Event'] ?? 'Imported game',
        timeControl: parsed.headers['TimeControl'] ?? 'Unknown',
        initialFen: initialFen,
        positions: positions,
        moves: moves,
        rawPgn: cleaned,
        whiteElo: _parseElo(parsed.headers['WhiteElo']),
        blackElo: _parseElo(parsed.headers['BlackElo']),
        variant: parsed.headers['Variant'],
      );
    } on FormatException {
      rethrow;
    } catch (error) {
      throw FormatException('Could not read this PGN: $error');
    }
  }

  int? _parseElo(String? header) {
    final elo = int.tryParse(header?.trim() ?? '');
    if (elo == null || elo < 1 || elo > 4000) return null;
    return elo;
  }
}
