import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/chess_game.dart';
import '../models/coach.dart';
import '../models/game_analysis.dart';
import '../services/coach_commentary.dart';
import '../services/coach_move_voice_service.dart';
import '../services/game_analyzer.dart';
import '../services/review_sound_service.dart';
import 'game_summary_screen.dart';
import '../widgets/chess_board.dart';
import '../widgets/evaluation_graph.dart';
import '../widgets/game_mode_badge.dart';
import '../widgets/review_move_timeline.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, required this.game, required this.coach});

  final ChessGame game;
  final Coach coach;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  AnalysisReport? _report;
  Object? _error;
  bool _loading = true;
  int _completed = 0;
<<<<<<< HEAD
  int _currentPosition = 0;
  int _currentDepth = 0;
  String _analysisStage = 'Preparing Stockfish';
=======
  int _currentNodes = 0;
  int _currentDepth = 0;
>>>>>>> 461ef3975dea6801165e4d99c289b0d5edf83092
  int _selectedPly = 0;
  int _selectedTab = 0;
  int _selectedLineRank = 1;
  final ValueNotifier<int> _selectedPlyListenable = ValueNotifier(0);
  String _boardAsset = 'assets/boards/green.png';
  String _pieceSet = 'main';
  bool _flipped = false;
  bool _soundEnabled = true;
  bool _isPlaying = false;
  bool _showBestMove = false;
  int _playbackSpeed = 1;
  String? _animationFromFen;
  String? _animationMove;
  Timer? _replayTimer;
  GameAnalyzer? _activeAnalyzer;
  final ReviewSoundService _soundService = ReviewSoundService();
  final CoachMoveVoiceService _coachVoiceService = CoachMoveVoiceService();

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_runAnalysis);
  }

  @override
  void dispose() {
    _replayTimer?.cancel();
    _activeAnalyzer?.cancel();
    _selectedPlyListenable.dispose();
    unawaited(_soundService.dispose());
    unawaited(_coachVoiceService.dispose());
    super.dispose();
  }

  Future<void> _runAnalysis() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
      _report = null;
      _completed = 0;
<<<<<<< HEAD
      _currentPosition = 0;
      _currentDepth = 0;
      _analysisStage = 'Preparing Stockfish';
=======
      _currentNodes = 0;
      _currentDepth = 0;
