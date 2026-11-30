import 'dart:math';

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

  Future<void> _openStage(
    PuzzleCatalog catalog,
    PuzzleProgress progress,
    PuzzleStage stage,
  ) async {
    final shouldStart = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => _StagePreviewSheet(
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
        builder: (_) => PuzzleSessionScreen(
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

  Future<void> _continue(
    PuzzleCatalog catalog,
    PuzzleProgress progress,
  ) async {
    final stage = PuzzleStage.byId(
      progress.unlockedStageId.clamp(1, PuzzleStage.totalStageCount).toInt(),
    );
    if (stage != null) await _openStage(catalog, progress, stage);
  }

  Future<void> _surpriseMe(
    PuzzleCatalog catalog,
    PuzzleProgress progress,
  ) async {
    final stages = PuzzleStage.all;
    final stage = stages[Random().nextInt(stages.length)];
    await _openStage(catalog, progress, stage);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FutureBuilder<(PuzzleCatalog, PuzzleProgress)>(
          future: _loadFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) return _loadError(snapshot.error!);
            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.accent),
              );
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
    final progressValue = completedCount / PuzzleStage.totalStageCount;
    final chapters = <String, List<PuzzleStage>>{};
    for (final stage in PuzzleStage.all) {
      chapters.putIfAbsent(stage.chapter, () => <PuzzleStage>[]).add(stage);
    }
    final continueStage = progress.unlockedStageId
        .clamp(1, PuzzleStage.totalStageCount)
        .toInt();

    return CustomScrollView(
      key: const PageStorageKey<String>('puzzle-training-home'),
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _topBar(),
              const SizedBox(height: 18),
              _hero(progress, completedCount, progressValue, catalog),
              const SizedBox(height: 14),
              _stats(progress, completedCount),
              const SizedBox(height: 22),
              _continueCard(
                catalog,
                progress,
                continueStage,
                completedCount == PuzzleStage.totalStageCount,
              ),
              const SizedBox(height: 10),
              _surpriseButton(catalog, progress),
              const SizedBox(height: 26),
              _sectionHeading(
                'Your training path',
                '60 open levels · choose any stage',
              ),
              const SizedBox(height: 14),
              for (final entry in chapters.entries) ...[
                _chapterHeading(entry.key, entry.value),
                const SizedBox(height: 11),
                _stageGrid(catalog, progress, entry.value),
                const SizedBox(height: 25),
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
        visualDensity: VisualDensity.compact,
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
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.psychology_alt_rounded,
                color: AppColors.accent, size: 16),
            const SizedBox(width: 6),
            Text(
              widget.coach.name,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _hero(
    PuzzleProgress progress,
    int completedCount,
    double progressValue,
    PuzzleCatalog catalog,
  ) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF3A4930), Color(0xFF303A2D), AppColors.surface],
      ),
      border: Border.all(color: AppColors.accent.withValues(alpha: 0.38)),
      boxShadow: [
        BoxShadow(
          color: AppColors.accent.withValues(alpha: 0.08),
          blurRadius: 25,
          offset: const Offset(0, 12),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Text(
                      'TACTICS LAB',
                      style: TextStyle(
                        color: Color(0xFFB9E58B),
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 13),
                  const Text(
                    'See the move.\nOwn the position.',
                    style: TextStyle(
                      fontSize: 24,
                      height: 1.08,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${catalog.totalPuzzleCount} curated puzzles across 60 levels.',
                    style: const TextStyle(
                      color: Color(0xFFCFD2C9),
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: AppColors.background.withValues(alpha: 0.45),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
              ),
              padding: const EdgeInsets.all(9),
              child: Image.asset(
                widget.coach.asset,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.school_rounded,
                  color: AppColors.accent,
                  size: 34,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: Text(
                PuzzleCoachCommentary.stageIntro(
                  widget.coach,
                  PuzzleStage.all[
                    progress.unlockedStageId
                        .clamp(1, PuzzleStage.totalStageCount)
                        .toInt() -
                    1
                  ],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${(progressValue * 100).round()}%',
              style: const TextStyle(
                color: Color(0xFFB9E58B),
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: progressValue.clamp(0.0, 1.0).toDouble(),
            minHeight: 6,
            backgroundColor: Colors.black.withValues(alpha: 0.22),
            valueColor: const AlwaysStoppedAnimation(AppColors.accent),
          ),
        ),
      ],
    ),
  );

  Widget _stats(PuzzleProgress progress, int completedCount) => Row(
    children: [
      Expanded(
        child: _statTile(
          Icons.check_circle_outline_rounded,
          '${progress.totalPuzzlesSolved}',
          'SOLVED',
          AppColors.accent,
        ),
      ),
      const SizedBox(width: 9),
      Expanded(
        child: _statTile(
          Icons.flag_outlined,
          '$completedCount/60',
          'LEVELS',
          AppColors.blue,
        ),
      ),
      const SizedBox(width: 9),
      Expanded(
        child: _statTile(
          Icons.star_rounded,
          '${progress.totalStars}',
          'STARS',
          AppColors.warning,
        ),
      ),
    ],
  );

  Widget _statTile(IconData icon, String value, String label, Color color) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 17),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 8,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      );

  Widget _continueCard(
    PuzzleCatalog catalog,
    PuzzleProgress progress,
    int stageId,
    bool allCompleted,
  ) {
    final stage = PuzzleStage.byId(stageId)!;
    return Material(
      color: AppColors.accent,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: () => _continue(catalog, progress),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.background.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: AppColors.background,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      allCompleted ? 'REPLAY FINAL LEVEL' : 'PICK UP WHERE YOU LEFT OFF',
                      style: const TextStyle(
                        color: Color(0xFF25331E),
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Level $stageId · ${stage.title}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.background,
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_rounded,
                color: AppColors.background,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _surpriseButton(PuzzleCatalog catalog, PuzzleProgress progress) =>
      SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () => _surpriseMe(catalog, progress),
          icon: const Icon(Icons.shuffle_rounded, size: 17),
          label: const Text('Surprise me · Random level'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.text,
            side: const BorderSide(color: AppColors.border),
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      );

  Widget _sectionHeading(String title, String subtitle) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 10)),
          ],
        ),
      ),
      const Icon(Icons.grid_view_rounded, color: AppColors.muted, size: 19),
    ],
  );

  Widget _chapterHeading(String title, List<PuzzleStage> stages) => Padding(
    padding: const EdgeInsets.only(left: 2),
    child: Row(
      children: [
        Container(
          width: 4,
          height: 29,
          decoration: BoxDecoration(
            color: AppColors.accent,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
              Text(
                'Levels ${stages.first.id}–${stages.last.id}',
                style: const TextStyle(color: AppColors.muted, fontSize: 9),
              ),
            ],
          ),
        ),
        Text(
          '${stages.length} LEVELS',
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 8,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
      ],
    ),
  );

  Widget _stageGrid(
    PuzzleCatalog catalog,
    PuzzleProgress progress,
    List<PuzzleStage> stages,
  ) => LayoutBuilder(
    builder: (context, constraints) {
      final width = (constraints.maxWidth - 10) / 2;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final stage in stages)
            _stageTile(
              catalog,
              progress,
              stage,
              width,
              isCurrent: stage.id == progress.unlockedStageId,
              isCompleted: progress.completedStageIds.contains(stage.id),
            ),
        ],
      );
    },
  );

  Widget _stageTile(
    PuzzleCatalog catalog,
    PuzzleProgress progress,
    PuzzleStage stage,
    double width, {
    required bool isCurrent,
    required bool isCompleted,
  }) => SizedBox(
    width: width,
    child: Material(
      color: isCurrent
          ? const Color(0xFF35442E)
          : AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openStage(catalog, progress, stage),
        child: Container(
          constraints: const BoxConstraints(minHeight: 82),
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isCurrent
                  ? AppColors.accent
                  : isCompleted
                      ? AppColors.accent.withValues(alpha: 0.36)
                      : AppColors.border,
              width: isCurrent ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isCompleted
                      ? AppColors.accent.withValues(alpha: 0.16)
                      : AppColors.surfaceRaised,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: isCompleted
                    ? const Icon(Icons.check_rounded, color: AppColors.accent, size: 20)
                    : Text(
                        '${stage.id.toString().padLeft(2, '0')}',
                        style: TextStyle(
                          color: isCurrent ? AppColors.accent : AppColors.text,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      stage.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, height: 1.2),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Icon(
                          isCompleted ? Icons.star_rounded : Icons.extension_rounded,
                          color: isCompleted ? AppColors.warning : AppColors.muted,
                          size: 11,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          isCompleted
                              ? '${progress.stageStarsById[stage.id] ?? 0}/3 stars'
                              : isCurrent
                                  ? 'UP NEXT'
                                  : 'OPEN',
                          style: TextStyle(
                            color: isCurrent ? AppColors.accent : AppColors.muted,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 17),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _attribution() => const Padding(
    padding: EdgeInsets.symmetric(horizontal: 8),
    child: Text(
      'Puzzle positions and solutions: Lichess Puzzle Database · CC0 1.0. '
      'ChessMemo is an independent project and is not affiliated with Chess.com or Lichess.',
      textAlign: TextAlign.center,
      style: TextStyle(color: AppColors.muted, fontSize: 9, height: 1.5),
    ),
  );

  Widget _loadError(Object error) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 36),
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
    padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                '${stage.id.toString().padLeft(2, '0')}',
                style: const TextStyle(color: AppColors.accent, fontSize: 17, fontWeight: FontWeight.w900),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(stage.chapter.toUpperCase(), style: const TextStyle(color: AppColors.muted, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1)),
                  const SizedBox(height: 3),
                  Text(stage.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                ],
              ),
            ),
            if (isCompleted)
              const Icon(Icons.verified_rounded, color: AppColors.accent, size: 25),
          ],
        ),
        const SizedBox(height: 14),
        Text(stage.description, style: const TextStyle(color: AppColors.muted, fontSize: 12, height: 1.45)),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(14)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.lightbulb_outline_rounded, color: AppColors.warning, size: 18),
              const SizedBox(width: 9),
              Expanded(child: Text(stage.lesson, style: const TextStyle(fontSize: 11, height: 1.4))),
            ],
          ),
        ),
        const SizedBox(height: 13),
        Row(
          children: [
            _miniStat(Icons.extension_rounded, '${stage.normalPuzzleCount + 1} puzzles'),
            const SizedBox(width: 14),
            _miniStat(Icons.trending_up_rounded, '${stage.ratingMin}–${stage.ratingMax}'),
            const Spacer(),
            Row(
              children: List.generate(
                3,
                (index) => Icon(
                  index < bestStars ? Icons.star_rounded : Icons.star_border_rounded,
                  color: AppColors.warning,
                  size: 18,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 17),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(isCompleted ? 'Replay level' : 'Start level'),
          ),
        ),
        const SizedBox(height: 7),
        Center(
          child: Text(
            PuzzleCoachCommentary.stageIntro(coach, stage),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, fontSize: 10, height: 1.4),
          ),
        ),
      ],
    ),
  );

  Widget _miniStat(IconData icon, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, color: AppColors.muted, size: 14),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 10, fontWeight: FontWeight.w700)),
    ],
  );
}
