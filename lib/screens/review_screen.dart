import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:dartchess/dartchess.dart';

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
import '../widgets/review_primary_button.dart';

const _reviewCanvas = Color(0xFF282725);
const _reviewGreen = Color(0xFF86C34A);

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
  int _currentPosition = 0;
  int _currentDepth = 0;
  String _analysisStage = 'Preparing Stockfish';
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
  bool _reviewStarted = false;
  bool _retryActive = false;
  bool _retrySolved = false;
  Position? _retryPosition;
  String? _retrySelectedSquare;
  String? _retryMoveUci;
  String _retryFeedback = 'Find the strongest move in this position.';
  Set<String> _retryWrongSquares = const {};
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
      _currentPosition = 0;
      _currentDepth = 0;
      _analysisStage = 'Preparing Stockfish';
      _selectedPly = 0;
      _showBestMove = false;
      _isPlaying = false;
      _animationFromFen = null;
      _animationMove = null;
      _selectedLineRank = 1;
      _reviewStarted = false;
      _retryActive = false;
      _retrySolved = false;
      _retryPosition = null;
      _retrySelectedSquare = null;
      _retryMoveUci = null;
      _retryWrongSquares = const {};
      _retryFeedback = 'Find the strongest move in this position.';
    });
    _selectedPlyListenable.value = 0;
    _stopReplay();

    final analyzer = GameAnalyzer();
    _activeAnalyzer = analyzer;
    try {
      final report = await analyzer.analyze(
        widget.game,
        onProgress: (completed, total) {
          if (!mounted) return;
          setState(() {
            _completed = completed;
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
      _retryActive = false;
      _retrySolved = false;
      _retryPosition = null;
      _retrySelectedSquare = null;
      _retryMoveUci = null;
      _retryWrongSquares = const {};
      _retryFeedback = 'Find the strongest move in this position.';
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
    final report = _report;
    if (!_loading && _error == null && report != null && !_reviewStarted) {
      return GameSummaryScreen(
        report: report,
        coach: widget.coach,
        initialPly: _selectedPly,
        onStartReview: (ply) {
          if (!mounted) return;
          setState(() {
            _selectedPly = ply.clamp(0, widget.game.moves.length).toInt();
            _reviewStarted = true;
          });
          _selectedPlyListenable.value = _selectedPly;
        },
      );
    }

    return Scaffold(
      backgroundColor: _reviewCanvas,
      appBar: AppBar(
        backgroundColor: _reviewCanvas,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded, size: 27),
        ),
        title: const Text(
          'Game Review',
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 19),
        ),
        actions: [
          IconButton(
            tooltip: 'Analysis and engine lines',
            onPressed: report == null
                ? null
                : () => _openInsights(report, initialTab: 3),
            icon: const Icon(Icons.zoom_in_rounded, size: 25),
          ),
          PopupMenuButton<String>(
            tooltip: 'Review settings',
            icon: const Icon(Icons.settings_rounded, size: 25),
            onSelected: (value) {
              if (value == 'flip') {
                setState(() => _flipped = !_flipped);
                return;
              }
              if (value == 'sound') {
                setState(() => _soundEnabled = !_soundEnabled);
                return;
              }
              if (value == 'summary' && report != null) {
                _openSummary(report);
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
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'summary',
                child: Text('Game summary'),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(value: 'green', child: Text('Green board')),
              const PopupMenuItem(value: 'walnut', child: Text('Walnut board')),
              const PopupMenuItem(value: 'blue', child: Text('Blue board')),
              const PopupMenuDivider(),
              const PopupMenuItem(value: 'main', child: Text('Main pieces')),
              const PopupMenuItem(value: 'classic', child: Text('Classic pieces')),
              const PopupMenuItem(value: '8qetl', child: Text('Pixel pieces')),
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
              padding: const EdgeInsets.fromLTRB(10, 2, 10, 8),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.012),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey(
                    _loading ? 'loading' : _error != null ? 'error' : 'report',
                  ),
                  child: _loading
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
    var progress = total == 0 ? 0.0 : _completed / total;
    if (_currentDepth > 0 && _currentPosition > _completed && total > 0) {
      final withinPosition =
          (_currentDepth / GameAnalyzer.analysisDepth).clamp(0.0, 1.0);
      progress = ((_currentPosition - 1 + withinPosition) / total)
          .clamp(0.0, 1.0);
    }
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
                _analysisStage,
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
        _mobileCoachCard(report, selectedMove, evaluation),
        const SizedBox(height: 5),
        Expanded(
          child: _boardWorkspace(
            selectedMove,
            evaluation,
            showToolbar: false,
            showEvaluationBar: false,
            fenOverride: _retryActive ? _retryPosition?.fen : null,
            onSquareTap: _retryActive ? _onRetrySquareTap : null,
            selectedSquare: _retrySelectedSquare,
            legalTargets: _retryActive && _retrySelectedSquare != null
                ? _retryLegalTargetsFrom(_retrySelectedSquare!).toList()
                : const [],
            wrongSquares: _retryWrongSquares,
          ),
        ),
        const SizedBox(height: 4),
        _moveTimeline(report),
        const SizedBox(height: 2),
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
    final retrying = _retryActive;
    final headline = retrying
        ? (_retrySolved ? 'Correct move!' : 'Find the best move')
        : selectedMove == null
            ? commentary.headline(widget.coach)
            : '${selectedMove.move.san} ${_qualityJudgement(selectedMove.quality)}';
    final message = retrying
        ? _retryFeedback
        : selectedMove == null
            ? commentary.welcome(widget.coach, report.game)
            : _showBestMove
                ? commentary.bestMoveReason(widget.coach, selectedMove)
                : commentary.feedback(widget.coach, selectedMove);
    final score = retrying
        ? (_retrySolved ? 'SOLVED' : 'RETRY')
        : selectedMove == null
            ? evaluation.display
            : _scoreForMover(selectedMove.evaluationForMover);
    final qualityColor = selectedMove == null
        ? _reviewGreen
        : _qualityColor(selectedMove.quality);

    return SizedBox(
      height: 112,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 83,
            height: 108,
            child: Image.asset(
              widget.coach.asset,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
            ),
          ),
          Expanded(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(minHeight: 88),
                  padding: const EdgeInsets.fromLTRB(15, 12, 12, 11),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F3EE),
                    borderRadius: BorderRadius.circular(17),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 9,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    switchInCurve: Curves.easeOutCubic,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.08),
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
                            if (selectedMove != null && !retrying) ...[
                              Image.asset(
                                selectedMove.quality.assetPath,
                                width: 24,
                                height: 24,
                                errorBuilder: (_, _, _) => const SizedBox.shrink(),
                              ),
                              const SizedBox(width: 7),
                            ],
                            Expanded(
                              child: Text(
                                headline,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF292826),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: retrying && _retrySolved
                                    ? const Color(0xFFDFF0CF)
                                    : const Color(0xFFE7E6E1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                score,
                                textDirection: TextDirection.ltr,
                                style: TextStyle(
                                  color: retrying && _retrySolved
                                      ? const Color(0xFF4B8F35)
                                      : qualityColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Flexible(
                          child: Text(
                            message,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFF34322F),
                              fontSize: 12,
                              height: 1.34,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: -8,
                  top: 27,
                  child: CustomPaint(
                    size: const Size(12, 23),
                    painter: const _ReviewSpeechTailPainter(),
                  ),
                ),
              ],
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
    final canShow = selectedMove != null &&
        (selectedMove.bestLineSan.isNotEmpty ||
            selectedMove.before.alternativeLines.isNotEmpty);
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 1, 2, 3),
      child: Row(
        children: [
          _mobileAction(
            icon: Icons.visibility_outlined,
            label: 'Show',
            onPressed: canShow ? () => _openShowMoves(selectedMove) : null,
          ),
          _mobileAction(
            icon: Icons.star_outline_rounded,
            label: 'Best',
            selected: _showBestMove,
            onPressed: selectedMove?.bestMove == null ? null : _toggleBestMove,
          ),
          _mobileAction(
            icon: _retryActive ? Icons.close_rounded : Icons.replay_rounded,
            label: _retryActive ? 'Exit' : 'Retry',
            selected: _retryActive,
            onPressed: selectedMove?.bestMove == null
                ? null
                : (_retryActive ? _endRetry : _startRetry),
          ),
          const SizedBox(width: 4),
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 60,
              child: ReviewPrimaryButton(
                label: 'Next',
                onPressed: _selectedPly >= report.moveAnalyses.length
                    ? null
                    : () => _selectPly(_nextKeyPly(report)),
                height: 60,
                fontSize: 19,
                trailingIcon: Icons.arrow_forward_rounded,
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
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 60,
            decoration: BoxDecoration(
              color: selected
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 25,
                  color: !enabled
                      ? const Color(0xFF777571)
                      : selected
                          ? _reviewGreen
                          : const Color(0xFFD1CFCA),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: TextStyle(
                    color: enabled
                        ? const Color(0xFFD1CFCA)
                        : const Color(0xFF777571),
                    fontSize: 10,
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

  int _nextKeyPly(AnalysisReport report) {
    const keyQualities = {
      MoveQuality.brilliant,
      MoveQuality.great,
      MoveQuality.inaccuracy,
      MoveQuality.mistake,
      MoveQuality.miss,
      MoveQuality.blunder,
    };
    for (var index = _selectedPly; index < report.moveAnalyses.length; index++) {
      if (keyQualities.contains(report.moveAnalyses[index].quality)) {
        return index + 1;
      }
    }
    return report.moveAnalyses.length;
  }

  Future<void> _openShowMoves(MoveAnalysis? selectedMove) async {
    if (selectedMove == null) return;
    final lines = selectedMove.before.alternativeLines;
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF343331),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        final rows = <Widget>[];
        if (lines.isEmpty && selectedMove.bestLineSan.isNotEmpty) {
          rows.add(_showLineTile(
            rank: 1,
            score: selectedMove.before.display,
            moves: selectedMove.bestLineSan,
            onTap: () {
              setState(() {
                _selectedLineRank = 1;
                _showBestMove = true;
              });
              Navigator.pop(sheetContext);
            },
          ));
        } else {
          for (final line in lines) {
            final san = _uciLineToSan(
              widget.game.positions[_selectedPly - 1],
              line.moves,
            );
            rows.add(_showLineTile(
              rank: line.rank,
              score: line.display,
              moves: san,
              onTap: () {
                setState(() {
                  _selectedLineRank = line.rank;
                  _showBestMove = true;
                });
                Navigator.pop(sheetContext);
              },
            ));
          }
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Engine continuation',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Choose a line to display its first move on the board.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.62),
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: rows.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, index) => rows[index],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _showLineTile({
    required int rank,
    required String score,
    required List<String> moves,
    required VoidCallback onTap,
  }) {
    return Material(
      color: const Color(0xFF282725),
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 27,
                height: 27,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _reviewGreen.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$rank',
                  style: const TextStyle(
                    color: _reviewGreen,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  moves.isEmpty ? 'No continuation available' : moves.take(8).join('  '),
                  textDirection: TextDirection.ltr,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                score,
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                  color: _reviewGreen,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<String> _uciLineToSan(String fen, List<String> uciMoves) {
    try {
      Position position = Chess.fromSetup(Setup.parseFen(fen));
      final result = <String>[];
      for (final uci in uciMoves) {
        var move = Move.parse(uci);
        if (move == null || !position.isLegal(move)) break;
        if (move is NormalMove) move = position.normalizeMove(move);
        final next = position.makeSan(move);
        result.add(next.$2);
        position = next.$1;
      }
      return result;
    } on FormatException {
      return const [];
    } on StateError {
      return const [];
    }
  }

  void _startRetry() {
    if (_selectedPly == 0 || _report == null) return;
    final move = _report!.moveAnalyses[_selectedPly - 1];
    if (move.bestMove == null) return;
    try {
      final position = Chess.fromSetup(
        Setup.parseFen(widget.game.positions[_selectedPly - 1]),
      );
      setState(() {
        _retryActive = true;
        _retrySolved = false;
        _retryPosition = position;
        _retrySelectedSquare = null;
        _retryMoveUci = null;
        _retryWrongSquares = const {};
        _retryFeedback = 'Your turn. Find the strongest move in this position.';
        _showBestMove = false;
      });
    } on FormatException catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not reopen this position: $error')),
      );
    }
  }

  void _endRetry() {
    setState(() {
      _retryActive = false;
      _retrySolved = false;
      _retryPosition = null;
      _retrySelectedSquare = null;
      _retryMoveUci = null;
      _retryWrongSquares = const {};
      _retryFeedback = 'Find the strongest move in this position.';
    });
  }

  Set<String> _retryLegalTargetsFrom(String fromSquare) {
    final position = _retryPosition;
    if (position == null) return const {};
    final square = Square.parse(fromSquare);
    if (square == null) return const {};
    return (makeLegalMoves(position)[square] ?? const <Square>{})
        .map((target) => target.name)
        .toSet();
  }

  void _onRetrySquareTap(String square) {
    final position = _retryPosition;
    if (position == null || _retrySolved) return;
    final selected = _retrySelectedSquare;

    if (selected == null) {
      final targets = _retryLegalTargetsFrom(square);
      if (targets.isNotEmpty) {
        setState(() {
          _retrySelectedSquare = square;
          _retryWrongSquares = const {};
          _retryFeedback = 'Choose a highlighted square to play your move.';
        });
      }
      return;
    }

    if (selected == square) {
      setState(() => _retrySelectedSquare = null);
      return;
    }

    final targets = _retryLegalTargetsFrom(selected);
    if (!targets.contains(square)) {
      final nextTargets = _retryLegalTargetsFrom(square);
      setState(() {
        _retrySelectedSquare = nextTargets.isNotEmpty ? square : null;
        _retryWrongSquares = const {};
        _retryFeedback = 'Select one of the highlighted legal squares.';
      });
      return;
    }

    Move? proposed = Move.parse('${selected}${square}q');
    if (proposed == null || !position.isLegal(proposed)) {
      proposed = Move.parse('$selected$square');
    }
    if (proposed == null || !position.isLegal(proposed)) return;
    if (proposed is NormalMove) proposed = position.normalizeMove(proposed);

    final expected = _selectedPly == 0
        ? null
        : _report?.moveAnalyses[_selectedPly - 1].bestMove;
    final correct = expected != null &&
        proposed.uci.toLowerCase() == expected.toLowerCase();

    if (correct) {
      final played = position.makeSan(proposed);
      setState(() {
        _retryPosition = played.$1;
        _retryMoveUci = proposed!.uci;
        _retrySelectedSquare = null;
        _retryWrongSquares = const {};
        _retrySolved = true;
        _retryFeedback = 'Excellent! You found the engine’s top move.';
      });
    } else {
      setState(() {
        _retrySelectedSquare = null;
        _retryWrongSquares = {selected, square};
        _retryFeedback = 'Not quite. Try another move and look for the best idea.';
      });
    }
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
      MoveQuality.book => const Color(0xFFC6A47A),
      MoveQuality.brilliant => const Color(0xFF35C9B2),
      MoveQuality.great => const Color(0xFF79A9D6),
      MoveQuality.best => const Color(0xFF92C94E),
      MoveQuality.excellent => const Color(0xFF65BE67),
      MoveQuality.good => const Color(0xFFA7C77D),
      MoveQuality.inaccuracy => const Color(0xFFF2B65F),
      MoveQuality.mistake => const Color(0xFFE98B4F),
      MoveQuality.miss => const Color(0xFFD5A06F),
      MoveQuality.blunder => const Color(0xFFE34E45),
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
    bool showEvaluationBar = true,
    String? fenOverride,
    ValueChanged<String>? onSquareTap,
    String? selectedSquare,
    List<String> legalTargets = const [],
    Set<String> wrongSquares = const {},
  }) {
    final moveLabel = selectedMove == null
        ? 'Starting position'
        : '${selectedMove.move.moveNumber}${selectedMove.move.isWhite ? '.' : '...'} ${selectedMove.move.san}';
    final retrying = _retryActive;

    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final reservedWidth = showEvaluationBar ? 26.0 : 0.0;
              final side = math
                  .min(constraints.maxWidth - reservedWidth, constraints.maxHeight)
                  .clamp(150.0, 520.0)
                  .toDouble();
              final board = SizedBox(
                width: side,
                child: ChessBoard(
                  fen: fenOverride ?? widget.game.positions[_selectedPly],
                  boardAsset: _boardAsset,
                  pieceSet: _pieceSet,
                  lastMove: retrying
                      ? (_retrySolved ? _retryMoveUci : null)
                      : selectedMove?.move.uci,
                  suggestedMove: !retrying && _showBestMove
                      ? _selectedEngineLine(selectedMove, evaluation)?.bestMove ??
                          selectedMove?.before.bestMove ??
                          evaluation.bestMove
                      : null,
                  moveRatingAsset: retrying
                      ? (_retrySolved ? selectedMove?.quality.assetPath : null)
                      : selectedMove?.quality.assetPath,
                  moveRatingLabel: retrying
                      ? (_retrySolved ? selectedMove?.quality.englishLabel : null)
                      : selectedMove?.quality.englishLabel,
                  transitionFromFen: retrying ? null : _animationFromFen,
                  animatedMove: retrying ? null : _animationMove,
                  flipped: _flipped,
                  cornerRadius: 0,
                  showShadow: false,
                  moveHighlightColor: const Color(0xFFF6BD36),
                  suggestedMoveColor: const Color(0xFFF4A900),
                  onSquareTap: onSquareTap,
                  selectedSquare: selectedSquare,
                  legalTargets: legalTargets,
                  wrongSquares: wrongSquares,
                ),
              );

              return Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showEvaluationBar) ...[
                      _evaluationBar(evaluation.whiteCentipawns, side),
                      const SizedBox(width: 8),
                    ],
                    board,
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
            _summaryStat('WHITE', '${report.whiteAccuracy.toStringAsFixed(1)}%', AppColors.text),
            const SizedBox(width: 7),
            _summaryStat('BLACK', '${report.blackAccuracy.toStringAsFixed(1)}%', AppColors.muted),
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


class _ReviewSpeechTailPainter extends CustomPainter {
  const _ReviewSpeechTailPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(0, size.height * 0.48)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFF4F3EE));
  }

  @override
  bool shouldRepaint(covariant _ReviewSpeechTailPainter oldDelegate) => false;
}
