import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class ChessBoard extends StatefulWidget {
  const ChessBoard({
    super.key,
    required this.fen,
    required this.boardAsset,
    required this.pieceSet,
    this.showCoordinates = true,
    this.lastMove,
    this.suggestedMove,
    this.transitionFromFen,
    this.animatedMove,
    this.moveRatingAsset,
    this.moveRatingLabel,
    this.flipped = false,
    this.onSquareTap,
    this.selectedSquare,
    this.legalTargets = const [],
    this.clueSquare,
    this.wrongSquares = const {},
    this.cornerRadius = 12,
    this.showShadow = true,
    this.moveHighlightColor,
    this.suggestedMoveColor,
  });

  final String fen;
  final String boardAsset;
  final String pieceSet;
  final bool showCoordinates;
  final String? lastMove;
  final String? suggestedMove;
  final String? transitionFromFen;
  final String? animatedMove;
  final String? moveRatingAsset;
  final String? moveRatingLabel;
  final bool flipped;
  final ValueChanged<String>? onSquareTap;
  final String? selectedSquare;
  final List<String> legalTargets;
  final String? clueSquare;
  final Set<String> wrongSquares;
  final double cornerRadius;
  final bool showShadow;
  final Color? moveHighlightColor;
  final Color? suggestedMoveColor;

  @override
  State<ChessBoard> createState() => _ChessBoardState();
}

