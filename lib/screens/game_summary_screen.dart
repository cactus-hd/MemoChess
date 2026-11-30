import 'package:flutter/material.dart';

import '../models/coach.dart';
import '../models/game_analysis.dart';
import '../services/coach_commentary.dart';
import '../widgets/game_review_graph.dart';
import '../widgets/review_primary_button.dart';

const _reviewBackground = Color(0xFF282725);
const _reviewPanel = Color(0xFF343331);
const _reviewMuted = Color(0xFFAAA8A2);
const _reviewGreen = Color(0xFF86C34A);

class GameSummaryScreen extends StatefulWidget {
  const GameSummaryScreen({
    super.key,
    required this.report,
    required this.coach,
    required this.initialPly,
    this.onStartReview,
  });

  final AnalysisReport report;
  final Coach coach;
  final int initialPly;

  /// When supplied, the summary acts as the first state of ReviewScreen and
  /// switches to move review without pushing or popping a route.
  final ValueChanged<int>? onStartReview;

  @override
  State<GameSummaryScreen> createState() => _GameSummaryScreenState();
}

class _GameSummaryScreenState extends State<GameSummaryScreen> {
  late int _selectedPly = widget.initialPly;
  bool _showCoachAvatar = true;
  bool _showGraphMarkers = true;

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

  void _startReview() {
    final callback = widget.onStartReview;
    if (callback != null) {
      callback(_selectedPly);
    } else {
      Navigator.of(context).pop(_selectedPly);
    }
  }

  int _countFor(bool isWhite, MoveQuality quality) {
    return widget.report.moveAnalyses
        .where((move) => move.move.isWhite == isWhite && move.quality == quality)
        .length;
  }

