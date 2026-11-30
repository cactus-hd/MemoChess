import 'dart:async';
import 'dart:math' as math;

import 'package:dartchess/dartchess.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_theme.dart';
import '../models/coach.dart';
import '../models/puzzle_progress.dart';
import '../models/puzzle_stage.dart';
import '../services/puzzle_catalog.dart';
import '../services/puzzle_coach_commentary.dart';
import '../services/puzzle_progress_store.dart';
import '../services/puzzle_session_controller.dart';
import '../services/review_sound_service.dart';
import '../widgets/chess_board.dart';

class PuzzleSessionScreen extends StatefulWidget {
  const PuzzleSessionScreen({
    super.key,
    required this.catalog,
    required this.stage,
    required this.coach,
    required this.progressStore,
    required this.initialProgress,
  });

  final PuzzleCatalog catalog;
  final PuzzleStage stage;
  final Coach coach;
  final PuzzleProgressStore progressStore;
  final PuzzleProgress initialProgress;

  @override
  State<PuzzleSessionScreen> createState() => _PuzzleSessionScreenState();
}

class _PuzzleSessionScreenState extends State<PuzzleSessionScreen> {
  static const _soundPreferenceKey = 'puzzle_sounds_enabled';
  final ReviewSoundService _sounds = ReviewSoundService();
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();
  final Set<String> _persistedResults = {};
  late PuzzleProgress _progress = widget.initialProgress;
  late PuzzleSessionController _session;
  bool _soundEnabled = true;
  bool _busy = false;
  String? _selectedSquare;
  String? _clueSquare;
  String? _feedback;
  Set<String> _wrongSquares = const {};
  Timer? _feedbackTimer;

