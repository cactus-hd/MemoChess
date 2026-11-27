import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/game_analysis.dart';

class ReviewMoveTimeline extends StatefulWidget {
  const ReviewMoveTimeline({
    super.key,
    required this.moves,
    required this.selectedPly,
    required this.onSelect,
  });

  final List<MoveAnalysis> moves;
  final int selectedPly;
  final ValueChanged<int> onSelect;

  @override
  State<ReviewMoveTimeline> createState() => _ReviewMoveTimelineState();
}

class _ReviewMoveTimelineState extends State<ReviewMoveTimeline> {
  final ScrollController _controller = ScrollController();

  @override
  void didUpdateWidget(covariant ReviewMoveTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedPly != oldWidget.selectedPly) {
      _scrollToSelection();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _scrollToSelection() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      final position = _controller.position;
      var leading = 0.0;
      for (var index = 0; index < widget.selectedPly; index++) {
        leading += _itemWidth(index);
      }
      final selectedWidth = _itemWidth(widget.selectedPly);
      final target =
          (leading + selectedWidth / 2 - position.viewportDimension / 2)
              .clamp(0.0, position.maxScrollExtent)
              .toDouble();
      _controller.animateTo(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    });
  }

  double _itemWidth(int index) {
    final label = _label(index);
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final contentWidth = painter.width + (index == 0 ? 18 : 40);
    return math.max(52, contentWidth).toDouble() + 5;
  }

  String _label(int index) {
    if (index == 0) return 'Start';
    final move = widget.moves[index - 1].move;
    return '${move.moveNumber}${move.isWhite ? '.' : '...'} ${move.san}';
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 45,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: ListView.builder(
          controller: _controller,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          itemCount: widget.moves.length + 1,
          itemBuilder: (context, index) {
            final analysis = index == 0 ? null : widget.moves[index - 1];
            final selected = widget.selectedPly == index;
            return Padding(
              padding: const EdgeInsets.only(right: 5),
              child: Material(
                color:
                    selected
                        ? AppColors.surfaceRaised
                        : AppColors.surface.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => widget.onSelect(index),
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 52),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected ? AppColors.accent : AppColors.border,
                        width: selected ? 1.2 : 0.7,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (analysis != null) ...[
                          Tooltip(
                            message: analysis.quality.englishLabel,
                            child: AnimatedScale(
                              scale: selected ? 1.12 : 1,
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOutBack,
                              child: Image.asset(
                                analysis.quality.assetPath,
                                width: 17,
                                height: 17,
                                errorBuilder:
                                    (_, _, _) => const SizedBox.shrink(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                        ],
                        Text(
                          _label(index),
                          style: TextStyle(
                            color: selected ? AppColors.accent : AppColors.text,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
