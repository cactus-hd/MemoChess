import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';
import '../models/coach.dart';
import '../models/chess_game.dart';
import '../services/pgn_parser.dart';
import '../widgets/section_title.dart';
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
      _message('متنی در کلیپ‌بورد پیدا نشد.');
      return;
    }
    _pgnController.text = text.trim();
    _message('PGN از کلیپ‌بورد وارد شد.');
  }

  void _loadSample() {
    _pgnController.text = _samplePgn;
    _message('بازی نمونه آماده شد.');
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
      final ChessGame game = const PgnParserService().parse(_pgnController.text);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ReviewScreen(
            game: game,
            coach: _coach,
            moveTimeMs: _moveTimeMs,
          ),
        ),
      );
    } on FormatException catch (error) {
      _message(error.message);
    } catch (error) {
      _message('ورود بازی ناموفق بود: $error');
    } finally {
      if (mounted) setState(() => _isOpening = false);
    }
  }

  Future<void> _changeCoach() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CoachSelectionScreen(
          onCoachSelected: (coach) {
            setState(() => _coach = coach);
            widget.onCoachChanged?.call(coach);
          },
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
            constraints: const BoxConstraints(maxWidth: 720),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _topBar(),
                      const SizedBox(height: 24),
                      _hero(),
                      const SizedBox(height: 24),
                      _importCard(),
                      const SizedBox(height: 23),
                      const SectionTitle(title: 'چطور بازی‌ات را وارد کنی؟', subtitle: 'بدون ورود به حساب Chess.com'),
                      const SizedBox(height: 12),
                      _howToCard(),
                      const SizedBox(height: 22),
                      _offlineCard(),
                      const SizedBox(height: 24),
                      const Center(
                        child: Text(
                          'CHESSMEMO  •  YOUR GAME, YOUR LESSON',
                          textDirection: TextDirection.ltr,
                          style: TextStyle(color: AppColors.muted, fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ]),
                  ),
                ),
              ],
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
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.auto_awesome_rounded, color: AppColors.accent),
        ),
        const SizedBox(width: 10),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ChessMemo', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            Text('OFFLINE GAME ANALYSIS', textDirection: TextDirection.ltr, style: TextStyle(color: AppColors.muted, fontSize: 9, letterSpacing: 1.4)),
          ],
        ),
        const Spacer(),
        InkWell(
          onTap: _changeCoach,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsetsDirectional.fromSTEB(7, 6, 12, 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                CircleAvatar(radius: 20, backgroundColor: _coach.color.withValues(alpha: 0.12), child: Image.asset(_coach.asset, filterQuality: FilterQuality.none)),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_coach.name, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                    const Text('مربی من', style: TextStyle(fontSize: 10, color: AppColors.muted)),
                  ],
                ),
                const SizedBox(width: 6),
                const Icon(Icons.expand_more_rounded, color: AppColors.muted, size: 18),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _hero() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF293849), Color(0xFF18222E), Color(0xFF202438)],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.border),
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            end: -8,
            top: -8,
            child: Opacity(
              opacity: 0.13,
              child: Icon(Icons.grid_4x4_rounded, size: 128, color: _coach.color),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(20)),
                      child: const Text('رایگان • آفلاین • بدون حساب کاربری', style: TextStyle(color: AppColors.accent, fontSize: 10, fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(height: 16),
                    const Text('هر بازی، یه درس تازه‌ست.', style: TextStyle(fontSize: 26, height: 1.35, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 8),
                    const Text(
                      'PGN بازی‌ات را وارد کن و با کمک Stockfish، حرکت‌های مهم و فرصت‌های ازدست‌رفته را پیدا کن.',
                      style: TextStyle(color: AppColors.muted, height: 1.85, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 98,
                height: 126,
                child: Image.asset(_coach.asset, fit: BoxFit.contain, filterQuality: FilterQuality.none),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _importCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.input_rounded, color: AppColors.accent),
              SizedBox(width: 9),
              Text('وارد کردن بازی', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
              Spacer(),
              Text('PGN', textDirection: TextDirection.ltr, style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w900, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 8),
          const Text('متن PGN بازی را اینجا Paste کن.', style: TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 14),
          TextField(
            controller: _pgnController,
            minLines: 7,
            maxLines: 11,
            keyboardType: TextInputType.multiline,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.left,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12, height: 1.55, color: AppColors.text),
            decoration: const InputDecoration(
              hintText: '[Event "Live Chess"]\n[White "Player"]\n[Black "Opponent"]\n\n1. e4 e5 2. Nf3 Nc6 ...',
              hintTextDirection: TextDirection.ltr,
              hintMaxLines: 6,
              contentPadding: EdgeInsets.all(15),
            ),
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pasteFromClipboard,
                  icon: const Icon(Icons.content_paste_rounded, size: 18),
                  label: const Text('Paste از کلیپ‌بورد'),
                ),
              ),
              const SizedBox(width: 9),
              OutlinedButton.icon(
                onPressed: _loadSample,
                icon: const Icon(Icons.science_outlined, size: 18),
                label: const Text('نمونه'),
              ),
            ],
          ),
          const SizedBox(height: 19),
          const Text('قدرت تحلیل', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          const SizedBox(height: 9),
          Row(
            children: [
              _analysisPreset('سریع', '۱۲۰ ms', 120),
              const SizedBox(width: 8),
              _analysisPreset('استاندارد', '۱۸۰ ms', 180),
              const SizedBox(width: 8),
              _analysisPreset('عمیق‌تر', '۴۵۰ ms', 450),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _isOpening ? null : _analyse,
              icon: _isOpening
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.background))
                  : const Icon(Icons.query_stats_rounded),
              label: Text(_isOpening ? 'در حال آماده‌سازی...' : 'تحلیل کامل بازی'),
            ),
          ),
          const SizedBox(height: 9),
          const Text(
            'زمان انتخابی برای هر موقعیت است؛ بازی‌های طولانی و حالت عمیق‌تر زمان بیشتری نیاز دارند.',
            style: TextStyle(color: AppColors.muted, fontSize: 10, height: 1.7),
          ),
        ],
      ),
    );
  }

  Widget _analysisPreset(String title, String subtitle, int value) {
    final selected = _moveTimeMs == value;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _moveTimeMs = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 5),
          decoration: BoxDecoration(
            color: selected ? AppColors.accent.withValues(alpha: 0.13) : AppColors.background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? AppColors.accent : AppColors.border),
          ),
          child: Column(
            children: [
              Text(title, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: selected ? AppColors.accent : AppColors.text)),
              const SizedBox(height: 4),
              Text(subtitle, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 9, color: AppColors.muted)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _howToCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        children: [
          _StepRow(number: '۱', title: 'بازی را در Chess.com باز کن', detail: 'از صفحه بازی وارد Analysis شو یا منوی Share را بزن.'),
          Padding(padding: EdgeInsets.symmetric(vertical: 13), child: Divider(height: 1)),
          _StepRow(number: '۲', title: 'فرمت PGN را انتخاب کن', detail: 'در بخش Share، تب PGN را انتخاب و متن را Copy کن.'),
          Padding(padding: EdgeInsets.symmetric(vertical: 13), child: Divider(height: 1)),
          _StepRow(number: '۳', title: 'اینجا Paste و تحلیل کن', detail: 'هیچ نام کاربری یا رمز Chess.com لازم نیست.'),
        ],
      ),
    );
  }

  Widget _offlineCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
      ),
      child: const Row(
        children: [
          Icon(Icons.wifi_off_rounded, color: AppColors.accent, size: 23),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('تحلیل روی خود دستگاه انجام می‌شود', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
                SizedBox(height: 4),
                Text('پس از نصب، برای تحلیل بازی به اینترنت، API یا اشتراک نیاز نداری.', style: TextStyle(color: AppColors.muted, fontSize: 11, height: 1.7)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.number, required this.title, required this.detail});

  final String number;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 31,
          height: 31,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: AppColors.accent.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
          child: Text(number, style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w900)),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text(detail, style: const TextStyle(color: AppColors.muted, fontSize: 10, height: 1.6)),
            ],
          ),
        ),
      ],
    );
  }
}
