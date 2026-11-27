import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class Coach {
  const Coach({
    required this.id,
    required this.name,
    required this.title,
    required this.asset,
    required this.voiceAsset,
    required this.intro,
    required this.style,
    required this.color,
  });

  final String id;
  final String name;
  final String title;
  final String asset;
  final String voiceAsset;
  final String intro;
  final String style;
  final Color color;

  static const all = <Coach>[
    Coach(
      id: 'bob',
      name: 'Bob the Parrot',
      title: 'The No-Excuses Coach',
      asset: 'assets/coach/bob_parrot.png',
      voiceAsset: 'assets/coach/voices/bob_parrot.mp3',
      intro:
          'Firm standards, honest feedback, and one concrete correction every game.',
      style: 'Strict and direct',
      color: AppColors.accent,
    ),
    Coach(
      id: 'khook',
      name: 'Khook',
      title: 'The Goofy Firecracker',
      asset: 'assets/coach/khook_duck.png',
      voiceAsset: 'assets/coach/voices/khook_duck.mp3',
      intro:
          'Maximum excitement, silly detours, and surprisingly sharp chess reminders.',
      style: 'Excitable and goofy',
      color: AppColors.blue,
    ),
    Coach(
      id: 'peanut',
      name: 'Mr. Peanut',
      title: 'The Hungry Analyst',
      asset: 'assets/coach/mr_peanut.png',
      voiceAsset: 'assets/coach/voices/mr_peanut.mp3',
      intro:
          'A round, snack-loving analyst who measures tactics in pawns and peanuts.',
      style: 'Precise, hungry, and food-obsessed',
      color: AppColors.warning,
    ),
    Coach(
      id: 'nilla',
      name: 'Nilla',
      title: 'The Kind Taskmaster',
      asset: 'assets/coach/nilla.png',
      voiceAsset: 'assets/coach/voices/nilla.mp3',
      intro:
          'Warm encouragement, high standards, and no skipping the hard lessons.',
      style: 'Supportive but strict',
      color: AppColors.purple,
    ),
    Coach(
      id: 'gotham',
      name: 'Gotham Chess',
      title: 'The Tactical Showman',
      asset: 'assets/coach/gothamchess.png',
      voiceAsset: 'assets/coach/voices/gothamchess.mp3',
      intro:
          'Fast, dramatic lessons that turn a critical position into a clear calculation challenge.',
      style: 'Energetic, tactical, and theatrical',
      color: AppColors.warning,
    ),
    Coach(
      id: 'gugugulab',
      name: 'Gugu Gulab',
      title: 'The Creative Challenger',
      asset: 'assets/coach/gugugulab.png',
      voiceAsset: 'assets/coach/voices/gugugulab.mp3',
      intro:
          'Playful prompts that encourage curiosity, candidate moves, and practical ideas.',
      style: 'Curious and imaginative',
      color: AppColors.blue,
    ),
    Coach(
      id: 'ms_wilson',
      name: 'Ms. Wilson',
      title: 'The Elegant Charmer',
      asset: 'assets/coach/ms.wilson.png',
      voiceAsset: 'assets/coach/voices/ms.wilson.mp3',
      intro:
          'A beautiful, graceful mentor with affectionate teasing and a little romance—with the chess lesson intact.',
      style: 'Warm and playfully romantic',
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
