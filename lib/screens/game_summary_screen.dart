import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/coach.dart';
import '../models/game_analysis.dart';
import '../services/coach_commentary.dart';
import '../widgets/evaluation_graph.dart';
import '../widgets/game_mode_badge.dart';

class GameSummaryScreen extends StatefulWidget {
  const GameSummaryScreen({
    super.key,
    required this.report,
    required this.coach,
    required this.initialPly,
  });

  final AnalysisReport report;
  final Coach coach;
  final int initialPly;

  @override
  State<GameSummaryScreen> createState() => _GameSummaryScreenState();
}

class _GameSummaryScreenState extends State<GameSummaryScreen> {
  late int _selectedPly = widget.initialPly;

  static const _ratingOrder = [
    MoveQuality.brilliant,
    MoveQuality.great,
    MoveQuality.best,
    MoveQuality.excellent,
    MoveQuality.good,
    MoveQuality.book,
    MoveQuality.inaccuracy,
    MoveQuality.mistake,
    MoveQuality.miss,
    MoveQuality.blunder,
  ];

  void _startReview() => Navigator.of(context).pop(_selectedPly);

  int _countFor(bool isWhite, MoveQuality quality) {
    return widget.report.moveAnalyses
        .where(
          (move) => move.move.isWhite == isWhite && move.quality == quality,
        )
        .length;
  }

  String _playerInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty);
    return parts.take(2).map((part) => part[0]).join().toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.report.game;
    final values = widget.report.evaluations
        .map((evaluation) => evaluation.whiteCentipawns)
        .toList(growable: false);
    final selectedMove =
        _selectedPly == 0 ? null : widget.report.moveAnalyses[_selectedPly - 1];

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back to game',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Review summary',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
            ),
            Text(
              'GAME REPORT',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 9,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(child: GameModeBadge(game: game, compact: true)),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  sliver: SliverList.list(
                    children: [
                      _coachSummary(selectedMove),
                      const SizedBox(height: 14),
                      _evaluationCard(values),
                      const SizedBox(height: 14),
                      _playersCard(),
                      const SizedBox(height: 18),
                      _ratingBreakdown(),
                      const SizedBox(height: 16),
                      _gameDetails(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 728),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _startReview,
                icon: const Icon(Icons.play_arrow_rounded, size: 23),
                label: const Text('Start Review'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(58),
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.background,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(17),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _coachSummary(MoveAnalysis? selectedMove) {
    final commentary = const CoachCommentary();
    final message =
        selectedMove == null
            ? commentary.summary(widget.coach, widget.report)
            : commentary.feedback(widget.coach, selectedMove);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4EC),
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: widget.coach.color.withValues(alpha: 0.36)),
      ),
      child: Row(
        children: [
          Container(
            width: 66,
            height: 66,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: widget.coach.color.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(17),
            ),
            child: Image.asset(
              widget.coach.asset,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.none,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selectedMove == null
                      ? '${widget.coach.name} · GAME NOTES'
                      : '${widget.coach.name} · MOVE ${selectedMove.move.san}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: widget.coach.color,
                    fontSize: 10,
                    letterSpacing: 0.6,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  message,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF202629),
                    fontSize: 12,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _evaluationCard(List<int> values) {
    final selected =
        _selectedPly == 0
            ? widget.report.evaluations.first
            : widget.report.evaluations[_selectedPly];

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.show_chart_rounded,
                color: AppColors.accent,
                size: 20,
              ),
              const SizedBox(width: 7),
              const Text(
                'Momentum',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
              ),
              const Spacer(),
              Text(
                selected.display,
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          EvaluationGraph(
            values: values,
            selectedIndex: _selectedPly,
            onSelect: (ply) => setState(() => _selectedPly = ply),
            height: 126,
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              const Text(
                'WHITE ADVANTAGE',
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 8,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Text(
                _selectedPly == 0
                    ? 'Starting position'
                    : '${selectedMoveNumber(_selectedPly)} selected',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String selectedMoveNumber(int ply) {
    final move = widget.report.game.moves[ply - 1];
    return '${move.moveNumber}${move.isWhite ? '.' : '...'} ${move.san}';
  }

  Widget _playersCard() {
    final game = widget.report.game;
    const white = Color(0xFFE4E8DE);
    const black = Color(0xFF84918D);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'PLAYER PERFORMANCE',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 9,
              letterSpacing: 1,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _playerIdentity(game.white, isWhite: true, color: white),
              ),
              Container(
                width: 1,
                height: 34,
                color: AppColors.border,
                margin: const EdgeInsets.symmetric(horizontal: 12),
              ),
              Expanded(
                child: _playerIdentity(
                  game.black,
                  isWhite: false,
                  color: black,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _accuracyTile(
                  isWhite: true,
                  accuracy: widget.report.whiteAccuracy,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _accuracyTile(
                  isWhite: false,
                  accuracy: widget.report.blackAccuracy,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _playerIdentity(
    String name, {
    required bool isWhite,
    required Color color,
  }) {
    return Row(
      children: [
        if (isWhite) ...[_playerAvatar(name, color), const SizedBox(width: 8)],
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textDirection: TextDirection.ltr,
            textAlign: isWhite ? TextAlign.left : TextAlign.right,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (!isWhite) ...[const SizedBox(width: 8), _playerAvatar(name, color)],
      ],
    );
  }

  Widget _accuracyTile({required bool isWhite, required int accuracy}) {
    final color = isWhite ? AppColors.accent : const Color(0xFFB7C0BD);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isWhite ? 'WHITE ACCURACY' : 'BLACK ACCURACY',
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 8,
              letterSpacing: 0.6,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '$accuracy%',
            style: TextStyle(
              color: color,
              fontSize: 22,
              height: 1,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: accuracy / 100,
              minHeight: 4,
              backgroundColor: AppColors.border,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _playerAvatar(String name, Color color) {
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.16),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        _playerInitials(name),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _ratingBreakdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Move breakdown',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
              ),
            ),
            Text(
              '${widget.report.moveAnalyses.length} moves',
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(34, 3, 5, 6),
                child: Row(
                  children: [
                    Expanded(child: SizedBox()),
                    SizedBox(
                      width: 54,
                      child: Text(
                        'WHITE',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 8,
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 54,
                      child: Text(
                        'BLACK',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 8,
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              for (final quality in _ratingOrder)
                if (_countFor(true, quality) + _countFor(false, quality) > 0)
                  _ratingRow(quality),
            ],
          ),
        ),
      ],
    );
  }

  Widget _ratingRow(MoveQuality quality) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Image.asset(
            quality.assetPath,
            width: 21,
            height: 21,
            errorBuilder: (_, _, _) => const SizedBox(width: 21, height: 21),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              quality.englishLabel,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(
            width: 54,
            child: Text(
              '${_countFor(true, quality)}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.accent,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          SizedBox(
            width: 54,
            child: Text(
              '${_countFor(false, quality)}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFB7C0BD),
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _gameDetails() {
    final game = widget.report.game;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.flag_outlined, color: AppColors.accent, size: 18),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              '${game.event} · ${game.date} · ${game.timeControl}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 10,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            game.result,
            textDirection: TextDirection.ltr,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
