import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/coach.dart';
import '../models/puzzle_progress.dart';
import '../models/puzzle_stage.dart';
import '../services/puzzle_catalog.dart';
import '../services/puzzle_coach_commentary.dart';
import '../services/puzzle_progress_store.dart';
import 'puzzle_session_screen.dart';

class PuzzleHomeScreen extends StatefulWidget {
  const PuzzleHomeScreen({super.key, required this.coach});

  final Coach coach;

  @override
  State<PuzzleHomeScreen> createState() => _PuzzleHomeScreenState();
}

class _PuzzleHomeScreenState extends State<PuzzleHomeScreen> {
  final PuzzleProgressStore _progressStore = PuzzleProgressStore();
  late Future<(PuzzleCatalog, PuzzleProgress)> _loadFuture;

  @override
  void initState() {
    super.initState();
    _loadFuture = _load();
  }

  Future<(PuzzleCatalog, PuzzleProgress)> _load() async {
    final catalog = await PuzzleCatalog.load();
    final progress = await _progressStore.load();
    return (catalog, progress);
  }

  Future<void> _reload() async {
    setState(() => _loadFuture = _load());
    await _loadFuture;
  }

  Future<void> _previewStage(
    PuzzleCatalog catalog,
    PuzzleProgress progress,
    PuzzleStage stage,
  ) async {
    if (stage.id > progress.unlockedStageId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Complete the previous stage to unlock this one.'),
        ),
      );
      return;
    }

    final shouldStart = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder:
          (context) => _StagePreviewSheet(
            coach: widget.coach,
            stage: stage,
            bestStars: progress.stageStarsById[stage.id] ?? 0,
            isCompleted: progress.completedStageIds.contains(stage.id),
          ),
    );
    if (shouldStart != true || !mounted) return;

    final updatedProgress = progress.openedStage(stage.id);
    await _progressStore.save(updatedProgress);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder:
            (_) => PuzzleSessionScreen(
              catalog: catalog,
              stage: stage,
              coach: widget.coach,
              progressStore: _progressStore,
              initialProgress: updatedProgress,
            ),
      ),
    );
    if (mounted) await _reload();
  }

  Future<void> _continue(PuzzleCatalog catalog, PuzzleProgress progress) async {
    final stage = PuzzleStage.byId(progress.unlockedStageId);
    if (stage != null) await _previewStage(catalog, progress, stage);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<(PuzzleCatalog, PuzzleProgress)>(
          future: _loadFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _loadError(snapshot.error!);
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final (catalog, progress) = snapshot.data!;
            return _journey(catalog, progress);
          },
        ),
      ),
    );
  }

  Widget _journey(PuzzleCatalog catalog, PuzzleProgress progress) {
    final completedCount = progress.completedStageIds.length;
    final progressValue = completedCount / PuzzleStage.all.length;
    final chapters = <String, List<PuzzleStage>>{};
    for (final stage in PuzzleStage.all) {
      chapters.putIfAbsent(stage.chapter, () => []).add(stage);
    }

    return CustomScrollView(
      key: const PageStorageKey<String>('puzzle-journey'),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _topBar(),
              const SizedBox(height: 18),
              _journeyHeader(progress, completedCount, progressValue),
              const SizedBox(height: 18),
              _continueButton(catalog, progress),
              const SizedBox(height: 24),
              for (final entry in chapters.entries) ...[
                _chapterHeader(entry.key, entry.value.first.id),
                const SizedBox(height: 8),
                _chapterPath(catalog, progress, entry.value),
                const SizedBox(height: 24),
              ],
              _attribution(),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _topBar() => Row(
    children: [
      IconButton(
        tooltip: 'Back',
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      const SizedBox(width: 4),
      const Text(
        'PUZZLE TRAINING',
        style: TextStyle(
          color: AppColors.muted,
          fontSize: 11,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.8,
        ),
      ),
      const Spacer(),
      Image.asset(widget.coach.asset, width: 34, height: 34),
      const SizedBox(width: 8),
      Text(
        widget.coach.name,
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
      ),
    ],
  );

  Widget _journeyHeader(
    PuzzleProgress progress,
    int completedCount,
    double progressValue,
  ) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          widget.coach.color.withValues(alpha: 0.18),
          AppColors.surface,
          AppColors.surface,
        ],
      ),
      border: Border.all(color: widget.coach.color.withValues(alpha: 0.34)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tactics Journey',
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: widget.coach.color.withValues(alpha: 0.14),
              child: Image.asset(widget.coach.asset),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                PuzzleCoachCommentary.stageIntro(
                  widget.coach,
                  PuzzleStage.all[progress.unlockedStageId - 1],
                ),
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 12,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            _stat(Icons.flag_rounded, '$completedCount / 20', 'stages'),
            const SizedBox(width: 20),
            _stat(Icons.star_rounded, '${progress.totalStars}', 'stars'),
            const Spacer(),
            Text(
              '${(progressValue * 100).round()}%',
              style: const TextStyle(
                color: AppColors.accent,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: progressValue,
            minHeight: 6,
            backgroundColor: AppColors.surfaceRaised,
            valueColor: const AlwaysStoppedAnimation(AppColors.accent),
          ),
        ),
      ],
    ),
  );

  Widget _stat(IconData icon, String value, String label) => Row(
    children: [
      Icon(icon, size: 15, color: AppColors.warning),
      const SizedBox(width: 5),
      Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
      ),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
    ],
  );

  Widget _continueButton(PuzzleCatalog catalog, PuzzleProgress progress) =>
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: () => _continue(catalog, progress),
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text('Continue · Stage ${progress.unlockedStageId}'),
        ),
      );

  Widget _chapterHeader(String title, int firstStageId) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 4),
    child: Row(
      children: [
        Container(
          width: 4,
          height: 30,
          decoration: BoxDecoration(
            color: AppColors.accent,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
        const SizedBox(width: 11),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
            Text(
              'Stages $firstStageId–${firstStageId + 4}',
              style: const TextStyle(color: AppColors.muted, fontSize: 11),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _chapterPath(
    PuzzleCatalog catalog,
    PuzzleProgress progress,
    List<PuzzleStage> stages,
  ) => Stack(
    children: [
      Positioned(
        top: 28,
        bottom: 28,
        left: 0,
        right: 0,
        child: Center(child: Container(width: 2, color: AppColors.border)),
      ),
      Column(
        children: [
          for (var index = 0; index < stages.length; index++)
            _stageNode(catalog, progress, stages[index], index.isEven),
        ],
      ),
    ],
  );

  Widget _stageNode(
    PuzzleCatalog catalog,
    PuzzleProgress progress,
    PuzzleStage stage,
    bool alignLeft,
  ) {
    final isLocked = stage.id > progress.unlockedStageId;
    final isCompleted = progress.completedStageIds.contains(stage.id);
    final isCurrent = stage.id == progress.unlockedStageId;
    final color =
        isCurrent
            ? AppColors.accent
            : isCompleted
            ? AppColors.warning
            : AppColors.surfaceRaised;
    final stars = progress.stageStarsById[stage.id] ?? 0;
    final node = Semantics(
      button: true,
      label:
          isLocked
              ? 'Stage ${stage.id}, locked'
              : 'Stage ${stage.id}, ${stage.title}',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => _previewStage(catalog, progress, stage),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(
              color: isCurrent ? Colors.white.withValues(alpha: 0.65) : color,
              width: isCurrent ? 2 : 1,
            ),
            boxShadow:
                isCurrent
                    ? [
                      BoxShadow(
                        color: AppColors.accent.withValues(alpha: 0.24),
                        blurRadius: 18,
                        spreadRadius: 2,
                      ),
                    ]
                    : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isLocked
                    ? Icons.lock_rounded
                    : isCompleted
                    ? Icons.check_rounded
                    : Icons.extension_rounded,
                size: 20,
                color: isCurrent ? AppColors.background : AppColors.text,
              ),
              Text(
                '$stars ★',
                style: TextStyle(
                  color: isCurrent ? AppColors.background : AppColors.warning,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final title = Column(
      crossAxisAlignment:
          alignLeft ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'STAGE ${stage.id.toString().padLeft(2, '0')}',
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 9,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          stage.title,
          textAlign: alignLeft ? TextAlign.right : TextAlign.left,
          style: TextStyle(
            fontWeight: isCurrent ? FontWeight.w900 : FontWeight.w700,
            fontSize: 12,
            color: isLocked ? AppColors.muted : AppColors.text,
          ),
        ),
      ],
    );

    return SizedBox(
      height: 82,
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment:
                  alignLeft ? Alignment.centerRight : Alignment.centerLeft,
              child: alignLeft ? title : const SizedBox.shrink(),
            ),
          ),
          const SizedBox(width: 14),
          node,
          const SizedBox(width: 14),
          Expanded(
            child: Align(
              alignment:
                  alignLeft ? Alignment.centerRight : Alignment.centerLeft,
              child: alignLeft ? const SizedBox.shrink() : title,
            ),
          ),
        ],
      ),
    );
  }

  Widget _attribution() => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 8),
    child: Text(
      'Puzzle data: Lichess Puzzle Database (Public Domain / CC0-1.0). '
      'ChessMemo is not affiliated with or endorsed by Lichess.',
      textAlign: TextAlign.center,
      style: TextStyle(color: AppColors.muted, fontSize: 10, height: 1.45),
    ),
  );

  Widget _loadError(Object error) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.danger,
            size: 36,
          ),
          const SizedBox(height: 12),
          const Text(
            'Puzzle training could not be loaded.',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          Text(
            '$error',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => setState(() => _loadFuture = _load()),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );
}

