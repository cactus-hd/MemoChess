import 'package:dartchess/dartchess.dart';

import '../models/chess_game.dart';

class PgnParserService {
  const PgnParserService();

  ChessGame parse(String rawPgn) {
    final cleaned = rawPgn.trim();
    if (cleaned.isEmpty) {
      throw const FormatException('متن PGN خالی است.');
    }

    try {
      final parsedGames = PgnGame.parseMultiGamePgn(cleaned);
      if (parsedGames.isEmpty) {
        throw const FormatException('هیچ بازی معتبری در PGN پیدا نشد.');
      }
      if (parsedGames.length > 1) {
        throw const FormatException('در هر نوبت فقط یک بازی را وارد کن؛ فایل انتخابی چند بازی دارد.');
      }

      final parsed = parsedGames.first;
      final variant = (parsed.headers['Variant'] ?? 'Standard').toLowerCase();
      if (variant != 'standard' && variant != 'chess') {
        throw FormatException('فعلاً فقط شطرنج استاندارد پشتیبانی می‌شود؛ نوع بازی: $variant');
      }

      var position = PgnGame.startingPosition(parsed.headers);
      final initialFen = position.fen;
      final positions = <String>[initialFen];
      final moves = <ChessMove>[];
      final nodes = parsed.moves.mainline().toList(growable: false);

      if (nodes.isEmpty) {
        throw const FormatException('هیچ حرکتی در این PGN وجود ندارد.');
      }

      for (var index = 0; index < nodes.length; index++) {
        final node = nodes[index];
        final move = position.parseSan(node.san);
        if (move == null) {
          throw FormatException('حرکت ${index + 1} (${node.san}) در این موقعیت قانونی نیست.');
        }

        final before = position;
        final sanResult = before.makeSan(move);
        final nextPosition = sanResult.$1;
        final comments = <String>[
          ...?node.startingComments,
          ...?node.comments,
        ];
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
      );
    } on FormatException {
      rethrow;
    } catch (error) {
      throw FormatException('PGN قابل خواندن نیست: $error');
    }
  }
}