>>>>>>> 461ef3975dea6801165e4d99c289b0d5edf83092
      _selectedPly = 0;
      _showBestMove = false;
      _isPlaying = false;
      _animationFromFen = null;
      _animationMove = null;
      _selectedLineRank = 1;
    });
    _selectedPlyListenable.value = 0;
    _stopReplay();

    final analyzer = GameAnalyzer();
    _activeAnalyzer = analyzer;
    try {
      final report = await analyzer.analyze(
        widget.game,
        onProgress: (completed, total, nodes, depth) {
          if (!mounted) return;
          setState(() {
            _completed = completed;
<<<<<<< HEAD
            if (_currentPosition < completed) _currentPosition = completed;
            _currentDepth = 0;
          });
        },
        onThinking: (position, total, depth) {
          if (!mounted) return;
          if (_currentPosition == position && _currentDepth == depth) return;
          setState(() {
            _currentPosition = position;
            _currentDepth = depth;
          });
        },
        onStageChanged: (stage) {
          if (!mounted || _analysisStage == stage) return;
          setState(() => _analysisStage = stage);
=======
            _currentNodes = nodes;
            _currentDepth = depth;
          });
>>>>>>> 461ef3975dea6801165e4d99c289b0d5edf83092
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
    final nextPly = ply.clamp(0, widget.game.moves.length).toInt();
    if (nextPly == _selectedPly) return;
    final previousPly = _selectedPly;
    final step = nextPly - previousPly;
    String? animationMove;
    String? fromFen;
    if (step == 1) {
      fromFen = widget.game.positions[previousPly];
      animationMove = widget.game.moves[previousPly].uci;
      _playMoveSound(widget.game.moves[previousPly].san);
      if (nextPly == widget.game.moves.length &&
          widget.game.result.isNotEmpty &&
          widget.game.result != '*') {
        Future<void>.delayed(const Duration(milliseconds: 300), () {
          if (mounted && _soundEnabled) {
            unawaited(_soundService.play('game-end'));
          }
        });
      }
    } else if (step == -1) {
      fromFen = widget.game.positions[previousPly];
      final move = widget.game.moves[nextPly].uci;
      if (move.length >= 4) {
        animationMove = '${move.substring(2, 4)}${move.substring(0, 2)}';
      }
    }
    if (_soundEnabled && nextPly > 0) {
      final moveAnalyses = _report?.moveAnalyses;
      if (moveAnalyses != null && nextPly <= moveAnalyses.length) {
        unawaited(
          _coachVoiceService.playRating(
            widget.coach,
            moveAnalyses[nextPly - 1].quality,
          ),
        );
      }
    }
    setState(() {
      _selectedPly = nextPly;
      _animationFromFen = fromFen;
      _animationMove = animationMove;
      _selectedLineRank = 1;
      _showBestMove = false;
    });
    _selectedPlyListenable.value = nextPly;
    if (_isPlaying && nextPly >= widget.game.moves.length) {
      _stopReplay();
    }
  }

  void _playMoveSound(String san) {
    if (!_soundEnabled) return;
    final move = san.toLowerCase();
    final sound =
        move.contains('+') || move.contains('#')
            ? 'move-check'
            : move.contains('=')
            ? 'promote'
            : move.startsWith('o-o')
            ? 'castle'
            : move.contains('x')
            ? 'capture'
            : widget.game.moves[_selectedPly].isWhite
            ? 'move-self'
            : 'move-opponent';
    unawaited(_soundService.play(sound));
  }

  void _toggleReplay() {
    if (_isPlaying) {
      _stopReplay();
      return;
    }
    if (_selectedPly >= widget.game.moves.length) _selectPly(0);
    setState(() => _isPlaying = true);
    final intervals = [1100, 650, 350];
    _replayTimer = Timer.periodic(
      Duration(milliseconds: intervals[_playbackSpeed]),
      (_) {
        if (!mounted) {
          _stopReplay();
          return;
        }
        if (_selectedPly >= widget.game.moves.length) {
          _stopReplay();
          return;
        }
        _selectPly(_selectedPly + 1);
      },
    );
  }

  void _stopReplay() {
    _replayTimer?.cancel();
    _replayTimer = null;
    if (_isPlaying && mounted) setState(() => _isPlaying = false);
  }

  void _cyclePlaybackSpeed() {
    setState(() => _playbackSpeed = (_playbackSpeed + 1) % 3);
    if (_isPlaying) {
      _stopReplay();
      _toggleReplay();
    }
  }

  void _toggleBestMove() {
    if (_selectedPly == 0) return;
    setState(() => _showBestMove = !_showBestMove);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Flexible(
              child: Text(
                'Game review',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
              ),
            ),
            const SizedBox(width: 8),
            GameModeBadge(game: widget.game, compact: true),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Game summary',
            onPressed: _report == null ? null : () => _openSummary(_report!),
            icon: const Icon(Icons.analytics_outlined),
          ),
          PopupMenuButton<String>(
            tooltip: 'Review settings',
            icon: const Icon(Icons.tune_rounded),
            onSelected: (value) {
              if (value == 'flip') {
                setState(() => _flipped = !_flipped);
                return;
              }
              if (value == 'sound') {
                setState(() => _soundEnabled = !_soundEnabled);
                return;
              }
              setState(() {
                if (value == 'walnut' || value == 'green' || value == 'blue') {
                  _boardAsset = 'assets/boards/$value.png';
                } else if (value == 'main' ||
                    value == 'classic' ||
                    value == '8qetl') {
                  _pieceSet = value;
                }
              });
            },
            itemBuilder:
                (_) => [
                  PopupMenuItem(value: 'green', child: Text('Green board')),
                  PopupMenuItem(value: 'walnut', child: Text('Walnut board')),
                  PopupMenuItem(value: 'blue', child: Text('Blue board')),
                  const PopupMenuDivider(),
                  const PopupMenuItem(
                    value: 'main',
                    child: Text('Main pieces'),
                  ),
                  const PopupMenuItem(
                    value: 'classic',
                    child: Text('Classic pieces'),
                  ),
                  const PopupMenuItem(
                    value: '8qetl',
                    child: Text('Pixel pieces'),
                  ),
                  const PopupMenuDivider(),
                  CheckedPopupMenuItem(
                    value: 'flip',
                    checked: _flipped,
                    child: const Text('Flip board'),
                  ),
                  CheckedPopupMenuItem(
                    value: 'sound',
                    checked: _soundEnabled,
                    child: const Text('Move sounds'),
                  ),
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
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder:
                    (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.015),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                child: KeyedSubtree(
                  key: ValueKey(
                    _loading
                        ? 'loading'
                        : _error != null
                        ? 'error'
                        : 'report',
                  ),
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
        ),
      ),
    );
  }

  Widget _loadingView() {
    final total = widget.game.positions.length;
<<<<<<< HEAD
    var progress = total == 0 ? 0.0 : _completed / total;
    if (_currentDepth > 0 && _currentPosition > _completed && total > 0) {
      final withinPosition =
          (_currentDepth / GameAnalyzer.analysisDepth).clamp(0.0, 1.0);
      progress = ((_currentPosition - 1 + withinPosition) / total)
          .clamp(0.0, 1.0);
    }
=======
    final positionProgress =
        (_currentNodes / GameAnalyzer.analysisNodeBudget)
            .clamp(0.0, 1.0)
            .toDouble();
    final progress =
        total == 0
            ? 0.0
            : ((_completed + positionProgress) / total)
                .clamp(0.0, 1.0)
                .toDouble();
    final currentPosition = math.min(_completed + 1, total);
>>>>>>> 461ef3975dea6801165e4d99c289b0d5edf83092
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
<<<<<<< HEAD
                _analysisStage,
=======
                _currentDepth == 0 && _currentNodes == 0
                    ? '$_completed of $total positions · preparing $currentPosition'
                    : 'Position $currentPosition of $total · depth $_currentDepth · $_currentNodes / ${GameAnalyzer.analysisNodeBudget} nodes',
>>>>>>> 461ef3975dea6801165e4d99c289b0d5edf83092
                style: const TextStyle(
                  color: AppColors.accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _currentDepth > 0
                    ? 'Position $_currentPosition of $total  ·  Depth $_currentDepth/${GameAnalyzer.analysisDepth}'
                    : '$_completed of $total positions',
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                GameAnalyzer.analysisProfileDescription,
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
                'Stockfish could not complete the analysis. The details below explain why.\n$_error',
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
        if (!wide) {
          return _mobileReviewView(report, selectedMove, evaluation);
        }
        return Column(
          children: [
            _gameHeader(game),
            const SizedBox(height: 10),
            Expanded(
              child: Row(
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
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _mobileReviewView(
    AnalysisReport report,
    MoveAnalysis? selectedMove,
    EngineEvaluation evaluation,
  ) {
    return Column(
      children: [
        _gameHeader(report.game),
        const SizedBox(height: 8),
        _mobileCoachCard(report, selectedMove, evaluation),
        const SizedBox(height: 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: _boardWorkspace(
              selectedMove,
              evaluation,
              showToolbar: false,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: AppColors.border),
          ),
          child: _moveTimeline(report),
        ),
        const SizedBox(height: 8),
        _mobileToolbar(report, selectedMove),
      ],
    );
  }

  Widget _mobileCoachCard(
    AnalysisReport report,
    MoveAnalysis? selectedMove,
    EngineEvaluation evaluation,
  ) {
    final commentary = const CoachCommentary();
    final headline =
        selectedMove == null
            ? commentary.headline(widget.coach)
            : '${selectedMove.move.san} ${_qualityJudgement(selectedMove.quality)}';
    final message =
        selectedMove == null
            ? commentary.welcome(widget.coach, report.game)
            : _showBestMove
            ? commentary.bestMoveReason(widget.coach, selectedMove)
            : commentary.feedback(widget.coach, selectedMove);
    final score =
        selectedMove == null
            ? evaluation.display
            : _scoreForMover(selectedMove.evaluationForMover);

    return Container(
      constraints: const BoxConstraints(minHeight: 88, maxHeight: 140),
      padding: const EdgeInsets.fromLTRB(9, 8, 11, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F3EE),
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 62,
            height: 72,
            child: Image.asset(
              widget.coach.asset,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.none,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder:
                  (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.12),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
              child: Column(
                key: ValueKey('$headline|$message|$score'),
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (selectedMove != null) ...[
                        Tooltip(
                          message: selectedMove.quality.englishLabel,
                          child: Image.asset(
                            selectedMove.quality.assetPath,
                            width: 23,
                            height: 23,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Expanded(
                        child: Text(
                          '${widget.coach.name} · $headline',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.background,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color:
                              selectedMove == null
                                  ? const Color(0xFFE7E6E2)
                                  : _qualityColor(
                                    selectedMove.quality,
                                  ).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          score,
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            color:
                                selectedMove == null
                                    ? AppColors.background
                                    : _qualityColor(selectedMove.quality),
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Flexible(
                    child: Text(
                      message,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF333638),
                        fontSize: 10,
                        height: 1.28,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _moveTimeline(AnalysisReport report) {
    return ReviewMoveTimeline(
      moves: report.moveAnalyses,
      selectedPly: _selectedPly,
      onSelect: _selectPly,
    );
  }

  Widget _mobileToolbar(AnalysisReport report, MoveAnalysis? selectedMove) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _mobileAction(
            icon: Icons.memory_rounded,
            label: 'Engine',
            onPressed:
                _selectedPly == 0
                    ? null
                    : () => _openInsights(report, initialTab: 3),
          ),
          _mobileAction(
            icon: Icons.lightbulb_outline_rounded,
            label: 'Best',
            selected: _showBestMove,
            onPressed: selectedMove?.bestMove == null ? null : _toggleBestMove,
          ),
          _mobileAction(
            icon: _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
            label: _isPlaying ? 'Pause' : 'Replay',
            onPressed: report.moveAnalyses.isEmpty ? null : _toggleReplay,
          ),
          const SizedBox(width: 4),
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              onPressed:
                  _selectedPly >= report.moveAnalyses.length
                      ? null
                      : () => _selectPly(_selectedPly + 1),
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: const Text('Next'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mobileAction({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    bool selected = false,
  }) {
    final enabled = onPressed != null;
    return Expanded(
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(13),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 54,
            decoration: BoxDecoration(
              color:
                  selected
                      ? AppColors.accent.withValues(alpha: 0.12)
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 19,
                  color:
                      !enabled
                          ? AppColors.muted.withValues(alpha: 0.5)
                          : selected
                          ? AppColors.accent
                          : AppColors.text,
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    color: enabled ? AppColors.text : AppColors.muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openSummary(AnalysisReport report) async {
    final selectedPly = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        builder:
            (_) => GameSummaryScreen(
              report: report,
              coach: widget.coach,
              initialPly: _selectedPly,
            ),
      ),
    );
    if (selectedPly != null && mounted) _selectPly(selectedPly);
  }

  Future<void> _openInsights(AnalysisReport report, {int? initialTab}) {
    var sheetTab = initialTab ?? _selectedTab;
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, setSheetState) => Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: SizedBox(
                    height: MediaQuery.sizeOf(context).height * 0.68,
                    child: ValueListenableBuilder<int>(
                      valueListenable: _selectedPlyListenable,
                      builder: (context, selectedPly, _) {
                        final selectedMove =
                            selectedPly == 0
                                ? null
                                : report.moveAnalyses[selectedPly - 1];
                        return _insightsPanel(
                          report,
                          selectedMove,
                          selectedTab: sheetTab,
                          onTabSelected: (index) {
                            setSheetState(() => sheetTab = index);
                            setState(() => _selectedTab = index);
                          },
                          onRefresh: () => setSheetState(() {}),
                        );
                      },
                    ),
                  ),
                ),
          ),
    );
  }

  String _scoreForMover(int centipawns) {
    final pawns = centipawns / 100;
    return '${pawns >= 0 ? '+' : ''}${pawns.toStringAsFixed(2)}';
  }

  String _qualityJudgement(MoveQuality quality) {
    return switch (quality) {
      MoveQuality.book => 'is a book move',
      MoveQuality.brilliant => 'is brilliant',
      MoveQuality.great => 'is a great move',
      MoveQuality.best => 'is best',
      MoveQuality.excellent => 'is excellent',
      MoveQuality.good => 'is good',
      MoveQuality.inaccuracy => 'is an inaccuracy',
      MoveQuality.mistake => 'is a mistake',
      MoveQuality.miss => 'is a missed win',
      MoveQuality.blunder => 'is a blunder',
    };
  }

  Color _qualityColor(MoveQuality quality) {
    return switch (quality) {
      MoveQuality.book => AppColors.blue,
      MoveQuality.brilliant => const Color(0xFFB7A5FF),
      MoveQuality.great => const Color(0xFFB8EB8F),
      MoveQuality.best => AppColors.accent,
      MoveQuality.excellent => const Color(0xFF65C991),
      MoveQuality.good => AppColors.blue,
      MoveQuality.inaccuracy => AppColors.warning,
      MoveQuality.mistake => const Color(0xFFFF9F5A),
      MoveQuality.miss => const Color(0xFFFFD978),
      MoveQuality.blunder => const Color(0xFFC43643),
    };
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
                Row(
                  children: [
                    GameModeBadge(game: game, compact: true),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${game.event}  ·  ${game.date}  ·  ${game.timeControl}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 9,
                        ),
                      ),
                    ),
                  ],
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
    EngineEvaluation evaluation, {
    bool showToolbar = true,
  }) {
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
                    SizedBox(
                      width: side,
                      child: ChessBoard(
                        fen: widget.game.positions[_selectedPly],
                        boardAsset: _boardAsset,
                        pieceSet: _pieceSet,
                        lastMove: selectedMove?.move.uci,
                        suggestedMove:
                            _showBestMove
                                ? _selectedEngineLine(
                                      selectedMove,
                                      evaluation,
                                    )?.bestMove ??
                                    selectedMove?.before.bestMove ??
                                    evaluation.bestMove
                                : null,
                        moveRatingAsset: selectedMove?.quality.assetPath,
                        moveRatingLabel: selectedMove?.quality.englishLabel,
                        transitionFromFen: _animationFromFen,
                        animatedMove: _animationMove,
                        flipped: _flipped,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        if (showToolbar) ...[
          const SizedBox(height: 8),
          _boardToolbar(moveLabel, evaluation, selectedMove),
        ],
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
            AnimatedContainer(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeInOutCubic,
              width: 16,
              height: side * blackShare / 1000,
              color: const Color(0xFF303946),
            ),
            const Expanded(child: ColoredBox(color: Color(0xFFF2F1E9))),
          ],
        ),
      ),
    );
  }

  Widget _boardToolbar(
    String moveLabel,
    EngineEvaluation evaluation,
    MoveAnalysis? selectedMove,
  ) {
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
          _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
          _toggleReplay,
          _isPlaying ? 'Pause replay' : 'Play replay',
          disabled: widget.game.moves.isEmpty,
        ),
        const SizedBox(width: 4),
        _iconButton(
          Icons.lightbulb_outline_rounded,
          _toggleBestMove,
          _showBestMove ? 'Hide best move' : 'Show best move and reason',
          disabled: _selectedPly == 0 || selectedMove?.bestMove == null,
        ),
        const SizedBox(width: 4),
        SizedBox(
          width: 36,
          height: 36,
          child: IconButton.filledTonal(
            tooltip: 'Replay speed: ${['0.5×', '1×', '2×'][_playbackSpeed]}',
            onPressed: _cyclePlaybackSpeed,
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            icon: Text(
              ['0.5×', '1×', '2×'][_playbackSpeed],
              style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900),
            ),
          ),
        ),
        const SizedBox(width: 4),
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

  Widget _insightsPanel(
    AnalysisReport report,
    MoveAnalysis? selectedMove, {
    int? selectedTab,
    ValueChanged<int>? onTabSelected,
    VoidCallback? onRefresh,
  }) {
    const tabs = ['Summary', 'Moves', 'Coach', 'Engine'];
    final activeTab = selectedTab ?? _selectedTab;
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
                final selected = activeTab == index;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(11),
                      onTap: () {
                        if (onTabSelected != null) {
                          onTabSelected(index);
                        } else {
                          setState(() => _selectedTab = index);
                        }
                      },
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
                  key: ValueKey('$activeTab-$_selectedPly'),
                  child: switch (activeTab) {
                    1 => _movesPanel(report),
                    2 => _coachPanel(report, selectedMove),
                    3 => _enginePanel(
                      selectedMove?.before ?? report.evaluations[_selectedPly],
                      onRefresh: onRefresh,
                    ),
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

  EngineVariation? _selectedEngineLine(
    MoveAnalysis? selectedMove,
    EngineEvaluation evaluation,
  ) {
    final source = selectedMove?.before ?? evaluation;
    for (final line in source.alternativeLines) {
      if (line.rank == _selectedLineRank) return line;
    }
    return source.alternativeLines.isEmpty
        ? null
        : source.alternativeLines.first;
  }

  Widget _enginePanel(EngineEvaluation evaluation, {VoidCallback? onRefresh}) {
    final lines = evaluation.alternativeLines;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.memory_rounded, color: AppColors.accent, size: 16),
            const SizedBox(width: 6),
            const Text(
              'Engine lines',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
            ),
            const Spacer(),
            Text(
              '${lines.length} lines  ·  depth ${evaluation.depth}',
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 9,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child:
              lines.isEmpty
                  ? const Center(
                    child: Text(
                      'No engine variations are available for this position.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, fontSize: 11),
                    ),
                  )
                  : ListView.separated(
                    itemCount: lines.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final line = lines[index];
                      final selected = line.rank == _selectedLineRank;
                      return InkWell(
                        borderRadius: BorderRadius.circular(11),
                        onTap: () {
                          setState(() => _selectedLineRank = line.rank);
                          onRefresh?.call();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color:
                                selected
                                    ? AppColors.accent.withValues(alpha: 0.12)
                                    : AppColors.background,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color:
                                  selected
                                      ? AppColors.accent.withValues(alpha: 0.6)
                                      : AppColors.border,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 23,
                                height: 23,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceRaised,
                                  borderRadius: BorderRadius.circular(7),
                                ),
                                child: Text(
                                  '${line.rank}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      line.moves.take(8).join('  '),
                                      textDirection: TextDirection.ltr,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Depth ${line.depth}  ·  ${line.moves.length} half-moves',
                                      style: const TextStyle(
                                        color: AppColors.muted,
                                        fontSize: 8,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 7),
                              Text(
                                line.display,
                                textDirection: TextDirection.ltr,
                                style: TextStyle(
                                  color:
                                      line.whiteCentipawns >= 0
                                          ? AppColors.accent
                                          : AppColors.warning,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
        ),
      ],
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
            Tooltip(
              message: analysis.quality.englishLabel,
              child: Image.asset(
                analysis.quality.assetPath,
                width: 16,
                height: 16,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(width: 4),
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
    final bestMove = analysis?.bestMoveSan ?? analysis?.before.bestMove;
    final variation = analysis?.bestLineSan.take(5).toList() ?? const [];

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
