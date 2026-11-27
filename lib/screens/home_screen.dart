import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';
import '../models/coach.dart';
import '../models/chess_game.dart';
import '../services/pgn_parser.dart';
import '../widgets/chess_board.dart';
import 'coach_selection_screen.dart';
import 'review_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.coach, this.onCoachChanged});

  final Coach coach;
  final ValueChanged<Coach>? onCoachChanged;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Coach _coach = widget.coach;
  final TextEditingController _pgnController = TextEditingController();
  bool _isOpening = false;
  int _moveTimeMs = 180;
  int _multiPv = 1;

  static const _samplePgn = '''[Event "ChessMemo Demo"]
[Site "Local"]
[Date "2026.11.26"]
[White "You"]
[Black "Opponent"]
[Result "*"]
[TimeControl "300+0"]

1. e4 e5 2. Nf3 Nc6 3. Bb5 a6 4. Ba4 Nf6 5. O-O Be7 6. Re1 b5 7. Bb3 d6 8. c3 O-O 9. h3 Nb8 10. d4 Nbd7 *''';

  @override
  void dispose() {
    _pgnController.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (!mounted) return;
    if (text == null || text.trim().isEmpty) {
      _message('Your clipboard is empty.');
      return;
    }
    _pgnController.text = text.trim();
    _message('PGN pasted from clipboard.');
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _analyse() async {
    if (_isOpening) return;
    FocusScope.of(context).unfocus();
    setState(() => _isOpening = true);
    try {
      final ChessGame game = const PgnParserService().parse(
        _pgnController.text,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder:
              (_) => ReviewScreen(
                game: game,
                coach: _coach,
                moveTimeMs: _moveTimeMs,
                multiPv: _multiPv,
              ),
        ),
      );
    } on FormatException catch (error) {
      _message(error.message);
    } catch (error) {
      _message('Could not import this game: $error');
    } finally {
      if (mounted) setState(() => _isOpening = false);
    }
  }

  Future<void> _changeCoach() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder:
            (_) => CoachSelectionScreen(
              initialCoachId: _coach.id,
              onCoachSelected: (coach) {
                setState(() => _coach = coach);
                widget.onCoachChanged?.call(coach);
              },
            ),
      ),
    );
  }

  Future<void> _openImport() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder:
          (sheetContext) => Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              MediaQuery.viewInsetsOf(sheetContext).bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Review a game',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Paste a PGN from Chess.com or another chess site.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _pgnController,
                    minLines: 5,
                    maxLines: 8,
                    keyboardType: TextInputType.multiline,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.left,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                      height: 1.5,
                      color: AppColors.text,
                    ),
                    decoration: const InputDecoration(
                      hintText:
                          '[Event "Live Chess"]\n[White "Player"]\n[Black "Opponent"]\n\n1. e4 e5 2. Nf3 Nc6 ...',
                      hintTextDirection: TextDirection.ltr,
                      hintMaxLines: 5,
                      contentPadding: EdgeInsets.all(14),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pasteFromClipboard,
                          icon: const Icon(
                            Icons.content_paste_rounded,
                            size: 18,
                          ),
                          label: const Text('Paste PGN'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            _pgnController.text = _samplePgn;
                            setState(() {});
                          },
                          icon: const Icon(
                            Icons.auto_awesome_rounded,
                            size: 18,
                          ),
                          label: const Text('Load sample'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'ANALYSIS DEPTH',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _analysisPreset('Quick', '120 ms', 120),
                      const SizedBox(width: 8),
                      _analysisPreset('Balanced', '180 ms', 180),
                      const SizedBox(width: 8),
                      _analysisPreset('Deep', '450 ms', 450),
                    ],
                  ),
                  const SizedBox(height: 15),
                  const Text(
                    'ENGINE LINES',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _linePreset(1, '1 line'),
                      const SizedBox(width: 8),
                      _linePreset(2, '2 lines'),
                      const SizedBox(width: 8),
                      _linePreset(3, '3 lines'),
                    ],
                  ),
                  const SizedBox(height: 17),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed:
                          _isOpening
                              ? null
                              : () {
                                Navigator.of(sheetContext).pop();
                                _analyse();
                              },
                      icon:
                          _isOpening
                              ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.background,
                                ),
                              )
                              : const Icon(Icons.query_stats_rounded),
                      label: Text(
                        _isOpening ? 'Preparing game…' : 'Analyze game',
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Analysis runs on your device. Longer games and deeper searches take more time.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 10,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }

  Widget _analysisPreset(String title, String subtitle, int value) {
    final selected = _moveTimeMs == value;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: () => setState(() => _moveTimeMs = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 5),
          decoration: BoxDecoration(
            color:
                selected
                    ? AppColors.accent.withValues(alpha: 0.13)
                    : AppColors.background,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.border,
            ),
          ),
          child: Column(
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: selected ? AppColors.accent : AppColors.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 9, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _linePreset(int value, String label) {
    final selected = _multiPv == value;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: () => setState(() => _multiPv = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 5),
          decoration: BoxDecoration(
            color:
                selected
                    ? AppColors.accent.withValues(alpha: 0.13)
                    : AppColors.background,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.border,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? AppColors.accent : AppColors.text,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
              child: Column(
                children: [
                  _topBar(),
                  const SizedBox(height: 14),
                  Expanded(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0.94, end: 1),
                      duration: const Duration(milliseconds: 520),
                      curve: Curves.easeOutCubic,
                      builder:
                          (context, scale, child) => Opacity(
                            opacity:
                                ((scale - 0.94) / 0.06).clamp(0, 1).toDouble(),
                            child: Transform.scale(scale: scale, child: child),
                          ),
                      child: _hero(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _openImport,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Review a game'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        _pgnController.text = _samplePgn;
                        _analyse();
                      },
                      icon: const Icon(Icons.play_arrow_rounded, size: 20),
                      label: const Text('Explore a sample game'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        color: AppColors.accent,
                        size: 14,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'PRIVATE BY DESIGN  ·  POWERED BY STOCKFISH',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 9,
                          letterSpacing: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return Row(
      children: [
        Image.asset('assets/logo.png', width: 42, height: 42),
        const SizedBox(width: 10),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ChessMemo',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
            Text(
              'GAME REVIEW, MADE CLEAR',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 8,
                letterSpacing: 1.3,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const Spacer(),
        Material(
          color: AppColors.surface,
          shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: _changeCoach,
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: CircleAvatar(
                radius: 19,
                backgroundColor: _coach.color.withValues(alpha: 0.14),
                child: Image.asset(
                  _coach.asset,
                  filterQuality: FilterQuality.none,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _hero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF27342A), Color(0xFF1B2225), Color(0xFF182027)],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.circle, size: 7, color: AppColors.accent),
              const SizedBox(width: 7),
              const Text(
                'OFFLINE CHESS ANALYSIS',
                style: TextStyle(
                  color: AppColors.accent,
                  fontSize: 9,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Every game has a lesson.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 5),
          const Text(
            'Find the turning points. Understand the why.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 15),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final side =
                    math
                        .min(constraints.maxWidth * 0.72, constraints.maxHeight)
                        .clamp(150.0, 300.0)
                        .toDouble();
                return Center(
                  child: Container(
                    width: side,
                    decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.accent.withValues(alpha: 0.12),
                          blurRadius: 28,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: const ChessBoard(
                      fen:
                          'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
                      boardAsset: 'assets/boards/green.png',
                      pieceSet: 'classic',
                      showCoordinates: false,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 13),
          Material(
            color: AppColors.background.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _changeCoach,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: _coach.color.withValues(alpha: 0.15),
                      child: Image.asset(
                        _coach.asset,
                        filterQuality: FilterQuality.none,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'YOUR COACH  ·  ${_coach.title.toUpperCase()}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _coach.color,
                              fontSize: 8,
                              letterSpacing: 0.8,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _coach.name,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: AppColors.muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _featureChip(Icons.bolt_rounded, 'Fast'),
              const SizedBox(width: 7),
              _featureChip(Icons.wifi_off_rounded, 'Offline'),
              const SizedBox(width: 7),
              _featureChip(Icons.lock_outline_rounded, 'Private'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _featureChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 13, color: AppColors.accent),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
