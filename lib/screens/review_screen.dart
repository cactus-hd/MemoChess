import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/chess_game.dart';
import '../models/coach.dart';
import '../models/game_analysis.dart';
import '../services/coach_commentary.dart';
import '../services/game_analyzer.dart';
import '../widgets/chess_board.dart';
import '../widgets/evaluation_graph.dart';
import '../widgets/section_title.dart';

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
  String _boardAsset = 'assets/boards/walnut.png';
  String _pieceSet = '8qetl';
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
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
        _report = null;
        _completed = 0;
        _selectedPly = 0;
      });
    }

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
    setState(() => _selectedPly = ply.clamp(0, widget.game.moves.length).toInt());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('مرور بازی', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'تنظیمات صفحه',
            icon: const Icon(Icons.tune_rounded),
            onSelected: (value) {
              setState(() {
                if (value == 'walnut' || value == 'green' || value == 'blue') {
                  _boardAsset = 'assets/boards/${value == 'walnut' ? 'walnut' : value}.png';
                } else if (value == 'classic' || value == '8qetl') {
                  _pieceSet = value;
                }
              });
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'walnut', child: Text('صفحه چوبی')),
              PopupMenuItem(value: 'green', child: Text('صفحه سبز')),
              PopupMenuItem(value: 'blue', child: Text('صفحه آبی')),
              PopupMenuDivider(),
              PopupMenuItem(value: '8qetl', child: Text('مهره پیکسلی')),
              PopupMenuItem(value: 'classic', child: Text('مهره کلاسیک')),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: _loading
                ? _loadingView()
                : _error != null
                    ? _errorView()
                    : _reportView(_report!),
          ),
        ),
      ),
    );
  }

  Widget _loadingView() {
    final total = widget.game.positions.length;
    final progress = total == 0 ? 0.0 : _completed / total;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 150,
                height: 150,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(38),
                      ),
                    ),
                    Image.asset(widget.coach.asset, fit: BoxFit.contain, filterQuality: FilterQuality.none),
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(color: AppColors.surfaceRaised, shape: BoxShape.circle),
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.accent),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              const Text('Stockfish در حال بررسی بازی است', textAlign: TextAlign.center, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
              const SizedBox(height: 9),
              Text(
                '${widget.game.moves.length} نیم‌حرکت از بازی ${widget.game.white} و ${widget.game.black}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontSize: 12, height: 1.7),
              ),
              const SizedBox(height: 23),
              ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: LinearProgressIndicator(value: progress, minHeight: 9, backgroundColor: AppColors.surfaceRaised, color: AppColors.accent),
              ),
              const SizedBox(height: 10),
              Text('$_completed از $total موقعیت بررسی شد', style: const TextStyle(color: AppColors.accent, fontSize: 12, fontWeight: FontWeight.w800)),
              const SizedBox(height: 20),
              const Text(
                'موتور در حال محاسبه ارزیابی، بهترین حرکت و ادامه پیشنهادی هر موقعیت است. برای بازی‌های بلند، تحلیل عمیق‌تر زمان بیشتری می‌برد.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted, fontSize: 11, height: 1.9),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorView() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 48),
            const SizedBox(height: 16),
            const Text('تحلیل کامل نشد', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            Text(
              'موتور شطرنج اجرا نشد یا در تحلیل خطایی رخ داد.\n$_error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 12, height: 1.8),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(onPressed: _runAnalysis, icon: const Icon(Icons.refresh_rounded), label: const Text('تلاش دوباره')),
          ],
        ),
      ),
    );
  }

  Widget _reportView(AnalysisReport report) {
    final game = report.game;
    final selectedFen = game.positions[_selectedPly];
    final selectedMove = _selectedPly == 0 ? null : report.moveAnalyses[_selectedPly - 1];
    final evaluation = report.evaluations[_selectedPly];
    final moveLabel = selectedMove == null
        ? 'موقعیت شروع'
        : '${selectedMove.move.moveNumber}${selectedMove.move.isWhite ? '.' : '...'} ${selectedMove.move.san}';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        _gameHeader(game),
        const SizedBox(height: 14),
        _overviewStats(report),
        const SizedBox(height: 17),
        Center(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final side = (constraints.maxWidth - 26).clamp(180.0, 520.0).toDouble();
              return Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _evaluationBar(evaluation.whiteCentipawns, side),
                  const SizedBox(width: 9),
                  SizedBox(
                    width: side,
                    child: ChessBoard(
                      fen: selectedFen,
                      boardAsset: _boardAsset,
                      pieceSet: _pieceSet,
                      lastMove: selectedMove?.move.uci,
                      suggestedMove: evaluation.bestMove,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        _boardToolbar(moveLabel, evaluation),
        const SizedBox(height: 15),
        _moveList(report),
        const SizedBox(height: 17),
        _evaluationSection(report),
        const SizedBox(height: 17),
        _coachReview(report, selectedMove),
        if (selectedMove != null) ...[
          const SizedBox(height: 17),
          _engineLine(selectedMove),
        ],
        const SizedBox(height: 17),
        _qualityBreakdown(report),
        const SizedBox(height: 14),
        const Text(
          'نکته: دسته‌بندی حرکت‌ها و درصد دقت در ChessMemo بر اساس افت ارزیابی موتور محاسبه می‌شوند؛ این درصد، فرمول اختصاصی Chess.com نیست.',
          style: TextStyle(color: AppColors.muted, fontSize: 10, height: 1.8),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _gameHeader(ChessGame game) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
      child: Row(
        children: [
          const Icon(Icons.sports_esports_rounded, color: AppColors.accent, size: 21),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${game.white}  vs  ${game.black}', textDirection: TextDirection.ltr, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                const SizedBox(height: 3),
                Text('${game.event}  •  ${game.date}  •  ${game.timeControl}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 10)),
              ],
            ),
          ),
          const SizedBox(width: 9),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(10)),
                child: Text(game.result, textDirection: TextDirection.ltr, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
              ),
              if (game.gameModeAsset != null) ...[
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(game.gameModeAsset!, width: 19, height: 19, filterQuality: FilterQuality.none),
                    const SizedBox(width: 4),
                    Text(game.gameModeLabel!, textDirection: TextDirection.ltr, style: const TextStyle(color: AppColors.muted, fontSize: 9, fontWeight: FontWeight.w800)),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _overviewStats(AnalysisReport report) {
    return Row(
      children: [
        Expanded(child: _statCard('دقت سفید', '${report.whiteAccuracy}%', AppColors.text, Icons.person_rounded)),
        const SizedBox(width: 8),
        Expanded(child: _statCard('دقت سیاه', '${report.blackAccuracy}%', AppColors.muted, Icons.person_outline_rounded)),
        const SizedBox(width: 8),
        Expanded(child: _statCard('اشتباه فاحش', '${report.blunders}', AppColors.danger, Icons.error_outline_rounded)),
      ],
    );
  }

  Widget _statCard(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 11),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(height: 9),
          Text(value, style: TextStyle(color: color, fontSize: 21, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 9)),
        ],
      ),
    );
  }

  Widget _evaluationBar(int whiteCentipawns, double side) {
    final clamped = whiteCentipawns.clamp(-800, 800);
    final whiteShare = ((clamped + 800) / 1600 * 1000).round().clamp(1, 999).toInt();
    final blackShare = 1000 - whiteShare;
    return SizedBox(
      width: 17,
      height: side,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: Column(
          children: [
            Expanded(flex: blackShare, child: const ColoredBox(color: Color(0xFF303946))),
            Expanded(flex: whiteShare, child: const ColoredBox(color: Color(0xFFF2F1E9))),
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
              Text(moveLabel, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
              const SizedBox(height: 3),
              Text('ارزیابی سفید: ${evaluation.display}', textDirection: TextDirection.ltr, style: const TextStyle(color: AppColors.accent, fontSize: 11, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        _iconButton(Icons.first_page_rounded, () => _selectPly(0), disabled: _selectedPly == 0),
        const SizedBox(width: 5),
        _iconButton(Icons.chevron_left_rounded, () => _selectPly(_selectedPly - 1), disabled: _selectedPly == 0),
        const SizedBox(width: 5),
        _iconButton(Icons.chevron_right_rounded, () => _selectPly(_selectedPly + 1), disabled: _selectedPly >= widget.game.moves.length),
        const SizedBox(width: 5),
        _iconButton(Icons.last_page_rounded, () => _selectPly(widget.game.moves.length), disabled: _selectedPly >= widget.game.moves.length),
      ],
    );
  }

  Widget _iconButton(IconData icon, VoidCallback onPressed, {required bool disabled}) {
    return SizedBox(
      width: 36,
      height: 36,
      child: IconButton.filledTonal(
        onPressed: disabled ? null : onPressed,
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        icon: Icon(icon, size: 20),
      ),
    );
  }

  Widget _moveList(AnalysisReport report) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 13),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(title: 'حرکت‌های بازی', subtitle: 'برای دیدن موقعیت و توضیح هر حرکت انتخابش کن.'),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: report.moveAnalyses.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, index) {
                  final analysis = report.moveAnalyses[index];
                  final selected = _selectedPly == index + 1;
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _selectPly(index + 1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.accent.withValues(alpha: 0.14) : AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: selected ? AppColors.accent : AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Text('${analysis.move.moveNumber}${analysis.move.isWhite ? '.' : '...'} ${analysis.move.san}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: selected ? AppColors.accent : AppColors.text)),
                          const SizedBox(width: 5),
                          Image.asset(analysis.quality.assetPath, width: 19, height: 19, errorBuilder: (_, _, _) => const SizedBox.shrink()),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _evaluationSection(AnalysisReport report) {
    final values = report.evaluations.map((evaluation) => evaluation.whiteCentipawns).toList();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(title: 'نمودار برتری', subtitle: 'بالا رفتن نمودار یعنی موقعیت برای سفید بهتر شده است.'),
          const SizedBox(height: 12),
          EvaluationGraph(values: values, selectedIndex: _selectedPly, onSelect: _selectPly),
          const SizedBox(height: 5),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('شروع بازی', style: TextStyle(color: AppColors.muted, fontSize: 9)),
              Text('پایان بازی', style: TextStyle(color: AppColors.muted, fontSize: 9)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _coachReview(AnalysisReport report, MoveAnalysis? analysis) {
    final commentary = const CoachCommentary();
    final title = analysis == null ? commentary.headline(widget.coach) : '${widget.coach.name} می‌گوید';
    final content = analysis == null ? commentary.welcome(widget.coach, report.game) : commentary.feedback(widget.coach, analysis);
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: widget.coach.color.withValues(alpha: 0.075),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: widget.coach.color.withValues(alpha: 0.32)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 66,
            height: 66,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: widget.coach.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(17)),
            child: Image.asset(widget.coach.asset, fit: BoxFit.contain, filterQuality: FilterQuality.none),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: widget.coach.color, fontSize: 12, fontWeight: FontWeight.w900)),
                const SizedBox(height: 7),
                Text(content, style: const TextStyle(color: AppColors.text, fontSize: 12, height: 1.85)),
                if (analysis != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Image.asset(analysis.quality.assetPath, width: 24, height: 24),
                      const SizedBox(width: 7),
                      Text(analysis.quality.persianLabel, style: TextStyle(color: widget.coach.color, fontSize: 11, fontWeight: FontWeight.w900)),
                      const Spacer(),
                      Text('افت ارزیابی: ${analysis.centipawnLoss} cp', textDirection: TextDirection.ltr, style: const TextStyle(color: AppColors.muted, fontSize: 10)),
                    ],
                  ),
                ] else ...[
                  const SizedBox(height: 10),
                  Text(commentary.summary(widget.coach, report), style: TextStyle(color: widget.coach.color, fontWeight: FontWeight.w800, fontSize: 11, height: 1.8)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _engineLine(MoveAnalysis analysis) {
    final variation = analysis.before.variation.take(7).toList();
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(title: 'پیشنهاد موتور', subtitle: 'بهترین حرکت و ادامه محاسبه‌شده از موقعیت قبل از حرکت انتخابی.'),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.memory_rounded, color: AppColors.accent, size: 18),
              const SizedBox(width: 7),
              const Text('Best move', style: TextStyle(color: AppColors.muted, fontSize: 11)),
              const Spacer(),
              Text(analysis.bestMove ?? '—', textDirection: TextDirection.ltr, style: const TextStyle(color: AppColors.accent, fontSize: 15, fontWeight: FontWeight.w900)),
            ],
          ),
          if (variation.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            const Text('واریانت محاسبه‌شده', style: TextStyle(fontSize: 10, color: AppColors.muted)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: variation.map((move) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(9)),
                child: Text(move, textDirection: TextDirection.ltr, style: const TextStyle(fontFamily: 'monospace', fontSize: 11, fontWeight: FontWeight.w800)),
              )).toList(),
            ),
          ],
          const SizedBox(height: 9),
          Text('عمق جست‌وجو: ${analysis.before.depth}', style: const TextStyle(color: AppColors.muted, fontSize: 10)),
        ],
      ),
    );
  }

  Widget _qualityBreakdown(AnalysisReport report) {
    final items = [
      (MoveQuality.best, report.moveAnalyses.where((m) => m.quality == MoveQuality.best).length),
      (MoveQuality.excellent, report.moveAnalyses.where((m) => m.quality == MoveQuality.excellent).length),
      (MoveQuality.good, report.moveAnalyses.where((m) => m.quality == MoveQuality.good).length),
      (MoveQuality.inaccuracy, report.inaccuracies),
      (MoveQuality.mistake, report.mistakes),
      (MoveQuality.blunder, report.blunders),
    ];
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle(title: 'جمع‌بندی کیفیت حرکت‌ها'),
          const SizedBox(height: 12),
          ...items.map((item) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Image.asset(item.$1.assetPath, width: 23, height: 23),
                const SizedBox(width: 9),
                Expanded(child: Text(item.$1.persianLabel, style: const TextStyle(fontSize: 11))),
                Text('${item.$2}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
              ],
            ),
          )),
          const Divider(height: 18),
          Row(
            children: [
              const Icon(Icons.timer_outlined, size: 15, color: AppColors.muted),
              const SizedBox(width: 6),
              Text('زمان تحلیل: ${report.analysisTime.inSeconds} ثانیه', style: const TextStyle(color: AppColors.muted, fontSize: 10)),
              const Spacer(),
              const Text('Stockfish 19 • Offline', textDirection: TextDirection.ltr, style: TextStyle(color: AppColors.accent, fontSize: 9, fontWeight: FontWeight.w800)),
            ],
          ),
        ],
      ),
    );
  }
}
