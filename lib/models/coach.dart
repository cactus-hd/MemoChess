import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class Coach {
  const Coach({
    required this.id,
    required this.name,
    required this.title,
    required this.asset,
    required this.intro,
    required this.style,
    required this.color,
  });

  final String id;
  final String name;
  final String title;
  final String asset;
  final String intro;
  final String style;
  final Color color;

  static const all = <Coach>[
    Coach(
      id: 'bob',
      name: 'Bob the Parrot',
      title: 'مربی پرانرژی',
      asset: 'assets/coach/bob_parrot.png',
      intro: 'پر از هیجان، تشویق و نکته‌های کوتاه و مستقیم.',
      style: 'شاد و پرانرژی',
      color: AppColors.accent,
    ),
    Coach(
      id: 'khook',
      name: 'Khook',
      title: 'مربی خونسرد',
      asset: 'assets/coach/khook_duck.png',
      intro: 'آروم، بامزه و بدون سرزنش؛ حتی بعد از یک اشتباه بزرگ.',
      style: 'آرام و شوخ‌طبع',
      color: AppColors.blue,
    ),
    Coach(
      id: 'peanut',
      name: 'Mr. Peanut',
      title: 'تحلیل‌گر دقیق',
      asset: 'assets/coach/mr_peanut.png',
      intro: 'منظم و تحلیلی؛ تمرکز روی عددها، حرکت بهتر و دلیل انتخاب.',
      style: 'فنی و دقیق',
      color: AppColors.warning,
    ),
    Coach(
      id: 'nilla',
      name: 'Nilla',
      title: 'مربی همراه',
      asset: 'assets/coach/nilla.png',
      intro: 'حمایتگر و دوستانه؛ قدم‌به‌قدم کمکت می‌کند بهتر شوی.',
      style: 'مهربان و همراه',
      color: AppColors.purple,
    ),
  ];

  static Coach? byId(String? id) {
    if (id == null) return null;
    for (final coach in all) {
      if (coach.id == id) return coach;
    }
    return null;
  }
}
