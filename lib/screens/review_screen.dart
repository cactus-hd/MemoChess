import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/chess_game.dart';
import '../models/coach.dart';
import '../models/game_analysis.dart';
import '../services/coach_commentary.dart';
import '../services/game_analyzer.dart';
import '../widgets/chess_board.dart';
import '../widgets/evaluation_graph.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({
    super.key,
    required this.game,
    required this.coach,
    required this.moveTimeMs,
  });

  final ChessGame game;
  final Coach coach;
  final int moveTimeMs;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  AnalysisReport? _report;
  Object? _error;
  bool _loading = true;
  int _completed = 0;
  int _selectedPly = 0;
  int _selectedTab = 0;
  String _boardAsset = 'assets/boards/green.png';
  String _pieceSet = 'classic';
  GameAnalyzer? _activeAnalyzer;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_runAnalysis);
  }

  @override
  void dispose() {
    _activeAnalyzer?.cancel();
    super.dispose();
  }

  Future<void> _runAnalysis() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
      _report = null;
      _completed = 0;
      _selectedPly = 0;
    });

    final analyzer = GameAnalyzer();
    _activeAnalyzer = analyzer;
    try {
      final report = await analyzer.analyze(
        widget.game,
        moveTimeMs: widget.moveTimeMs,
        onProgress: (completed, total) {
          if (!mounted) return;
          setState(() => _completed = completed);
        },
      );
      if (!mounted) return;
      setState(() {
        _report = report;
        _loading = false;
        _selectedPly = 0;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    } finally {
      if (identical(_activeAnalyzer, analyzer)) _activeAnalyzer = null;
    }
  }

  void _selectPly(int ply) {
    setState(
      () => _selectedPly = ply.clamp(0, widget.game.moves.length).toInt(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Game review',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Board settings',
            icon: const Icon(Icons.tune_rounded),
            onSelected: (value) {
              setState(() {
                if (value == 'walnut' || value == 'green' || value == 'blue') {
                  _boardAsset = 'assets/boards/$value.png';
                } else if (value == 'classic' || value == '8qetl') {
                  _pieceSet = value;
                }
              });
            },
            itemBuilder:
                (_) => const [
                  PopupMenuItem(value: 'green', child: Text('Green board')),
                  PopupMenuItem(value: 'walnut', child: Text('Walnut board')),
                  PopupMenuItem(value: 'blue', child: Text('Blue board')),
                  PopupMenuDivider(),
                  PopupMenuItem(
                    value: 'classic',
                    child: Text('Classic pieces'),
                  ),
                  PopupMenuItem(value: '8qetl', child: Text('Pixel pieces')),
                ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child:
                  _loading
                      ? _loadingView()
                      : _error != null
                      ? _errorView()
                      : _reportView(_report!),
            ),
          ),
        ),
      ),
    );
  }

  Widget _loadingView() {
    final total = widget.game.positions.length;
    final progress = total == 0 ? 0.0 : _completed / total;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.88, end: 1),
                duration: const Duration(milliseconds: 650),
                curve: Curves.easeOutBack,
                builder:
                    (context, scale, child) =>
                        Transform.scale(scale: scale, child: child),
                child: Container(
                  width: 132,
                  height: 132,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: widget.coach.color.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(34),
                  ),
                  child: Image.asset(
                    widget.coach.asset,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.none,
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Stockfish is reviewing your game',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Text(
                '${widget.game.white} vs ${widget.game.black}  ·  ${widget.game.moves.length} half-moves',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              const SizedBox(height: 22),
              ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: AppColors.surfaceRaised,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '$_completed of $total positions',
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Evaluations and best lines are calculated on your device.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorView() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.warning,
                size: 46,
              ),
              const SizedBox(height: 14),
              const Text(
                'Analysis could not finish',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Text(
                'The chess engine stopped unexpectedly.\n$_error',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  height: 1.7,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _runAnalysis,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _reportView(AnalysisReport report) {
    final game = report.game;
    final selectedMove =
        _selectedPly == 0 ? null : report.moveAnalyses[_selectedPly - 1];
    final evaluation = report.evaluations[_selectedPly];

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 760;
        return Column(
          children: [
            _gameHeader(game),
            const SizedBox(height: 10),
            Expanded(
              child:
                  wide
                      ? Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 11,
                            child: _boardWorkspace(selectedMove, evaluation),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 9,
                            child: _insightsPanel(report, selectedMove),
                          ),
                        ],
                      )
                      : Column(
                        children: [
                          Expanded(
                            flex: 5,
                            child: _boardWorkspace(selectedMove, evaluation),
                          ),
                          const SizedBox(height: 10),
                          Expanded(
                            flex: 3,
                            child: _insightsPanel(report, selectedMove),
                          ),
                        ],
                      ),
            ),
          ],
        );
      },
    );
  }

  Widget _gameHeader(ChessGame game) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.sports_esports_rounded,
            color: AppColors.accent,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${game.white}  vs  ${game.black}',
                  textDirection: TextDirection.ltr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${game.event}  ·  ${game.date}  ·  ${game.timeControl}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 9),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surfaceRaised,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              game.result,
              textDirection: TextDirection.ltr,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _boardWorkspace(
    MoveAnalysis? selectedMove,
    EngineEvaluation evaluation,
  ) {
    final moveLabel =
        selectedMove == null
            ? 'Starting position'
            : '${selectedMove.move.moveNumber}${selectedMove.move.isWhite ? '.' : '...'} ${selectedMove.move.san}';

    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final side =
                  math
                      .min(constraints.maxWidth - 30, constraints.maxHeight)
                      .clamp(150.0, 520.0)
                      .toDouble();
              return Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _evaluationBar(evaluation.whiteCentipawns, side),
                    const SizedBox(width: 8),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child: SizedBox(
                        key: ValueKey(_selectedPly),
                        width: side,
                        child: ChessBoard(
                          fen: widget.game.positions[_selectedPly],
                          boardAsset: _boardAsset,
                          pieceSet: _pieceSet,
                          lastMove: selectedMove?.move.uci,
                          suggestedMove: evaluation.bestMove,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        _boardToolbar(moveLabel, evaluation),
      ],
    );
  }

  Widget _evaluationBar(int whiteCentipawns, double side) {
    final clamped = whiteCentipawns.clamp(-800, 800);
    final whiteShare =
        ((clamped + 800) / 1600 * 1000).round().clamp(1, 999).toInt();
    final blackShare = 1000 - whiteShare;
    return SizedBox(
      width: 16,
      height: side,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Column(
          children: [
            Expanded(
              flex: blackShare,
              child: const ColoredBox(color: Color(0xFF303946)),
            ),
            Expanded(
              flex: whiteShare,
              child: const ColoredBox(color: Color(0xFFF2F1E9)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _boardToolbar(String moveLabel, EngineEvaluation evaluation) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                moveLabel,
                textDirection: TextDirection.ltr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Evaluation  ${evaluation.display}',
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        _iconButton(
          Icons.first_page_rounded,
          () => _selectPly(0),
          'First move',
          disabled: _selectedPly == 0,
        ),
        const SizedBox(width: 4),
        _iconButton(
          Icons.chevron_left_rounded,
          () => _selectPly(_selectedPly - 1),
          'Previous move',
          disabled: _selectedPly == 0,
        ),
        const SizedBox(width: 4),
        _iconButton(
          Icons.chevron_right_rounded,
          () => _selectPly(_selectedPly + 1),
          'Next move',
          disabled: _selectedPly >= widget.game.moves.length,
        ),
        const SizedBox(width: 4),
        _iconButton(
          Icons.last_page_rounded,
          () => _selectPly(widget.game.moves.length),
          'Final position',
          disabled: _selectedPly >= widget.game.moves.length,
        ),
      ],
    );
  }

  Widget _iconButton(
    IconData icon,
    VoidCallback onPressed,
    String tooltip, {
    required bool disabled,
  }) {
    return SizedBox(
      width: 36,
      height: 36,
      child: IconButton.filledTonal(
        tooltip: tooltip,
        onPressed: disabled ? null : onPressed,
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        icon: Icon(icon, size: 20),
      ),
    );
  }

  Widget _insightsPanel(AnalysisReport report, MoveAnalysis? selectedMove) {
    const tabs = ['Summary', 'Moves', 'Coach'];
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
            child: Row(
              children: List.generate(tabs.length, (index) {
                final selected = _selectedTab == index;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(11),
                      onTap: () => setState(() => _selectedTab = index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 170),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color:
                              selected
                                  ? AppColors.accent.withValues(alpha: 0.13)
                                  : Colors.transparent,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Text(
                          tabs[index],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color:
                                selected ? AppColors.accent : AppColors.muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                switchInCurve: Curves.easeOut,
                child: KeyedSubtree(
                  key: ValueKey('$_selectedTab-$_selectedPly'),
                  child: switch (_selectedTab) {
                    1 => _movesPanel(report),
                    2 => _coachPanel(report, selectedMove),
                    _ => _summaryPanel(report),
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryPanel(AnalysisReport report) {
    final values =
        report.evaluations
            .map((evaluation) => evaluation.whiteCentipawns)
            .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _summaryStat('WHITE', '${report.whiteAccuracy}%', AppColors.text),
            const SizedBox(width: 7),
            _summaryStat('BLACK', '${report.blackAccuracy}%', AppColors.muted),
            const SizedBox(width: 7),
            _summaryStat('BLUNDERS', '${report.blunders}', AppColors.danger),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Text(
              'Evaluation',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
            ),
            const Spacer(),
            const Text(
              'WHITE ADVANTAGE',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 8,
                letterSpacing: 0.8,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Expanded(
          child: EvaluationGraph(
            values: values,
            selectedIndex: _selectedPly,
            onSelect: _selectPly,
          ),
        ),
        const SizedBox(height: 3),
        Row(
          children: [
            Text(
              '${report.inaccuracies} inaccuracies',
              style: const TextStyle(color: AppColors.muted, fontSize: 9),
            ),
            const Spacer(),
            Text(
              '${report.mistakes} mistakes',
              style: const TextStyle(color: AppColors.muted, fontSize: 9),
            ),
            const Spacer(),
            Text(
              '${report.analysisTime.inSeconds}s  ·  Stockfish 19',
              style: const TextStyle(
                color: AppColors.accent,
                fontSize: 9,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _summaryStat(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 8,
                letterSpacing: 0.7,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _movesPanel(AnalysisReport report) {
    final turnCount = (report.moveAnalyses.length + 1) ~/ 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Move list',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
            ),
            const Spacer(),
            Text(
              '${report.moveAnalyses.length} half-moves',
              style: const TextStyle(color: AppColors.muted, fontSize: 9),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: ListView.separated(
              itemCount: turnCount,
              separatorBuilder: (_, _) => const SizedBox(height: 3),
              itemBuilder: (context, turnIndex) {
                final whiteIndex = turnIndex * 2;
                final blackIndex = whiteIndex + 1;
                final whiteMove = report.moveAnalyses[whiteIndex];
                final blackMove =
                    blackIndex < report.moveAnalyses.length
                        ? report.moveAnalyses[blackIndex]
                        : null;
                return Row(
                  children: [
                    SizedBox(
                      width: 30,
                      child: Text(
                        '${turnIndex + 1}.',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    Expanded(child: _moveTile(whiteMove, whiteIndex + 1)),
                    const SizedBox(width: 5),
                    Expanded(
                      child:
                          blackMove == null
                              ? const SizedBox.shrink()
                              : _moveTile(blackMove, blackIndex + 1),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _moveTile(MoveAnalysis analysis, int ply) {
    final selected = _selectedPly == ply;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => _selectPly(ply),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
        decoration: BoxDecoration(
          color:
              selected
                  ? AppColors.accent.withValues(alpha: 0.14)
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                analysis.move.san,
                style: TextStyle(
                  color: selected ? AppColors.accent : AppColors.text,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Image.asset(
              analysis.quality.assetPath,
              width: 16,
              height: 16,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _coachPanel(AnalysisReport report, MoveAnalysis? analysis) {
    const commentary = CoachCommentary();
    final title =
        analysis == null
            ? commentary.headline(widget.coach)
            : '${widget.coach.name} says';
    final content =
        analysis == null
            ? commentary.welcome(widget.coach, report.game)
            : commentary.feedback(widget.coach, analysis);
    final bestMove = analysis?.bestMove ?? analysis?.before.bestMove;
    final variation = analysis?.before.variation.take(5).toList() ?? const [];

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: widget.coach.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Image.asset(
                  widget.coach.asset,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.none,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: widget.coach.color,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      content,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 11,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          if (analysis != null)
            Row(
              children: [
                Image.asset(analysis.quality.assetPath, width: 20, height: 20),
                const SizedBox(width: 6),
                Text(
                  analysis.quality.englishLabel,
                  style: TextStyle(
                    color: widget.coach.color,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Spacer(),
                Text(
                  '${analysis.centipawnLoss} cp loss',
                  style: const TextStyle(color: AppColors.muted, fontSize: 9),
                ),
              ],
            )
          else
            Text(
              const CoachCommentary().summary(widget.coach, report),
              style: TextStyle(
                color: widget.coach.color,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                height: 1.4,
              ),
            ),
          if (bestMove != null || variation.isNotEmpty) ...[
            const Divider(height: 17),
            Row(
              children: [
                const Icon(
                  Icons.memory_rounded,
                  color: AppColors.accent,
                  size: 15,
                ),
                const SizedBox(width: 6),
                const Text(
                  'ENGINE LINE',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 8,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Spacer(),
                if (bestMove != null)
                  Text(
                    bestMove,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      color: AppColors.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
              ],
            ),
            if (variation.isNotEmpty) ...[
              const SizedBox(height: 7),
              Wrap(
                spacing: 5,
                runSpacing: 5,
                children:
                    variation
                        .map(
                          (move) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Text(
                              move,
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        )
                        .toList(),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
