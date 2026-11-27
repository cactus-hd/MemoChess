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
  int _moveTimeMs = 300;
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
                      _analysisPreset('Balanced', '300 ms', 300),
                      const SizedBox(width: 8),
                      _analysisPreset('Deep', '700 ms', 700),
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
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxHeight < 700;
                return Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    compact ? 12 : 18,
                    20,
                    compact ? 12 : 18,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _topBar(),
                      SizedBox(height: compact ? 18 : 26),
                      const Text(
                        'Make your next move better.',
                        style: TextStyle(
                          fontSize: 25,
                          height: 1.1,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 7),
                      const Text(
                        'Import a PGN and focus on the moments that mattered.',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Expanded(child: _boardPreview()),
                      SizedBox(height: compact ? 10 : 15),
                      _coachCard(),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _openImport,
                        icon: const Icon(Icons.file_upload_outlined),
                        label: const Text('Review a game'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () {
                          _pgnController.text = _samplePgn;
                          _analyse();
                        },
                        icon: const Icon(Icons.play_arrow_rounded, size: 20),
                        label: const Text('Explore a sample game'),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Stockfish analysis runs on your device.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted, fontSize: 10),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return Row(
      children: [
        Image.asset('assets/logo.png', width: 38, height: 38),
        const SizedBox(width: 9),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ChessMemo',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
            Text(
              'Chess, reviewed clearly',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const Spacer(),
        Tooltip(
          message: 'Change coach',
          child: Material(
            color: AppColors.surface,
            shape: const CircleBorder(
              side: BorderSide(color: AppColors.border),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _changeCoach,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: _coach.color.withValues(alpha: 0.14),
                  child: Image.asset(
                    _coach.asset,
                    filterQuality: FilterQuality.none,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _boardPreview() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side =
            math
                .min(math.min(constraints.maxWidth, constraints.maxHeight), 360)
                .toDouble();
        return Center(
          child: SizedBox.square(
            dimension: side,
            child: const ChessBoard(
              fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
              boardAsset: 'assets/boards/green.png',
              pieceSet: 'main',
              showCoordinates: false,
            ),
          ),
        );
      },
    );
  }

  Widget _coachCard() {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: _changeCoach,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: _coach.color.withValues(alpha: 0.14),
                child: Image.asset(
                  _coach.asset,
                  filterQuality: FilterQuality.none,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _coach.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _coach.title,
                      style: TextStyle(color: _coach.color, fontSize: 10),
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
    );
  }
}
