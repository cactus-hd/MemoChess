import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/game_analysis.dart';

/// Compact move strip with previous/next controls and an automatically
/// centered current move, matching the layout of the mobile Game Review.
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
  void initState() {
    super.initState();
    _scrollToSelection();
  }

  @override
  void didUpdateWidget(covariant ReviewMoveTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedPly != oldWidget.selectedPly) _scrollToSelection();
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
        duration: const Duration(milliseconds: 230),
        curve: Curves.easeOutCubic,
      );
    });
  }

  double _itemWidth(int index) {
    final label = _label(index);
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final iconWidth = index == 0 ? 0.0 : 20.0;
    return math.max(53, painter.width + iconWidth + 18).toDouble();
  }

  String _label(int index) {
    if (index == 0) return 'Start';
    final move = widget.moves[index - 1].move;
    return '${move.moveNumber}${move.isWhite ? '.' : '...'} ${move.san}';
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            _arrowButton(
              icon: Icons.chevron_left_rounded,
              enabled: widget.selectedPly > 0,
              onTap: () => widget.onSelect(widget.selectedPly - 1),
            ),
            Expanded(
              child: ListView.builder(
                controller: _controller,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 2),
                itemCount: widget.moves.length + 1,
                itemBuilder: (context, index) {
                  final analysis = index == 0 ? null : widget.moves[index - 1];
                  final selected = widget.selectedPly == index;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(7),
                      onTap: () => widget.onSelect(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        constraints: const BoxConstraints(minWidth: 43),
                        padding: const EdgeInsets.fromLTRB(4, 4, 4, 2),
                        decoration: BoxDecoration(
                          color: selected
                              ? Colors.white.withValues(alpha: 0.045)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(7),
                          border: Border(
                            bottom: BorderSide(
                              color: selected
                                  ? Colors.white
                                  : Colors.transparent,
                              width: 2.2,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (analysis != null) ...[
                              Image.asset(
                                analysis.quality.assetPath,
                                width: 16,
                                height: 16,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              _label(index),
                              style: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : const Color(0xFF9B9994),
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            _arrowButton(
              icon: Icons.chevron_right_rounded,
              enabled: widget.selectedPly < widget.moves.length,
              onTap: () => widget.onSelect(widget.selectedPly + 1),
            ),
          ],
        ),
      ),
    );
  }

  Widget _arrowButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: 30,
      height: 40,
      child: IconButton(
        onPressed: enabled ? onTap : null,
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        icon: Icon(
          icon,
          size: 27,
          color: enabled ? const Color(0xFFD0CEC9) : const Color(0xFF686661),
        ),
      ),
    );
  }
}