  @override
  void initState() {
    super.initState();
    _createSession();
    unawaited(_loadSoundSetting());
  }

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    _session.dispose();
    unawaited(_sounds.dispose());
    super.dispose();
  }

  void _createSession() {
    final puzzles = widget.catalog.createSession(
      widget.stage,
      solvedPuzzleIds: _progress.solvedPuzzleIds,
    );
    _session = PuzzleSessionController(stage: widget.stage, puzzles: puzzles);
  }

  Future<void> _loadSoundSetting() async {
    try {
      final enabled = await _preferences.getBool(_soundPreferenceKey);
      if (mounted && enabled != null) {
        setState(() => _soundEnabled = enabled);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load sound settings: $error')),
        );
      }
    }
  }

  Future<void> _toggleSound() async {
    final next = !_soundEnabled;
    setState(() => _soundEnabled = next);
    try {
      await _preferences.setBool(_soundPreferenceKey, next);
    } catch (error) {
      if (!mounted) return;
      setState(() => _soundEnabled = !next);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save sound settings: $error')),
      );
    }
  }

  Future<void> _onSquareTap(String square) async {
    if (_busy || _session.isReplying || _session.isCompleted) return;
    final selected = _selectedSquare;
    if (selected == null) {
      _selectIfMovable(square);
      return;
    }
    if (selected == square) {
      setState(() => _selectedSquare = null);
      return;
    }

    final legalTargets = _session.legalTargetsFrom(selected);
    if (legalTargets.contains(square)) {
      var promotion = 'q';
      final choices = _session.promotionChoices(selected, square);
      if (choices.length > 1) {
        final chosen = await _choosePromotion(choices);
        if (chosen == null || !mounted) return;
        promotion = chosen;
      } else if (choices.length == 1) {
        promotion = choices.single;
      }
      await _submitMove(selected, square, promotion);
      return;
    }

    if (_session.legalTargetsFrom(square).isNotEmpty) {
      setState(() {
        _selectedSquare = square;
        _wrongSquares = const {};
      });
      return;
    }
    setState(() => _selectedSquare = null);
  }

  void _selectIfMovable(String square) {
    final targets = _session.legalTargetsFrom(square);
    if (targets.isEmpty) return;
    setState(() {
      _selectedSquare = square;
      _wrongSquares = const {};
      _feedback = null;
    });
  }

  Future<String?> _choosePromotion(List<String> choices) => showDialog<String>(
    context: context,
    builder:
        (context) => AlertDialog(
          title: const Text('Choose a promotion'),
          content: Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            children: [
              for (final choice in choices)
                IconButton(
                  tooltip: _promotionName(choice),
                  iconSize: 38,
                  onPressed: () => Navigator.of(context).pop(choice),
                  icon: Text(
                    _promotionGlyph(choice, _session.currentPuzzle.solverSide),
                    style: const TextStyle(fontSize: 36),
                  ),
                ),
            ],
          ),
        ),
  );

  Future<void> _submitMove(String from, String to, String promotion) async {
    final puzzle = _session.currentPuzzle;
    setState(() {
      _busy = true;
      _selectedSquare = null;
      _clueSquare = null;
      _feedback = null;
      _wrongSquares = const {};
    });
    final result = await _session.submitMove(from, to, promotion: promotion);
    if (!mounted) return;

    if (result == PuzzleMoveResult.illegal) {
      setState(() => _busy = false);
      return;
    }
    _progress = _progress.recordedAttempt(puzzle.id);
    await _saveProgress();
    if (!mounted) return;

    if (result == PuzzleMoveResult.incorrect) {
      _playSound('illegal');
      setState(() {
        _busy = false;
        _wrongSquares = {from, to};
        _feedback = PuzzleCoachCommentary.incorrectMove(widget.coach, puzzle);
      });
      _clearFeedbackSoon();
      return;
    }

    _playSound('move-self');
    setState(() {
      _busy = false;
      _feedback =
          result == PuzzleMoveResult.solved
              ? PuzzleCoachCommentary.puzzleCompleted(
                widget.coach,
                puzzle,
                _session.results.last.stars,
              )
              : PuzzleCoachCommentary.correctMove(widget.coach, puzzle);
    });
    if (result == PuzzleMoveResult.solved) {
      await _recordPuzzleResult(puzzle.id);
      _playSound('game-end');
    }
  }

  Future<void> _requestHint() async {
    if (_busy || _session.isCompleted || _session.isReplying) return;
    final puzzle = _session.currentPuzzle;
    setState(() => _busy = true);
    try {
      final hint = await _session.requestHint();
      if (!mounted) return;
      _progress = _progress.recordedHint(puzzle.id);
      await _saveProgress();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _clueSquare = hint.highlightedSquare;
        _feedback = PuzzleCoachCommentary.hint(
          widget.coach,
          puzzle,
          hint.level,
        );
        if (hint.level == 2 && hint.highlightedSquare != null) {
          _feedback =
              '$_feedback The key piece is on ${hint.highlightedSquare}.';
        }
      });
      _playSound(hint.level == 3 ? 'move-self' : 'premove');
      if (_session.isCompleted) {
        await _recordPuzzleResult(puzzle.id);
        _playSound('game-end');
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _feedback = 'Could not load a hint: $error';
      });
    }
  }

  void _skipPuzzle() {
    if (_busy || _session.isCompleted) return;
    _session.skipPuzzle();
    setState(() {
      _selectedSquare = null;
      _feedback =
          'This puzzle was skipped. Keep going; you can retry the stage.';
    });
  }

  Future<void> _advancePuzzle() async {
    if (!_session.isCompleted || _busy) return;
    _session.nextPuzzle();
    setState(() {
      _selectedSquare = null;
      _clueSquare = null;
      _wrongSquares = const {};
      _feedback = null;
    });
    if (!_session.isSessionComplete) {
      _playSound('move-opponent');
      return;
    }

    // A stage is a self-contained practice session, not an unlock gate.
    // Finishing every puzzle (including skipped puzzles) always records the
    // stage as completed so Next Level is never blocked by a star threshold.
    final results = _session.results;
    final solvedCount = results.where((result) => result.solved).length;
    final perfectCount = results
        .where((result) => result.solved && result.stars == 3)
        .length;
    final stars = solvedCount == results.length && perfectCount == results.length
        ? 3
        : solvedCount >= (results.length * 0.7).ceil()
            ? 2
            : solvedCount > 0
                ? 1
                : 0;
    _progress = _progress.completedStage(widget.stage.id, stars);
    await _saveProgress();
    if (!mounted) return;
    _playSound('game-end');
    setState(() {});
  }

  Future<void> _recordPuzzleResult(String puzzleId) async {
    if (!_session.isCompleted || !_persistedResults.add(puzzleId)) return;
    final result = _session.results.lastWhere(
      (entry) => entry.puzzleId == puzzleId,
    );
    _progress = _progress.recordedPuzzleResult(puzzleId, result.stars);
    await _saveProgress();
  }

  Future<void> _saveProgress() async {
    try {
      await widget.progressStore.save(_progress);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save puzzle progress: $error')),
        );
      }
    }
  }

  Future<void> _restartStage() async {
    _session.dispose();
    _persistedResults.clear();
    _createSession();
    setState(() {
      _busy = false;
      _selectedSquare = null;
      _clueSquare = null;
      _feedback = null;
      _wrongSquares = const {};
    });
  }

  void _restartPuzzle() {
    if (_busy || _session.isReplying) return;
    _session.restartPuzzle();
    setState(() {
      _selectedSquare = null;
      _wrongSquares = const {};
      _feedback = null;
    });
  }

  void _playSound(String name) {
    if (_soundEnabled) unawaited(_sounds.play(name));
  }

  void _clearFeedbackSoon() {
    _feedbackTimer?.cancel();
    _feedbackTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() => _wrongSquares = const {});
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: AnimatedBuilder(
        animation: _session,
        builder: (context, _) {
          if (_session.isSessionComplete) return _stageResult();
          return LayoutBuilder(
            builder: (context, constraints) {
              final landscape =
                  constraints.maxWidth > constraints.maxHeight * 1.15;
              return Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: Column(
                  children: [
                    _appBar(),
                    const SizedBox(height: 4),
                    _progressStrip(),
                    const SizedBox(height: 8),
                    Expanded(
                      child:
                          landscape
                              ? Row(
                                children: [
                                  Expanded(flex: 6, child: _board()),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    flex: 4,
                                    child: SingleChildScrollView(
                                      child: _controlsColumn(landscape: true),
                                    ),
                                  ),
                                ],
                              )
                              : Column(
                                children: [
                                  Expanded(child: _board()),
                                  const SizedBox(height: 8),
                                  _controlsColumn(landscape: false),
                                ],
                              ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    ),
  );

  Widget _appBar() => Row(
    children: [
      IconButton(
        tooltip: 'Back to journey',
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      const SizedBox(width: 2),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Stage ${widget.stage.id} · ${widget.stage.title}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
            ),
            Text(
              _session.isBoss ? 'Boss puzzle' : widget.stage.chapter,
              style: const TextStyle(color: AppColors.muted, fontSize: 10),
            ),
          ],
        ),
      ),
      IconButton(
        tooltip: _soundEnabled ? 'Mute puzzle sounds' : 'Enable puzzle sounds',
        onPressed: _toggleSound,
        icon: Icon(
          _soundEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
          size: 20,
        ),
      ),
    ],
  );

  Widget _progressStrip() => Row(
    children: [
      Text(
        'Puzzle ${_session.puzzleNumber}/${_session.totalPuzzles}',
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: _session.puzzleNumber / _session.totalPuzzles,
            minHeight: 5,
            backgroundColor: AppColors.surfaceRaised,
            valueColor: const AlwaysStoppedAnimation(AppColors.accent),
          ),
        ),
      ),
      const SizedBox(width: 10),
      Row(
        children: List.generate(
          3,
          (index) => Icon(
            index < _earnedPuzzleStars()
                ? Icons.star_rounded
                : Icons.star_border_rounded,
            color: AppColors.warning,
            size: 16,
          ),
        ),
      ),
    ],
  );

  int _earnedPuzzleStars() {
    if (_session.isCompleted && _session.results.isNotEmpty) {
      return _session.results.last.stars;
    }
    if (_session.wasRevealed) return 1;
    if (_session.mistakes > 0 || _session.hintLevel > 0) return 2;
    return 3;
  }

  Widget _board() => LayoutBuilder(
    builder: (context, constraints) {
      final side = math.min(
        math.min(constraints.maxWidth, constraints.maxHeight),
        480.0,
      );
      return Center(
        child: SizedBox.square(
          dimension: side,
          child: ChessBoard(
            fen: _session.fen,
            boardAsset: 'assets/boards/green.png',
            pieceSet: 'main',
            flipped: _session.currentPuzzle.solverSide == Side.black,
            lastMove: _session.lastMove,
            transitionFromFen: _session.transitionFromFen,
            animatedMove: _session.lastMove,
            onSquareTap: _onSquareTap,
            selectedSquare: _selectedSquare,
            legalTargets:
                _selectedSquare == null
                    ? const []
                    : _session.legalTargetsFrom(_selectedSquare!).toList(),
            clueSquare: _clueSquare,
            wrongSquares: _wrongSquares,
          ),
        ),
      );
    },
  );

  Widget _controlsColumn({required bool landscape}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      _coachCard(),
      const SizedBox(height: 8),
      if (_session.isCompleted)
        _resolvedCard()
      else
        _actionRow(landscape: landscape),
    ],
  );

  Widget _coachCard() => AnimatedContainer(
    duration: const Duration(milliseconds: 180),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: widget.coach.color.withValues(alpha: 0.3)),
    ),
    child: Row(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: widget.coach.color.withValues(alpha: 0.16),
          child: Image.asset(widget.coach.asset),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    widget.coach.name,
                    style: TextStyle(
                      color: widget.coach.color,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Spacer(),
                  _themeChip(),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                _feedback ??
                    PuzzleCoachCommentary.stageIntro(
                      widget.coach,
                      widget.stage,
                    ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, height: 1.35),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _themeChip() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: AppColors.surfaceRaised,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      _session.isCompleted && widget.stage.themeIds.isEmpty
          ? _session.currentPuzzle.themeIds.join(' · ')
          : _session.themeLabel,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(color: AppColors.accent, fontSize: 9),
    ),
  );

  Widget _actionRow({required bool landscape}) => Wrap(
    alignment: landscape ? WrapAlignment.start : WrapAlignment.center,
    spacing: 8,
    runSpacing: 4,
    children: [
      _ActionButton(
        icon: Icons.lightbulb_outline_rounded,
        label:
            _session.hintLevel >= 3
                ? 'Hint used'
                : 'Hint ${_session.hintLevel}/3',
        onPressed: _busy || _session.hintLevel >= 3 ? null : _requestHint,
        prominent: true,
      ),
      _ActionButton(
        icon: Icons.replay_rounded,
        label: 'Restart',
        onPressed: _busy || _session.isReplying ? null : _restartPuzzle,
      ),
      _ActionButton(
        icon: Icons.skip_next_rounded,
        label: 'Skip',
        onPressed: _busy || _session.isReplying ? null : _skipPuzzle,
      ),
    ],
  );

  Widget _resolvedCard() {
    final result = _session.results.last;
    final line = _session.currentPuzzle.solutionSan.join(' ');
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              result.solved
                  ? AppColors.accent.withValues(alpha: 0.45)
                  : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                result.solved
                    ? Icons.check_circle_rounded
                    : Icons.skip_next_rounded,
                color: result.solved ? AppColors.accent : AppColors.muted,
                size: 19,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  result.solved
                      ? '${result.stars} stars · ${_session.isBoss ? 'Boss solved' : 'Puzzle solved'}'
                      : 'Puzzle skipped',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          if (result.solved) ...[
            const SizedBox(height: 5),
            Text(
              'Correct line: $line',
              style: const TextStyle(color: AppColors.muted, fontSize: 10),
            ),
            const SizedBox(height: 3),
            Text(
              _explanation(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 10,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 9),
          FilledButton(
            onPressed: _advancePuzzle,
            child: Text(
              _session.puzzleNumber < _session.totalPuzzles
                  ? 'Next Puzzle'
                  : 'Finish Stage',
            ),
          ),
        ],
      ),
    );
  }

  String _explanation() {
    if (widget.stage.themeIds.isEmpty) {
      return 'Mixed tactics: identify the actual threat and calculate the forcing line.';
    }
    return switch (_session.themeLabel) {
      'Mate in One' =>
        'Checkmate leaves the king with no legal escape, capture, or block.',
      'Fork' => 'The move creates threats against more than one target.',
      'Pin' => 'Moving the pinned piece would expose something more valuable.',
      'Skewer' =>
        'The front target is forced to move, exposing the piece behind it.',
      'Promotion' || 'Underpromotion' =>
        'The pawn promotes to the piece that best fits this position.',
      'Double Check' =>
        'The king must answer two checks at once, so its choices are limited.',
      'Discovered Attack' || 'Discovered Check' =>
        'Moving the blocker reveals a second line of attack.',
      'Deflection' =>
        'The defender is pulled away from the task it was protecting.',
      _ =>
        '${_session.themeLabel}: calculate the forcing continuation before moving.',
    };
  }

  Future<void> _continueNextStage() async {
    if (widget.stage.id >= PuzzleStage.totalStageCount) {
      if (mounted) Navigator.of(context).pop();
      return;
    }

    final nextStage = PuzzleStage.byId(widget.stage.id + 1);
    if (nextStage == null) {
      if (mounted) Navigator.of(context).pop();
      return;
    }

    _progress = _progress.openedStage(nextStage.id);
    await _saveProgress();
    if (!mounted) return;
    final nextProgress = _progress;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => PuzzleSessionScreen(
          catalog: widget.catalog,
          stage: nextStage,
          coach: widget.coach,
          progressStore: widget.progressStore,
          initialProgress: nextProgress,
        ),
      ),
    );
  }

  Widget _stageResult() {
    final results = _session.results;
    final solvedCount = results.where((result) => result.solved).length;
    final totalCount = _session.totalPuzzles;
    final stars = _progress.stageStarsById[widget.stage.id] ?? 0;
    final isFinalStage = widget.stage.id == PuzzleStage.totalStageCount;

    return Container(
      color: AppColors.background,
      child: Center(
        child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 92,
                    height: 92,
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.accent.withValues(alpha: 0.32),
                      ),
                    ),
                    child: Image.asset(
                      widget.coach.asset,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.emoji_events_rounded,
                        color: AppColors.accent,
                        size: 48,
                      ),
                    ),
                  ),
                  const SizedBox(height: 17),
                  Text(
                    isFinalStage ? 'Training path complete!' : 'Level finished',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    isFinalStage
                        ? 'You reached the end of all 60 levels. Keep practising any level to improve your score.'
                        : 'Good work. Your next level is ready whenever you are.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 17),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      3,
                      (index) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: Icon(
                          index < stars
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: AppColors.warning,
                          size: 34,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _resultStat(
                            '$solvedCount/$totalCount',
                            'SOLVED',
                            Icons.check_circle_outline_rounded,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 42,
                          color: AppColors.border,
                        ),
                        Expanded(
                          child: _resultStat(
                            '${_session.totalStars}/${totalCount * 3}',
                            'PUZZLE STARS',
                            Icons.stars_rounded,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 42,
                          color: AppColors.border,
                        ),
                        Expanded(
                          child: _resultStat(
                            '$stars/3',
                            'LEVEL SCORE',
                            Icons.emoji_events_outlined,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _continueNextStage,
                      icon: Icon(
                        isFinalStage
                            ? Icons.map_outlined
                            : Icons.arrow_forward_rounded,
                      ),
                      label: Text(
                        isFinalStage ? 'Back to training path' : 'Next Level',
                      ),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _restartStage,
                          icon: const Icon(Icons.replay_rounded, size: 17),
                          label: const Text('Replay level'),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.grid_view_rounded, size: 17),
                          label: const Text('All levels'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '${widget.stage.title} · ${widget.stage.chapter}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
        ),
      ),
    );
  }

  Widget _resultStat(String value, String label, IconData icon) => Column(
    children: [
      Icon(icon, color: AppColors.accent, size: 17),
      const SizedBox(height: 5),
      Text(
        value,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900),
      ),
      const SizedBox(height: 2),
      Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: AppColors.muted,
          fontSize: 8,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.4,
        ),
      ),
    ],
  );

  String _promotionName(String role) => switch (role) {
    'q' => 'Queen',
    'r' => 'Rook',
    'b' => 'Bishop',
    _ => 'Knight',
  };

  String _promotionGlyph(String role, Side side) {
    const white = {'q': '♕', 'r': '♖', 'b': '♗', 'n': '♘'};
    const black = {'q': '♛', 'r': '♜', 'b': '♝', 'n': '♞'};
    return (side == Side.white ? white : black)[role] ?? role;
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.prominent = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool prominent;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onPressed,
    icon: Icon(icon, size: 17),
    label: Text(label, style: const TextStyle(fontSize: 11)),
    style: OutlinedButton.styleFrom(
      foregroundColor: prominent ? AppColors.accent : AppColors.text,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      side: BorderSide(
        color:
            prominent
                ? AppColors.accent.withValues(alpha: 0.6)
                : AppColors.border,
      ),
    ),
  );
}
