abstract interface class OpeningMoveProvider {
  bool isBookMove(List<String> sanMoves, int ply);
}

class OpeningBook implements OpeningMoveProvider {
  const OpeningBook();

  static const sourceDescription = 'Curated offline lines; limited coverage';

  /// Matches a small curated set of SAN lines, not a complete opening database.
  static const _bookLines = [
    'e4 e5 Nf3 Nc6 Bc4 Bc5',
    'e4 e5 Nf3 Nc6 Bc4 Nf6',
    'e4 e5 Nf3 Nc6 Bb5 a6 Ba4 Nf6 O-O Be7',
    'e4 e5 Nf3 Nc6 Bb5 a6 Ba4 Nf6 O-O Nxe4',
    'e4 e5 Nf3 Nc6 Bb5 f5',
    'e4 e5 Nf3 Nf6',
    'e4 e5 Nc3 Nf6',
    'e4 c5 Nf3 d6 d4 cxd4 Nxd4 Nf6 Nc3 a6',
    'e4 c5 Nf3 Nc6 d4 cxd4 Nxd4',
    'e4 c5 c3 d5',
    'e4 e6 d4 d5 Nc3 Nf6',
    'e4 e6 d4 d5 Nc3 Bb4',
    'e4 c6 d4 d5 Nc3 dxe4 Nxe4 Bf5',
    'e4 c6 d4 d5 e5 Bf5',
    'e4 d5 exd5 Qxd5 Nc3 Qa5',
    'e4 d6 d4 Nf6 Nc3 g6',
    'e4 Nf6 e5 Nd5 d4 d6',
    'd4 d5 c4 e6 Nc3 Nf6',
    'd4 d5 c4 c6 Nf3 Nf6 Nc3',
    'd4 Nf6 c4 g6 Nc3 Bg7 e4 d6',
    'd4 Nf6 c4 e6 Nc3 Bb4 e3',
    'd4 Nf6 Nf3 g6 c4 Bg7 Nc3 O-O',
    'd4 d5 Bf4 Nf6 e3 e6',
    'c4 e5 Nc3 Nf6 g3 d5',
    'c4 c5 Nc3 Nc6 g3 g6 Bg2 Bg7',
    'c4 e5 Nc3 Bb4',
    'Nf3 d5 g3 c5 Bg2 Nc6',
    'b3 e5 Bb2 Nc6 e3 Nf6',
  ];

  static final _bookPrefixes = <String>{
    for (final line in _bookLines) ..._prefixesFor(line),
  };

  @override
  bool isBookMove(List<String> sanMoves, int ply) {
    if (ply < 0 || ply >= sanMoves.length) return false;
    return _bookPrefixes.contains(sanMoves.take(ply + 1).join(' '));
  }

  static Iterable<String> _prefixesFor(String line) {
    final moves = line.split(' ');
    return [
      for (var count = 1; count <= moves.length; count++)
        moves.take(count).join(' '),
    ];
  }
}