  String _playerInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty);
    final initials = parts.take(2).map((part) => part[0]).join().toUpperCase();
    return initials.isEmpty ? '?' : initials;
  }

  bool _isKeyMove(MoveQuality quality) => const {
    MoveQuality.brilliant,
    MoveQuality.great,
    MoveQuality.inaccuracy,
    MoveQuality.mistake,
    MoveQuality.miss,
    MoveQuality.blunder,
  }.contains(quality);

  Future<void> _openKeyMoments() async {
    final moments = widget.report.moveAnalyses.asMap().entries
        .where((entry) => _isKeyMove(entry.value.quality))
        .toList(growable: false);

    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: _reviewPanel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.58,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              child: Row(
                children: [
                  const Text(
                    'Key moments',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: moments.isEmpty
                  ? const Center(
                      child: Text(
                        'No critical moments were found in this game.',
                        style: TextStyle(color: _reviewMuted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                      itemCount: moments.length,
                      separatorBuilder: (_, _) => const Divider(
                        height: 1,
                        color: Color(0xFF4A4845),
                      ),
                      itemBuilder: (context, index) {
                        final entry = moments[index];
                        final analysis = entry.value;
                        final ply = entry.key + 1;
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 3,
                          ),
                          leading: Image.asset(
                            analysis.quality.assetPath,
                            width: 29,
                            height: 29,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.circle,
                              color: _reviewGreen,
                            ),
                          ),
                          title: Text(
                            '${analysis.move.moveNumber}${analysis.move.isWhite ? '.' : '...'} ${analysis.move.san}',
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                          subtitle: Text(
                            '${analysis.quality.englishLabel} · ${analysis.move.isWhite ? widget.report.game.white : widget.report.game.black}',
                            style: const TextStyle(
                              color: _reviewMuted,
                              fontSize: 11,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: _reviewMuted,
                          ),
                          onTap: () {
                            setState(() => _selectedPly = ply);
                            Navigator.pop(sheetContext);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSettings() {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: _reviewPanel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Game Review settings',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _showCoachAvatar,
                activeThumbColor: _reviewGreen,
                title: const Text('Show coach avatar'),
                subtitle: const Text(
                  'Keep the coach beside the review note.',
                  style: TextStyle(color: _reviewMuted, fontSize: 11),
                ),
                onChanged: (value) {
                  setState(() => _showCoachAvatar = value);
                  setSheetState(() {});
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _showGraphMarkers,
                activeThumbColor: _reviewGreen,
                title: const Text('Show move markers on graph'),
                subtitle: const Text(
                  'Color-code the moves by their classification.',
                  style: TextStyle(color: _reviewMuted, fontSize: 11),
                ),
                onChanged: (value) {
                  setState(() => _showGraphMarkers = value);
                  setSheetState(() {});
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final game = report.game;
    final values = report.evaluations
        .map((evaluation) => evaluation.whiteCentipawns)
        .toList(growable: false);
    final selectedMove = _selectedPly == 0
        ? null
        : report.moveAnalyses[_selectedPly - 1];

    return Scaffold(
      backgroundColor: _reviewBackground,
      appBar: AppBar(
        backgroundColor: _reviewBackground,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Game Review',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
        ),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_rounded, size: 27),
        ),
        actions: [
          IconButton(
            tooltip: 'Key moments',
            onPressed: _openKeyMoments,
            icon: const Icon(Icons.zoom_in_rounded, size: 25),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: _showSettings,
            icon: const Icon(Icons.settings_rounded, size: 25),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  sliver: SliverList.list(
                    children: [
                      _coachSummary(selectedMove),
                      const SizedBox(height: 14),
                      Container(
                        height: 108,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFF484644),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: GameReviewGraph(
                          values: values,
                          moves: report.moveAnalyses,
                          selectedIndex: _selectedPly,
                          showMarkers: _showGraphMarkers,
                          onSelect: (ply) => setState(() => _selectedPly = ply),
                        ),
                      ),
                      const SizedBox(height: 25),
                      _playersSection(),
                      const SizedBox(height: 20),
                      const Divider(color: Color(0xFF4B4946), height: 1),
                      const SizedBox(height: 16),
                      _ratingBreakdown(),
                      const SizedBox(height: 18),
                      _gameDetails(),
                      const SizedBox(height: 4),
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
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 728),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: ReviewPrimaryButton(
                label: 'Start Review',
                onPressed: _startReview,
                height: 62,
                fontSize: 21,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _coachSummary(MoveAnalysis? selectedMove) {
    final commentary = const CoachCommentary();
    final message = selectedMove == null
        ? commentary.summary(widget.coach, widget.report)
        : commentary.feedback(widget.coach, selectedMove);

    return SizedBox(
      height: 112,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (_showCoachAvatar)
            SizedBox(
              width: 82,
              height: 110,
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
                  padding: const EdgeInsets.fromLTRB(17, 15, 15, 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F3EE),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (selectedMove != null) ...[
                            Image.asset(
                              selectedMove.quality.assetPath,
                              width: 23,
                              height: 23,
                              errorBuilder: (_, _, _) => const SizedBox.shrink(),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Text(
                              selectedMove == null
                                  ? '${widget.coach.name} · Game notes'
                                  : '${selectedMove.move.san} ${_qualityJudgement(selectedMove.quality)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF272624),
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          if (selectedMove != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE6E5E0),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _scoreForMover(selectedMove.evaluationForMover),
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  color: Color(0xFF272624),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        message,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF33312F),
                          fontSize: 12,
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_showCoachAvatar)
                  Positioned(
                    left: -8,
                    top: 28,
                    child: CustomPaint(
                      size: const Size(12, 23),
                      painter: const _SpeechTailPainter(),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _qualityJudgement(MoveQuality quality) => switch (quality) {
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

  String _scoreForMover(int centipawns) {
    final pawns = centipawns / 100;
    return '${pawns >= 0 ? '+' : ''}${pawns.toStringAsFixed(2)}';
  }

  Widget _playersSection() {
    final game = widget.report.game;
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(
              width: 94,
              child: Text(
                'Players',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
              ),
            ),
            Expanded(child: _playerColumn(game.white, isWhite: true)),
            const SizedBox(width: 10),
            Expanded(child: _playerColumn(game.black, isWhite: false)),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const SizedBox(
              width: 94,
              child: Text(
                'Accuracy',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
              ),
            ),
            Expanded(
              child: _accuracyTile(widget.report.whiteAccuracy, isWhite: true),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _accuracyTile(widget.report.blackAccuracy, isWhite: false),
            ),
          ],
        ),
      ],
    );
  }

  Widget _playerColumn(String name, {required bool isWhite}) {
    final tone = isWhite ? const Color(0xFFE8E7DF) : const Color(0xFF555451);
    final foreground = isWhite ? const Color(0xFF2B2A28) : Colors.white;
    return Column(
      children: [
        SizedBox(
          height: 19,
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
          ),
        ),
        const SizedBox(height: 7),
        Container(
          width: 76,
          height: 76,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: tone,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: isWhite ? Colors.white : const Color(0xFF171615),
              width: 3,
            ),
          ),
          child: Text(
            _playerInitials(name),
            textDirection: TextDirection.ltr,
            style: TextStyle(
              color: foreground,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
        ),
      ],
    );
  }

  Widget _accuracyTile(double accuracy, {required bool isWhite}) {
    final background = isWhite
        ? const Color(0xFFF0F0ED)
        : const Color(0xFF494846);
    final foreground = isWhite ? const Color(0xFF272624) : Colors.white;
    return Container(
      height: 58,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        accuracy.toStringAsFixed(1),
        textDirection: TextDirection.ltr,
        style: TextStyle(
          color: foreground,
          fontSize: 27,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _ratingBreakdown() {
    return Column(
      children: [
        for (final quality in _ratingOrder) _ratingRow(quality),
      ],
    );
  }

  Widget _ratingRow(MoveQuality quality) {
    final whiteCount = _countFor(true, quality);
    final blackCount = _countFor(false, quality);
    final color = _qualityColor(quality);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              quality.englishLabel,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          SizedBox(
            width: 44,
            child: Text(
              '$whiteCount',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: color,
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          SizedBox(
            width: 34,
            height: 34,
            child: Image.asset(
              quality.assetPath,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Icon(
                Icons.circle,
                color: color,
                size: 20,
              ),
            ),
          ),
          SizedBox(
            width: 44,
            child: Text(
              '$blackCount',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: color.withValues(alpha: 0.82),
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _qualityColor(MoveQuality quality) => switch (quality) {
    MoveQuality.brilliant => const Color(0xFF35C9B2),
    MoveQuality.great => const Color(0xFF79A9D6),
    MoveQuality.best => const Color(0xFF92C94E),
    MoveQuality.excellent => const Color(0xFF65BE67),
    MoveQuality.good => const Color(0xFFA7C77D),
    MoveQuality.book => const Color(0xFFC6A47A),
    MoveQuality.inaccuracy => const Color(0xFFF2B65F),
    MoveQuality.mistake => const Color(0xFFE98B4F),
    MoveQuality.miss => const Color(0xFFD5A06F),
    MoveQuality.blunder => const Color(0xFFE34E45),
  };

  Widget _gameDetails() {
    final game = widget.report.game;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: _reviewPanel,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.flag_outlined, color: _reviewGreen, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${game.event} · ${game.date} · ${game.timeControl}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _reviewMuted,
                fontSize: 10,
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            game.result,
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _SpeechTailPainter extends CustomPainter {
  const _SpeechTailPainter();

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
  bool shouldRepaint(covariant _SpeechTailPainter oldDelegate) => false;
}
