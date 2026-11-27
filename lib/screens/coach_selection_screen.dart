import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_theme.dart';
import '../models/coach.dart';
import '../services/coach_voice_preview_service.dart';

class CoachSelectionScreen extends StatefulWidget {
  const CoachSelectionScreen({
    super.key,
    required this.onCoachSelected,
    this.popOnSelection = true,
    this.initialCoachId,
  });

  final ValueChanged<Coach> onCoachSelected;
  final bool popOnSelection;
  final String? initialCoachId;

  @override
  State<CoachSelectionScreen> createState() => _CoachSelectionScreenState();
}

class _CoachSelectionScreenState extends State<CoachSelectionScreen> {
  late final PageController _pages;
  late int _selectedIndex;
  bool _saving = false;
  final CoachVoicePreviewService _voicePreview = CoachVoicePreviewService();

  Coach get _selected => Coach.all[_selectedIndex];

  @override
  void initState() {
    super.initState();
    final initialIndex = Coach.all.indexWhere(
      (coach) => coach.id == widget.initialCoachId,
    );
    _selectedIndex = initialIndex < 0 ? 0 : initialIndex;
    _pages = PageController(initialPage: _selectedIndex);
  }

  @override
  void dispose() {
    _pages.dispose();
    unawaited(_voicePreview.dispose());
    super.dispose();
  }

  void _previewVoice(Coach coach) {
    unawaited(_voicePreview.play(coach.voiceAsset));
  }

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
        SnackBar(content: Text('Could not save your coach: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 700;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                compact ? 16 : 22,
                compact ? 10 : 18,
                compact ? 16 : 22,
                compact ? 12 : 20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Image.asset('assets/logo.png', width: 38, height: 38),
                      const SizedBox(width: 10),
                      const Text(
                        'CHESSMEMO',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${_selectedIndex + 1} / ${Coach.all.length}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: compact ? 12 : 26),
                  Text(
                    'Choose your coach',
                    style: TextStyle(
                      fontSize: compact ? 23 : 27,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Swipe to find the voice that fits your game.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                  SizedBox(height: compact ? 10 : 18),
                  Expanded(
                    child: PageView.builder(
                      controller: _pages,
                      itemCount: Coach.all.length,
                      onPageChanged: (index) {
                        setState(() => _selectedIndex = index);
                        _previewVoice(Coach.all[index]);
                      },
                      itemBuilder: (context, index) {
                        final coach = Coach.all[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: MouseRegion(
                            onEnter: (_) => _previewVoice(coach),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              padding: EdgeInsets.all(compact ? 14 : 22),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(26),
                                border: Border.all(
                                  color: coach.color.withValues(alpha: 0.55),
                                ),
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    coach.color.withValues(alpha: 0.12),
                                    AppColors.surface,
                                    AppColors.surface,
                                  ],
                                ),
                              ),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final imageHeight =
                                      (constraints.maxHeight *
                                              (compact ? 0.46 : 0.57))
                                          .clamp(
                                            compact ? 85.0 : 150.0,
                                            compact ? 190.0 : 280.0,
                                          )
                                          .toDouble();
                                  return Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SizedBox(
                                        height: imageHeight,
                                        child: Image.asset(
                                          coach.asset,
                                          fit: BoxFit.contain,
                                          filterQuality: FilterQuality.none,
                                        ),
                                      ),
                                      SizedBox(height: compact ? 8 : 15),
                                      Text(
                                        coach.name,
                                        textDirection: TextDirection.ltr,
                                        style: TextStyle(
                                          fontSize: compact ? 20 : 24,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        coach.title,
                                        style: TextStyle(
                                          color: coach.color,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      SizedBox(height: compact ? 7 : 13),
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 330,
                                        ),
                                        child: Text(
                                          coach.intro,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: AppColors.muted,
                                            fontSize: compact ? 12 : 14,
                                            height: compact ? 1.35 : 1.55,
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  SizedBox(height: compact ? 8 : 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(Coach.all.length, (index) {
                      final selected = index == _selectedIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: selected ? 22 : 7,
                        height: 7,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color:
                              selected
                                  ? _selected.color
                                  : AppColors.surfaceRaised,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      );
                    }),
                  ),
                  SizedBox(height: compact ? 9 : 15),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _saving ? null : _continue,
                      icon:
                          _saving
                              ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.background,
                                ),
                              )
                              : const Icon(Icons.arrow_forward_rounded),
                      label: Text(
                        _saving ? 'Saving…' : 'Continue with ${_selected.name}',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
