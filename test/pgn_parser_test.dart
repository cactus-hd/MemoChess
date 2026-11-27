import 'package:flutter_test/flutter_test.dart';
import 'package:chessmemo/services/pgn_parser.dart';

void main() {
  const pgn = '''[Event "Parser test"]
[White "White Player"]
[Black "Black Player"]
[Result "*"]

1. e4 e5 2. Nf3 Nc6 3. Bb5 a6 4. Ba4 Nf6 5. O-O Be7 *''';

  test('parses a standard PGN mainline and stores every intermediate FEN', () {
    final game = const PgnParserService().parse(pgn);

    expect(game.white, 'White Player');
    expect(game.black, 'Black Player');
    expect(game.moves.length, 10);
    expect(game.positions.length, game.moves.length + 1);
    expect(game.moves.last.san, 'Be7');
    expect(game.moves[8].san, 'O-O');
  });

  test('rejects an empty PGN', () {
    expect(
      () => const PgnParserService().parse('  '),
      throwsA(isA<FormatException>()),
    );
  });
}