class _StagePreviewSheet extends StatelessWidget {
  const _StagePreviewSheet({
    required this.coach,
    required this.stage,
    required this.bestStars,
    required this.isCompleted,
  });

  final Coach coach;
  final PuzzleStage stage;
  final int bestStars;
  final bool isCompleted;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'STAGE ${stage.id.toString().padLeft(2, '0')}',
              style: const TextStyle(
                color: AppColors.accent,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.3,
              ),
            ),
            const Spacer(),
            Text(
              bestStars == 0 ? 'Not completed' : 'Best  $bestStars / 3 ★',
              style: const TextStyle(color: AppColors.warning, fontSize: 11),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          stage.title,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 6),
        Text(
          stage.skill,
          style: const TextStyle(color: AppColors.text, fontSize: 14),
        ),
        const SizedBox(height: 6),
        Text(
          stage.description,
          style: const TextStyle(
            color: AppColors.muted,
            height: 1.4,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            _InfoChip(label: '${stage.normalPuzzleCount} puzzles + 1 boss'),
            _InfoChip(
              label: 'Puzzle difficulty ${stage.ratingMin}–${stage.ratingMax}',
            ),
            if (stage.id != 20) _InfoChip(label: stage.themeIds.join(' · ')),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Image.asset(coach.asset, width: 42, height: 42),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                PuzzleCoachCommentary.stageIntro(coach, stage),
                style: const TextStyle(fontSize: 12, height: 1.4),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(true),
            icon: Icon(
              isCompleted ? Icons.replay_rounded : Icons.play_arrow_rounded,
            ),
            label: Text(isCompleted ? 'Replay Stage' : 'Start Stage'),
          ),
        ),
      ],
    ),
  );
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.surfaceRaised,
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: AppColors.border),
    ),
    child: Text(
      label,
      style: const TextStyle(color: AppColors.muted, fontSize: 10),
    ),
  );
}
