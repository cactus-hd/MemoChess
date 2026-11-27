import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_theme.dart';
import '../models/coach.dart';

class CoachSelectionScreen extends StatefulWidget {
  const CoachSelectionScreen({
    super.key,
    required this.onCoachSelected,
    this.popOnSelection = true,
  });

  final ValueChanged<Coach> onCoachSelected;
  final bool popOnSelection;

  @override
  State<CoachSelectionScreen> createState() => _CoachSelectionScreenState();
}

class _CoachSelectionScreenState extends State<CoachSelectionScreen> {
  Coach _selected = Coach.all.first;
  bool _saving = false;

  Future<void> _continue() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await SharedPreferencesAsync().setString('selected_coach', _selected.id);
      if (!mounted) return;
      widget.onCoachSelected(_selected);
      if (widget.popOnSelection && mounted) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ذخیره مربی انجام نشد: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 28, 22, 22),
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Icon(Icons.auto_awesome_rounded, color: AppColors.accent),
                    ),
                    const SizedBox(width: 12),
                    const Text('CHESSMEMO', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2.2)),
                  ],
                ),
                const SizedBox(height: 34),
                const Text(
                  'از این به بعد، تنها تحلیل نمی‌کنی.',
                  style: TextStyle(fontSize: 28, height: 1.35, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 10),
                const Text(
                  'مربی خودت را انتخاب کن. هر چهار نفر با سبک متفاوت، نتیجه تحلیل موتور را برایت توضیح می‌دهند.',
                  style: TextStyle(color: AppColors.muted, height: 1.9, fontSize: 14),
                ),
                const SizedBox(height: 26),
                ...Coach.all.map(_coachCard),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _saving ? null : _continue,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text(_saving ? 'در حال ذخیره...' : 'شروع با ${_selected.name}'),
                ),
                const SizedBox(height: 12),
                const Text(
                  'انتخاب مربی بعداً از داخل برنامه قابل تغییر است.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _coachCard(Coach coach) {
    final selected = _selected.id == coach.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => setState(() => _selected = coach),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: selected ? coach.color.withValues(alpha: 0.09) : AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? coach.color : AppColors.border, width: selected ? 1.6 : 1),
          ),
          child: Row(
            children: [
              Container(
                width: 82,
                height: 82,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: coach.color.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Image.asset(coach.asset, fit: BoxFit.contain, filterQuality: FilterQuality.none),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(coach.name, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 3),
                    Text(coach.title, style: TextStyle(color: coach.color, fontSize: 12, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 7),
                    Text(coach.intro, style: const TextStyle(color: AppColors.muted, fontSize: 12, height: 1.65)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                color: selected ? coach.color : AppColors.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
