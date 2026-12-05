import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class EvaluationGraph extends StatelessWidget {
  const EvaluationGraph({
    super.key,
    required this.values,
    required this.selectedIndex,
    required this.onSelect,
    this.height = 88,
  });

  final List<int> values;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final double height;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (details) {
        if (values.length < 2) return;
        final box = context.findRenderObject() as RenderBox?;
        if (box == null) return;
        final width = box.size.width;
        final ratio = (details.localPosition.dx / width).clamp(0.0, 1.0);
        onSelect((ratio * (values.length - 1)).round());
      },
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _EvaluationPainter(
            values: values,
            selectedIndex: selectedIndex,
          ),
        ),
      ),
    );
  }
}

class _EvaluationPainter extends CustomPainter {
  _EvaluationPainter({required this.values, required this.selectedIndex});

  final List<int> values;
  final int selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint =
        Paint()
          ..color = AppColors.border
          ..strokeWidth = 1;
    final zeroY = size.height / 2;
    canvas.drawLine(Offset(0, zeroY), Offset(size.width, zeroY), gridPaint);
    canvas.drawLine(
      const Offset(0, 8),
      Offset(size.width, 8),
      gridPaint..color = AppColors.border.withValues(alpha: 0.42),
    );
    canvas.drawLine(
      Offset(0, size.height - 8),
      Offset(size.width, size.height - 8),
      gridPaint,
    );

    if (values.isEmpty) return;
    final path = Path();
    final area = Path();
    for (var index = 0; index < values.length; index++) {
      final x =
          values.length == 1
              ? size.width / 2
              : index / (values.length - 1) * size.width;
      final pawns = (values[index] / 100).clamp(-7.0, 7.0);
      final y = size.height / 2 - pawns / 7 * (size.height / 2 - 9);
      if (index == 0) {
        path.moveTo(x, y);
        area.moveTo(x, size.height);
        area.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        area.lineTo(x, y);
      }
    }
    area.lineTo(size.width, size.height);
    area.close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.accent.withValues(alpha: 0.23),
            AppColors.accent.withValues(alpha: 0.015),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    if (values.length > 1) {
      final index = selectedIndex.clamp(0, values.length - 1).toInt();
      final x = index / (values.length - 1) * size.width;
      final yValue = (values[index] / 100).clamp(-7.0, 7.0);
      final y = size.height / 2 - yValue / 7 * (size.height / 2 - 9);
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        Paint()
          ..color = AppColors.purple.withValues(alpha: 0.8)
          ..strokeWidth = 1.2,
      );
      canvas.drawCircle(Offset(x, y), 4, Paint()..color = AppColors.purple);
      canvas.drawCircle(
        Offset(x, y),
        7,
        Paint()..color = AppColors.purple.withValues(alpha: 0.16),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _EvaluationPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.selectedIndex != selectedIndex;
}
