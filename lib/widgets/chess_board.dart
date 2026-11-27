import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class ChessBoard extends StatelessWidget {
  const ChessBoard({
    super.key,
    required this.fen,
    required this.boardAsset,
    required this.pieceSet,
    this.showCoordinates = true,
    this.lastMove,
    this.suggestedMove,
  });

  final String fen;
  final String boardAsset;
  final String pieceSet;
  final bool showCoordinates;
  final String? lastMove;
  final String? suggestedMove;

  @override
  Widget build(BuildContext context) {
    final pieces = _piecesFromFen(fen);
    final from =
        lastMove != null && lastMove!.length >= 4
            ? _squareIndex(lastMove!.substring(0, 2))
            : null;
    final to =
        lastMove != null && lastMove!.length >= 4
            ? _squareIndex(lastMove!.substring(2, 4))
            : null;
    final arrowFrom =
        suggestedMove != null && suggestedMove!.length >= 4
            ? _squareIndex(suggestedMove!.substring(0, 2))
            : null;
    final arrowTo =
        suggestedMove != null && suggestedMove!.length >= 4
            ? _squareIndex(suggestedMove!.substring(2, 4))
            : null;

    return AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFF6D543C),
            border: Border.all(color: AppColors.border, width: 1),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final side = constraints.maxWidth;
              final cell = side / 8;
              return Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    boardAsset,
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.medium,
                  ),
                  if (from != null)
                    _highlight(from, cell, const Color(0x7757C46F)),
                  if (to != null) _highlight(to, cell, const Color(0x7757C46F)),
                  if (arrowFrom != null && arrowTo != null)
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _MoveArrowPainter(
                          fromIndex: arrowFrom,
                          toIndex: arrowTo,
                        ),
                      ),
                    ),
                  ...pieces.map((piece) {
                    final file = piece.index % 8;
                    final row = piece.index ~/ 8;
                    return Positioned(
                      left: file * cell,
                      top: row * cell,
                      width: cell,
                      height: cell,
                      child: Padding(
                        padding: EdgeInsets.all(cell * 0.055),
                        child: Image.asset(
                          'assets/pieces/$pieceSet/${piece.side}${piece.symbol}.png',
                          fit: BoxFit.contain,
                          filterQuality:
                              pieceSet == '8qetl'
                                  ? FilterQuality.none
                                  : FilterQuality.medium,
                          errorBuilder:
                              (_, _, _) => Center(
                                child: Text(
                                  _fallbackGlyph(piece.side, piece.symbol),
                                  style: TextStyle(
                                    fontSize: cell * 0.72,
                                    color:
                                        piece.side == 'w'
                                            ? Colors.white
                                            : const Color(0xFF202020),
                                  ),
                                ),
                              ),
                        ),
                      ),
                    );
                  }),
                  if (showCoordinates)
                    ...List.generate(8, (row) {
                      return Positioned(
                        top: row * cell + 2,
                        left: 3,
                        child: Text(
                          '${8 - row}',
                          style: TextStyle(
                            fontSize: (cell * 0.15).clamp(8.0, 11.0).toDouble(),
                            fontWeight: FontWeight.w900,
                            color:
                                row.isEven
                                    ? const Color(0xFFF4E6D3)
                                    : const Color(0xFF2B3B2B),
                            shadows: const [
                              Shadow(color: Colors.black26, blurRadius: 2),
                            ],
                          ),
                        ),
                      );
                    }),
                  if (showCoordinates)
                    ...List.generate(8, (file) {
                      return Positioned(
                        bottom: 1,
                        left: file * cell + 4,
                        child: Text(
                          'abcdefgh'[file],
                          style: TextStyle(
                            fontSize: (cell * 0.15).clamp(8.0, 11.0).toDouble(),
                            fontWeight: FontWeight.w900,
                            color:
                                file.isOdd
                                    ? const Color(0xFF2B3B2B)
                                    : const Color(0xFFF4E6D3),
                            shadows: const [
                              Shadow(color: Colors.black26, blurRadius: 2),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _highlight(int index, double cell, Color color) {
    final file = index % 8;
    final row = index ~/ 8;
    return Positioned(
      left: file * cell,
      top: row * cell,
      width: cell,
      height: cell,
      child: ColoredBox(color: color),
    );
  }

  List<_BoardPiece> _piecesFromFen(String fen) {
    final placement = fen.trim().split(RegExp(r'\s+')).first;
    final rows = placement.split('/');
    final pieces = <_BoardPiece>[];
    if (rows.length != 8) return pieces;

    for (var row = 0; row < 8; row++) {
      var file = 0;
      for (final char in rows[row].split('')) {
        final empty = int.tryParse(char);
        if (empty != null) {
          file += empty;
          continue;
        }
        if (file >= 8) continue;
        pieces.add(
          _BoardPiece(
            index: row * 8 + file,
            side: char == char.toUpperCase() ? 'w' : 'b',
            symbol: char.toLowerCase(),
          ),
        );
        file++;
      }
    }
    return pieces;
  }

  int? _squareIndex(String square) {
    if (square.length != 2) return null;
    final file = 'abcdefgh'.indexOf(square[0].toLowerCase());
    final rank = int.tryParse(square[1]);
    if (file < 0 || rank == null || rank < 1 || rank > 8) return null;
    return (8 - rank) * 8 + file;
  }

  String _fallbackGlyph(String side, String piece) {
    const white = {'k': '♔', 'q': '♕', 'r': '♖', 'b': '♗', 'n': '♘', 'p': '♙'};
    const black = {'k': '♚', 'q': '♛', 'r': '♜', 'b': '♝', 'n': '♞', 'p': '♟'};
    return (side == 'w' ? white : black)[piece] ?? '?';
  }
}

class _BoardPiece {
  const _BoardPiece({
    required this.index,
    required this.side,
    required this.symbol,
  });
  final int index;
  final String side;
  final String symbol;
}

class _MoveArrowPainter extends CustomPainter {
  const _MoveArrowPainter({required this.fromIndex, required this.toIndex});

  final int fromIndex;
  final int toIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (fromIndex == toIndex) return;
    final cell = size.width / 8;
    Offset center(int index) =>
        Offset((index % 8 + 0.5) * cell, (index ~/ 8 + 0.5) * cell);
    final start = center(fromIndex);
    final end = center(toIndex);
    final delta = end - start;
    final length = delta.distance;
    if (length == 0) return;
    final direction = delta / length;
    final adjustedEnd = end - direction * (cell * 0.30);
    final paint =
        Paint()
          ..color = const Color(0xCC9D8CFF)
          ..strokeWidth = cell * 0.12
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;
    canvas.drawLine(start, adjustedEnd, paint);

    final headLength = cell * 0.28;
    final headWidth = cell * 0.22;
    final normal = Offset(-direction.dy, direction.dx);
    final tip = adjustedEnd + direction * (cell * 0.12);
    final base = adjustedEnd - direction * headLength;
    final arrow =
        Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(
            base.dx + normal.dx * headWidth,
            base.dy + normal.dy * headWidth,
          )
          ..lineTo(
            base.dx - normal.dx * headWidth,
            base.dy - normal.dy * headWidth,
          )
          ..close();
    canvas.drawPath(arrow, Paint()..color = const Color(0xDD9D8CFF));
  }

  @override
  bool shouldRepaint(covariant _MoveArrowPainter oldDelegate) =>
      oldDelegate.fromIndex != fromIndex || oldDelegate.toIndex != toIndex;
}
