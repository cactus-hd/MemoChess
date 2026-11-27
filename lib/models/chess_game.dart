class ChessMove {
  const ChessMove({
    required this.san,
    required this.uci,
    required this.fenBefore,
    required this.fenAfter,
    required this.isWhite,
    required this.moveNumber,
    this.comments = const [],
  });

  final String san;
  final String uci;
  final String fenBefore;
  final String fenAfter;
  final bool isWhite;
  final int moveNumber;
  final List<String> comments;
}

class ChessGame {
  const ChessGame({
    required this.white,
    required this.black,
    required this.result,
    required this.date,
    required this.event,
    required this.timeControl,
    required this.initialFen,
    required this.positions,
    required this.moves,
    required this.rawPgn,
  });

  final String white;
  final String black;
  final String result;
  final String date;
  final String event;
  final String timeControl;
  final String initialFen;
  /// Position FENs. The list always has moves.length + 1 elements.
  final List<String> positions;
  final List<ChessMove> moves;
  final String rawPgn;

  int get plyCount => moves.length;
  int get fullMoveCount => (moves.length + 1) ~/ 2;

  int? get initialTimeSeconds {
    final match = RegExp(r'^(\d+)').firstMatch(timeControl.trim());
    final seconds = int.tryParse(match?.group(1) ?? '');
    return seconds != null && seconds > 0 ? seconds : null;
  }

  String? get gameMode {
    final seconds = initialTimeSeconds;
    if (seconds == null) return null;
    if (seconds <= 120) return 'bullet';
    if (seconds < 600) return 'blitz';
    return 'rapid';
  }

  String? get gameModeLabel => switch (gameMode) {
        'bullet' => 'Bullet',
        'blitz' => 'Blitz',
        'rapid' => 'Rapid',
        _ => null,
      };

  String? get gameModeAsset => gameMode == null ? null : 'assets/game_modes/$gameMode.png';
}
