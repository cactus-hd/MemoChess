import 'package:flutter/material.dart';

import '../models/game_analysis.dart';

/// Evaluation chart used by the Game Review summary.
/// The filled shape and per-move markers intentionally follow the compact,
/// high-contrast presentation of Chess.com's mobile Game Review.
class GameReviewGraph extends StatelessWidget {
  const GameReviewGraph({
    super.key,
    required this.values,
    required this.moves,
    required this.selectedIndex,
    required this.onSelect,
    this.height = 96,
    this.showMarkers = true,
  });

  final List<int> values;
  final List<MoveAnalysis> moves;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final double height;
  final bool showMarkers;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (details) {
        if (values.isEmpty) return;
        final box = context.findRenderObject() as RenderBox?;
        if (box == null || box.size.width <= 0) return;
        final ratio = (details.localPosition.dx / box.size.width)
            .clamp(0.0, 1.0);
        onSelect((ratio * (values.length - 1)).round());
      },
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _GameReviewGraphPainter(
            values: values,
            moves: moves,
            selectedIndex: selectedIndex,
            showMarkers: showMarkers,
          ),
        ),
      ),
    );
  }
}

class _GameReviewGraphPainter extends CustomPainter {
  const _GameReviewGraphPainter({
    required this.values,
    required this.moves,
    required this.selectedIndex,
    required this.showMarkers,
  });

  final List<int> values;
  final List<MoveAnalysis> moves;
  final int selectedIndex;
  final bool showMarkers;

  static const _topInset = 9.0;
  static const _bottomInset = 9.0;
  static const _scale = 700.0;

  Offset _pointAt(int index, Size size) {
    final x = values.length <= 1
        ? size.width / 2
        : index / (values.length - 1) * size.width;
    final score = values[index].clamp(-_scale.toInt(), _scale.toInt());
    final ratio = (score + _scale) / (_scale * 2);
    final usableHeight = size.height - _topInset - _bottomInset;
    final y = size.height - _bottomInset - ratio * usableHeight;
    return Offset(x, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || size.isEmpty) return;

    final baseline = size.height * 0.57;
    canvas.drawLine(
      Offset(0, baseline),
      Offset(size.width, baseline),
      Paint()
        ..color = const Color(0xFFBDBBB5).withValues(alpha: 0.48)
        ..strokeWidth = 1,
    );

    final line = Path();
    final area = Path();
    for (var index = 0; index < values.length; index++) {
      final point = _pointAt(index, size);
      if (index == 0) {
        line.moveTo(point.dx, point.dy);
        area.moveTo(point.dx, size.height);
        area.lineTo(point.dx, point.dy);
      } else {
        line.lineTo(point.dx, point.dy);
        area.lineTo(point.dx, point.dy);
      }
    }
    area.lineTo(size.width, size.height);
    area.close();

    canvas.drawPath(
      area,
      Paint()
        ..color = const Color(0xFFF0F0EC)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    if (showMarkers) {
      final markerPaint = Paint()..style = PaintingStyle.fill;
      for (var index = 1; index < values.length; index++) {
        final moveIndex = index - 1;
        if (moveIndex >= moves.length) break;
        final point = _pointAt(index, size);
        markerPaint.color = _qualityColor(moves[moveIndex].quality);
        canvas.drawCircle(point, 4.1, markerPaint);
      }
    }

    final selected = selectedIndex.clamp(0, values.length - 1).toInt();
    final selectedPoint = _pointAt(selected, size);
    canvas.drawLine(
      Offset(selectedPoint.dx, 0),
      Offset(selectedPoint.dx, size.height),
      Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.46)
        ..strokeWidth = 1,
    );
    canvas.drawCircle(
      selectedPoint,
      6,
      Paint()..color = const Color(0xFF282725),
    );
    canvas.drawCircle(
      selectedPoint,
      4.2,
      Paint()..color = const Color(0xFFFFFFFF),
    );
  }

  Color _qualityColor(MoveQuality quality) => switch (quality) {
    MoveQuality.brilliant => const Color(0xFF35C9B2),
    MoveQuality.great => const Color(0xFF79A9D6),
    MoveQuality.best => const Color(0xFF92C94E),
    MoveQuality.excellent => const Color(0xFF65BE67),
    MoveQuality.good => const Color(0xFFA7C77D),
    MoveQuality.book => const Color(0xFFC6A47A),
    MoveQuality.inaccuracy => const Color(0xFFF2B65F),
    MoveQuality.mistake => const Color(0xFFE98B4F),
    MoveQuality.miss => const Color(0xFFD5A06F),
    MoveQuality.blunder => const Color(0xFFE34E45),
  };

  @override
  bool shouldRepaint(covariant _GameReviewGraphPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.moves != moves ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.showMarkers != showMarkers;
  }
}