class _ChessBoardState extends State<ChessBoard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _moveController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 310),
  )..addStatusListener(_onAnimationStatus);
  List<_PieceMotion> _motions = const [];
  List<_CapturedPiece> _captures = const [];

  @override
  void didUpdateWidget(covariant ChessBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.fen != oldWidget.fen &&
        widget.animatedMove != null &&
        widget.transitionFromFen == oldWidget.fen) {
      _startMoveAnimation(oldWidget.fen, widget.fen, widget.animatedMove!);
    } else {
      _moveController.stop();
      _motions = const [];
      _captures = const [];
    }
  }

  @override
  void dispose() {
    _moveController.dispose();
    super.dispose();
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() {
        _motions = const [];
        _captures = const [];
      });
    }
  }

  void _startMoveAnimation(String previousFen, String nextFen, String uci) {
    if (uci.length < 4) return;
    final oldPieces = _piecesFromFen(previousFen);
    final newPieces = _piecesFromFen(nextFen);
    final from = _squareIndex(uci.substring(0, 2));
    final to = _squareIndex(uci.substring(2, 4));
    if (from == null || to == null) return;
    final movingPiece = oldPieces.where((piece) => piece.index == from);
    if (movingPiece.isEmpty) return;

    final motions = <_PieceMotion>[
      _PieceMotion(piece: movingPiece.first, fromIndex: from, toIndex: to),
    ];
    if (movingPiece.first.symbol == 'k' && (to % 8 - from % 8).abs() == 2) {
      final row = from ~/ 8;
      final rookFiles = switch ((from % 8, to % 8)) {
        (4, 6) => (7, 5),
        (4, 2) => (0, 3),
        (6, 4) => (5, 7),
        (2, 4) => (3, 0),
        _ => (null, null),
      };
      final rookFrom = rookFiles.$1 == null ? null : row * 8 + rookFiles.$1!;
      final rookTo = rookFiles.$2 == null ? null : row * 8 + rookFiles.$2!;
      final rook =
          rookFrom == null
              ? const <_BoardPiece>[]
              : oldPieces.where((piece) => piece.index == rookFrom);
      if (rookFrom != null &&
          rookTo != null &&
          rook.isNotEmpty &&
          rook.first.symbol == 'r') {
        motions.add(
          _PieceMotion(piece: rook.first, fromIndex: rookFrom, toIndex: rookTo),
        );
      }
    }

    if (newPieces.where((piece) => piece.index == to).isEmpty) return;
    _motions = motions;
    final captureIndex =
        oldPieces.any((piece) => piece.index == to)
            ? to
            : movingPiece.first.symbol == 'p' && from % 8 != to % 8
            ? (from ~/ 8) * 8 + to % 8
            : null;
    _captures =
        captureIndex == null
            ? const []
            : oldPieces
                .where((piece) => piece.index == captureIndex)
                .map(
                  (piece) => _CapturedPiece(piece: piece, index: captureIndex),
                )
                .toList(growable: false);
    _moveController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final pieces = _piecesFromFen(widget.fen);
    final from = _moveSquare(widget.lastMove, 0);
    final to = _moveSquare(widget.lastMove, 2);
    final arrowFrom = _moveSquare(widget.suggestedMove, 0);
    final arrowTo = _moveSquare(widget.suggestedMove, 2);
    final movingTargets = _motions.map((motion) => motion.toIndex).toSet();

    return AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.cornerRadius),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFF6D543C),
            border: widget.cornerRadius > 0
                ? Border.all(color: AppColors.border, width: 1)
                : null,
            boxShadow: widget.showShadow
                ? [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.10),
                      blurRadius: 18,
                      spreadRadius: 1,
                    ),
                  ]
                : const [],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final side = constraints.maxWidth;
              final cell = side / 8;
              return AnimatedBuilder(
                animation: _moveController,
                builder:
                    (context, _) => Stack(
                      fit: StackFit.expand,
                      children: [
                        Transform.rotate(
                          angle: widget.flipped ? math.pi : 0,
                          child: Image.asset(
                            widget.boardAsset,
                            fit: BoxFit.fill,
                            filterQuality: FilterQuality.medium,
                          ),
                        ),
                        if (from != null)
                          _highlight(from, cell, _lastMoveHighlightColor),
                        if (to != null)
                          _highlight(to, cell, _lastMoveHighlightColor),
                        if (arrowFrom != null && arrowTo != null)
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _MoveArrowPainter(
                                fromIndex: arrowFrom,
                                toIndex: arrowTo,
                                color: widget.suggestedMoveColor ??
                                    const Color(0xFF9D8CFF),
                              ),
                            ),
                          ),
                        if (widget.onSquareTap != null &&
                            widget.selectedSquare != null)
                          _squareOverlay(
                            widget.selectedSquare!,
                            cell,
                            AppColors.accent.withValues(alpha: 0.42),
                          ),
                        if (widget.onSquareTap != null &&
                            widget.clueSquare != null)
                          _squareOverlay(
                            widget.clueSquare!,
                            cell,
                            AppColors.blue.withValues(alpha: 0.38),
                          ),
                        if (widget.onSquareTap != null)
                          ...widget.wrongSquares.map(
                            (square) => _squareOverlay(
                              square,
                              cell,
                              AppColors.danger.withValues(alpha: 0.45),
                            ),
                          ),
                        ...pieces
                            .where(
                              (piece) => !movingTargets.contains(piece.index),
                            )
                            .map((piece) => _positionPiece(piece, cell)),
                        ..._captures.map(
                          (capture) => _capturedPiece(capture, cell),
                        ),
                        ..._motions.map((motion) => _movingPiece(motion, cell)),
                        if (widget.onSquareTap != null)
                          ..._legalTargetIndicators(pieces, cell),
                        if (to != null && widget.moveRatingAsset != null)
                          _moveRatingBadge(to, cell),
                        if (widget.showCoordinates) ..._coordinates(cell),
                        if (widget.onSquareTap != null)
                          Positioned.fill(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapUp: (details) {
                                final row =
                                    (details.localPosition.dy / cell)
                                        .floor()
                                        .clamp(0, 7)
                                        .toInt();
                                final file =
                                    (details.localPosition.dx / cell)
                                        .floor()
                                        .clamp(0, 7)
                                        .toInt();
                                final boardRow = widget.flipped ? 7 - row : row;
                                final boardFile =
                                    widget.flipped ? 7 - file : file;
                                widget.onSquareTap!(
                                  '${'abcdefgh'[boardFile]}${8 - boardRow}',
                                );
                              },
                            ),
                          ),
                      ],
                    ),
              );
            },
          ),
        ),
      ),
    );
  }

  Color get _lastMoveHighlightColor {
    final progress = _moveController.isAnimating ? _moveController.value : 1.0;
    final alpha = (74 + 48 * progress).round();
    final base = widget.moveHighlightColor ?? const Color(0xFF57C46F);
    return base.withValues(alpha: alpha / 255);
  }

  Widget _positionPiece(_BoardPiece piece, double cell) {
    final index = _displayIndex(piece.index);
    return Positioned(
      left: index % 8 * cell,
      top: index ~/ 8 * cell,
      width: cell,
      height: cell,
      child: _pieceImage(piece, cell),
    );
  }

  Widget _capturedPiece(_CapturedPiece capture, double cell) {
    final index = _displayIndex(capture.index);
    final progress = _moveController.value;
    return Positioned(
      left: index % 8 * cell,
      top: index ~/ 8 * cell,
      width: cell,
      height: cell,
      child: Opacity(
        opacity: (1 - progress).clamp(0.0, 1.0),
        child: Transform.scale(
          scale: 1 - progress * 0.18,
          child: _pieceImage(capture.piece, cell),
        ),
      ),
    );
  }

  Widget _movingPiece(_PieceMotion motion, double cell) {
    final progress = Curves.easeInOutCubic.transform(_moveController.value);
    final from = _displayIndex(motion.fromIndex);
    final to = _displayIndex(motion.toIndex);
    final file = (from % 8) + ((to % 8) - (from % 8)) * progress;
    final row = (from ~/ 8) + ((to ~/ 8) - (from ~/ 8)) * progress;
    return Positioned(
      left: file * cell,
      top: row * cell,
      width: cell,
      height: cell,
      child: _pieceImage(motion.piece, cell),
    );
  }

  Widget _moveRatingBadge(int index, double cell) {
    final size = (cell * 0.34).clamp(16.0, 27.0).toDouble();
    final scale =
        _moveController.isAnimating ? 0.84 + 0.16 * _moveController.value : 1.0;
    return Positioned(
      left: (index % 8 + 0.67) * cell - size / 2,
      top: (index ~/ 8 + 0.03) * cell - size / 2,
      width: size,
      height: size,
      child: Transform.scale(
        scale: scale,
        child: Tooltip(
          message: widget.moveRatingLabel ?? 'Move rating',
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface,
              border: Border.all(color: Colors.white, width: 1.5),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black45,
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(1),
              child: Image.asset(
                widget.moveRatingAsset!,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pieceImage(_BoardPiece piece, double cell) {
    return Padding(
      padding: EdgeInsets.all(cell * 0.055),
      child: Image.asset(
        'assets/pieces/${widget.pieceSet}/${piece.side}${piece.symbol}.png',
        fit: BoxFit.contain,
        filterQuality:
            widget.pieceSet == '8qetl'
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
    );
  }

  List<Widget> _coordinates(double cell) {
    return [
      ...List.generate(8, (row) {
        final rank = widget.flipped ? row + 1 : 8 - row;
        final lightSquare = (row.isEven);
        return Positioned(
          top: row * cell + 2,
          left: 3,
          child: Text(
            '$rank',
            style: TextStyle(
              fontSize: (cell * 0.15).clamp(8.0, 11.0).toDouble(),
              fontWeight: FontWeight.w900,
              color:
                  lightSquare
                      ? const Color(0xFFF4E6D3)
                      : const Color(0xFF2B3B2B),
              shadows: const [Shadow(color: Colors.black26, blurRadius: 2)],
            ),
          ),
        );
      }),
      ...List.generate(8, (file) {
        final displayFile = widget.flipped ? 7 - file : file;
        final lightSquare = (7 + file).isEven;
        return Positioned(
          bottom: 1,
          left: file * cell + 4,
          child: Text(
            'abcdefgh'[displayFile],
            style: TextStyle(
              fontSize: (cell * 0.15).clamp(8.0, 11.0).toDouble(),
              fontWeight: FontWeight.w900,
              color:
                  lightSquare
                      ? const Color(0xFFF4E6D3)
                      : const Color(0xFF2B3B2B),
              shadows: const [Shadow(color: Colors.black26, blurRadius: 2)],
            ),
          ),
        );
      }),
    ];
  }

  Widget _highlight(int index, double cell, Color color) {
    return Positioned(
      left: index % 8 * cell,
      top: index ~/ 8 * cell,
      width: cell,
      height: cell,
      child: ColoredBox(color: color),
    );
  }

  Widget _squareOverlay(String square, double cell, Color color) {
    final index = _squareIndex(square);
    if (index == null) return const SizedBox.shrink();
    return _highlight(_displayIndex(index), cell, color);
  }

  List<Widget> _legalTargetIndicators(List<_BoardPiece> pieces, double cell) {
    final indicators = <Widget>[];
    for (final square in widget.legalTargets) {
      final index = _squareIndex(square);
      if (index == null) continue;
      final displayIndex = _displayIndex(index);
      final occupied = pieces.any((piece) => piece.index == index);
      indicators.add(
        Positioned(
          left: displayIndex % 8 * cell,
          top: displayIndex ~/ 8 * cell,
          width: cell,
          height: cell,
          child: Center(
            child:
                occupied
                    ? Container(
                      width: cell * 0.88,
                      height: cell * 0.88,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.black.withValues(alpha: 0.42),
                          width: cell * 0.055,
                        ),
                      ),
                    )
                    : Container(
                      width: cell * 0.24,
                      height: cell * 0.24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black.withValues(alpha: 0.24),
                      ),
                    ),
          ),
        ),
      );
    }
    return indicators;
  }

  int _displayIndex(int index) => widget.flipped ? 63 - index : index;

  int? _moveSquare(String? move, int offset) {
    if (move == null || move.length < offset + 2) return null;
    final index = _squareIndex(move.substring(offset, offset + 2));
    return index == null ? null : _displayIndex(index);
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

class _PieceMotion {
  const _PieceMotion({
    required this.piece,
    required this.fromIndex,
    required this.toIndex,
  });

  final _BoardPiece piece;
  final int fromIndex;
  final int toIndex;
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

class _CapturedPiece {
  const _CapturedPiece({required this.piece, required this.index});

  final _BoardPiece piece;
  final int index;
}

class _MoveArrowPainter extends CustomPainter {
  const _MoveArrowPainter({
    required this.fromIndex,
    required this.toIndex,
    required this.color,
  });

  final int fromIndex;
  final int toIndex;
  final Color color;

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
          ..color = color.withValues(alpha: 0.80)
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
    canvas.drawPath(arrow, Paint()..color = color.withValues(alpha: 0.88));
  }

  @override
  bool shouldRepaint(covariant _MoveArrowPainter oldDelegate) =>
      oldDelegate.fromIndex != fromIndex ||
      oldDelegate.toIndex != toIndex ||
      oldDelegate.color != color;
}
