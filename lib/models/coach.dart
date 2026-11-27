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
      title: 'The Hype Coach',
      asset: 'assets/coach/bob_parrot.png',
      intro: 'Big energy, quick encouragement, and clear takeaways.',
      style: 'Upbeat and energetic',
      color: AppColors.accent,
    ),
    Coach(
      id: 'khook',
      name: 'Khook',
      title: 'The Easygoing Coach',
      asset: 'assets/coach/khook_duck.png',
      intro: 'Relaxed, funny, and never judgmental—even after a blunder.',
      style: 'Calm and witty',
      color: AppColors.blue,
    ),
    Coach(
      id: 'peanut',
      name: 'Mr. Peanut',
      title: 'The Analyst',
      asset: 'assets/coach/mr_peanut.png',
      intro:
          'Precise and analytical, with a focus on engine lines and numbers.',
      style: 'Technical and precise',
      color: AppColors.warning,
    ),
    Coach(
      id: 'nilla',
      name: 'Nilla',
      title: 'The Supportive Coach',
      asset: 'assets/coach/nilla.png',
      intro:
          'Friendly, supportive guidance to help you improve one step at a time.',
      style: 'Kind and encouraging',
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
