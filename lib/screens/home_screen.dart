import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';
import '../models/coach.dart';
import '../models/chess_game.dart';
import '../services/game_analyzer.dart';
import '../services/pgn_parser.dart';
import '../widgets/chess_board.dart';
import '../widgets/review_primary_button.dart';
import 'coach_selection_screen.dart';
import 'puzzle_home_screen.dart';
import 'review_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.coach, this.onCoachChanged});

  final Coach coach;
  final ValueChanged<Coach>? onCoachChanged;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late Coach _coach = widget.coach;
  final TextEditingController _pgnController = TextEditingController();
  late final AnimationController _entryController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  late final CurvedAnimation _entryCurve = CurvedAnimation(
    parent: _entryController,
    curve: Curves.easeOutCubic,
  );
  late final Animation<Offset> _entrySlide = Tween<Offset>(
    begin: const Offset(0, 0.025),
    end: Offset.zero,
  ).animate(_entryCurve);
  bool _isOpening = false;
  bool _animationsDisabled = false;
  int _previewPly = 0;
  Timer? _previewTimer;

  static const _samplePgn = '''[Event "ChessMemo Demo"]
[Site "Local"]
[Date "2026.11.26"]
[White "You"]
[Black "Opponent"]
[Result "*"]
[TimeControl "300+0"]

1. e4 e5 2. Nf3 Nc6 3. Bb5 a6 4. Ba4 Nf6 5. O-O Be7 6. Re1 b5 7. Bb3 d6 8. c3 O-O 9. h3 Nb8 10. d4 Nbd7 *''';
  late final ChessGame _previewGame = const PgnParserService().parse(
    _samplePgn,
  );

  @override
  void initState() {
    super.initState();
    _entryController.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _animationsDisabled = MediaQuery.of(context).disableAnimations;
    if (_animationsDisabled) {
      _pausePreview();
      _entryController.value = 1;
    } else {
      _startPreview();
    }
  }

  @override
  void dispose() {
    _pausePreview();
    _entryCurve.dispose();
    _entryController.dispose();
    _pgnController.dispose();
    super.dispose();
  }

  void _startPreview() {
    if (!mounted ||
        _animationsDisabled ||
        _isOpening ||
        _previewTimer != null) {
      return;
    }
    _previewTimer = Timer.periodic(const Duration(milliseconds: 1900), (_) {
      if (!mounted || _isOpening) return;
      setState(() {
        _previewPly = (_previewPly + 1) % (_previewGame.moves.length + 1);
      });
    });
  }

  void _pausePreview() {
    _previewTimer?.cancel();
    _previewTimer = null;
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
    _pausePreview();
    FocusScope.of(context).unfocus();
    setState(() => _isOpening = true);
    try {
      final ChessGame game = const PgnParserService().parse(
        _pgnController.text,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ReviewScreen(game: game, coach: _coach),
        ),
      );
    } on FormatException catch (error) {
      _message(error.message);
    } catch (error) {
      _message('Could not import this game: $error');
    } finally {
      if (mounted) {
        setState(() => _isOpening = false);
        _startPreview();
      }
    }
  }

  Future<void> _changeCoach() async {
    _pausePreview();
    try {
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
    } finally {
      _startPreview();
    }
  }

  Future<void> _openPuzzles() async {
    _pausePreview();
    try {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PuzzleHomeScreen(coach: _coach),
        ),
      );
    } finally {
      _startPreview();
    }
  }

  Future<void> _openImport() async {
    _pausePreview();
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
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.verified_outlined,
                          color: AppColors.accent,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Consistent on-device analysis',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                GameAnalyzer.analysisProfileDescription,
                                style: const TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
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
                    'Every game uses the same fixed search profile. Longer games take more time.',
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
    ).whenComplete(_startPreview);
  }

  static const _homeCanvas = Color(0xFF282725);
  static const _homePanel = Color(0xFF343331);
  static const _homePanelRaised = Color(0xFF3D3B38);
  static const _homeMuted = Color(0xFFAAA8A2);
  static const _homeGreen = Color(0xFF81B64C);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _homeCanvas,
      bottomNavigationBar: _homeBottomBar(),
      body: SafeArea(
        bottom: false,
        child: FadeTransition(
          opacity: _entryCurve,
          child: SlideTransition(
            position: _entrySlide,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                      sliver: SliverList.list(
                        children: [
                          _topBar(),
                          const SizedBox(height: 25),
                          const Text(
                            'Understand every move.',
                            style: TextStyle(
                              fontSize: 27,
                              height: 1.08,
                              letterSpacing: -0.7,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Review your games, find the turning points, and learn what to play next.',
                            style: TextStyle(
                              color: _homeMuted,
                              fontSize: 13,
                              height: 1.45,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 19),
                          _boardPreviewCard(),
                          const SizedBox(height: 16),
                          ReviewPrimaryButton(
                            label: _isOpening ? 'Opening game…' : 'Review a game',
                            onPressed: _isOpening ? null : _openImport,
                            height: 58,
                            fontSize: 18,
                            trailingIcon: Icons.arrow_forward_rounded,
                          ),
                          const SizedBox(height: 10),
                          _sampleGameButton(),
                          const SizedBox(height: 24),
                          _coachCard(),
                          const SizedBox(height: 12),
                          _trainingCard(),
                          const SizedBox(height: 18),
                          _privacyNote(),
                        ],
                      ),
                    ),
                  ],
                ),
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
        Container(
          width: 44,
          height: 44,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: _homePanel,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: const Color(0xFF4A4844)),
          ),
          child: Image.asset('assets/logo.png', fit: BoxFit.contain),
        ),
        const SizedBox(width: 11),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ChessMemo',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  letterSpacing: -0.3,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'GAME ANALYSIS',
                style: TextStyle(
                  color: _homeMuted,
                  fontSize: 9,
                  letterSpacing: 1.35,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        _roundHeaderButton(
          tooltip: 'Puzzle training',
          icon: Icons.extension_rounded,
          onTap: _openPuzzles,
        ),
        const SizedBox(width: 9),
        Tooltip(
          message: 'Change coach',
          child: Material(
            color: _homePanel,
            shape: const CircleBorder(
              side: BorderSide(color: Color(0xFF4A4844)),
            ),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _changeCoach,
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: CircleAvatar(
                    key: ValueKey(_coach.id),
                    radius: 18,
                    backgroundColor: _coach.color.withValues(alpha: 0.16),
                    child: Image.asset(
                      _coach.asset,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.medium,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _roundHeaderButton({
    required String tooltip,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: _homePanel,
        shape: const CircleBorder(
          side: BorderSide(color: Color(0xFF4A4844)),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, color: _homeGreen, size: 20),
          ),
        ),
      ),
    );
  }

  Widget _boardPreviewCard() {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: _homePanel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF4A4844)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x30000000),
            blurRadius: 16,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.analytics_outlined, color: _homeGreen, size: 17),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'GAME REVIEW',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF252522),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, color: _homeGreen, size: 6),
                    SizedBox(width: 5),
                    Text(
                      'SAMPLE GAME',
                      style: TextStyle(
                        color: _homeMuted,
                        fontSize: 8,
                        letterSpacing: 0.65,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: _boardPreview(),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.touch_app_outlined, color: _homeMuted, size: 15),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'A quick look at the board in motion',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _homeMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${_previewGame.fullMoveCount} moves',
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sampleGameButton() {
    return OutlinedButton(
      onPressed: _isOpening
          ? null
          : () {
              _pgnController.text = _samplePgn;
              _analyse();
            },
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        foregroundColor: Colors.white,
        side: const BorderSide(color: Color(0xFF55524D)),
        backgroundColor: const Color(0xFF302F2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.play_circle_outline_rounded, size: 19),
          SizedBox(width: 8),
          Text(
            'Explore a sample game',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _coachCard() {
    return Material(
      color: _homePanel,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _changeCoach,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: _coach.color.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Image.asset(
                  _coach.asset,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'YOUR COACH',
                      style: TextStyle(
                        color: _homeMuted,
                        fontSize: 8,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _coach.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _coach.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _coach.color,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded, color: _homeMuted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _trainingCard() {
    return Material(
      color: _homePanelRaised,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _openPuzzles,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _homeGreen.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.extension_rounded,
                  color: _homeGreen,
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Puzzle training',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Practice the ideas you discover in your games.',
                      maxLines: 2,
                      style: TextStyle(
                        color: _homeMuted,
                        fontSize: 10,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded, color: _homeMuted, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  Widget _privacyNote() {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.shield_outlined, color: _homeMuted, size: 14),
        SizedBox(width: 6),
        Flexible(
          child: Text(
            'Your game is analyzed locally on this device.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _homeMuted,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _homeBottomBar() {
    return SafeArea(
      top: false,
      child: Container(
        height: 68,
        decoration: const BoxDecoration(
          color: _homeCanvas,
          border: Border(top: BorderSide(color: Color(0xFF46443F))),
        ),
        child: Row(
          children: [
            _bottomItem(
              icon: Icons.home_rounded,
              label: 'Home',
              selected: true,
              onTap: () {},
            ),
            _bottomItem(
              icon: Icons.analytics_outlined,
              label: 'Review',
              onTap: _openImport,
            ),
            _bottomItem(
              icon: Icons.extension_rounded,
              label: 'Puzzles',
              onTap: _openPuzzles,
            ),
            _bottomItem(
              icon: Icons.school_outlined,
              label: 'Coach',
              onTap: _changeCoach,
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool selected = false,
  }) {
    final color = selected ? _homeGreen : _homeMuted;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: SizedBox.expand(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 21),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 9,
                  fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _boardPreview() {
    final previewMove =
        _previewPly == 0 ? null : _previewGame.moves[_previewPly - 1];
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = math
            .min(math.min(constraints.maxWidth, constraints.maxHeight), 360)
            .toDouble();
        return Center(
          child: SizedBox.square(
            dimension: side,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ChessBoard(
                  fen: _previewGame.positions[_previewPly],
                  boardAsset: 'assets/boards/green.png',
                  pieceSet: 'main',
                  showCoordinates: false,
                  lastMove: previewMove?.uci,
                  transitionFromFen: previewMove?.fenBefore,
                  animatedMove: previewMove?.uci,
                ),
                if (previewMove != null)
                  Positioned(
                    left: 10,
                    bottom: 10,
                    child: IgnorePointer(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.15),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        child: DecoratedBox(
                          key: ValueKey(
                            '${previewMove.moveNumber}-${previewMove.uci}',
                          ),
                          decoration: BoxDecoration(
                            color: _homeCanvas.withValues(alpha: 0.91),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                              color: _homeGreen.withValues(alpha: 0.65),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 6,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.play_circle_outline_rounded,
                                  color: _homeGreen,
                                  size: 15,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '${previewMove.moveNumber}${previewMove.isWhite ? '.' : '...'} ${previewMove.san}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
