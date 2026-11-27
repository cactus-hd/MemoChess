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
      title: 'The Hype Coach',
      asset: 'assets/coach/bob_parrot.png',
      voiceAsset: 'assets/coach/voices/bob_parrot.mp3',
      intro: 'Big energy, quick encouragement, and clear takeaways.',
      style: 'Upbeat and energetic',
      color: AppColors.accent,
    ),
    Coach(
      id: 'khook',
      name: 'Khook',
      title: 'The Easygoing Coach',
      asset: 'assets/coach/khook_duck.png',
      voiceAsset: 'assets/coach/voices/khook_duck.mp3',
      intro: 'Relaxed, funny, and never judgmental—even after a blunder.',
      style: 'Calm and witty',
      color: AppColors.blue,
    ),
    Coach(
      id: 'peanut',
      name: 'Mr. Peanut',
      title: 'The Analyst',
      asset: 'assets/coach/mr_peanut.png',
      voiceAsset: 'assets/coach/voices/mr_peanut.mp3',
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
      voiceAsset: 'assets/coach/voices/nilla.mp3',
      intro:
          'Friendly, supportive guidance to help you improve one step at a time.',
      style: 'Kind and encouraging',
      color: AppColors.purple,
    ),
    Coach(
      id: 'gotham',
      name: 'Gotham Chess',
      title: 'The Tactical Motivator',
      asset: 'assets/coach/gothamchess.png',
      voiceAsset: 'assets/coach/voices/gothamchess.mp3',
      intro:
          'Direct, high-energy lessons that turn missed tactics into clear calculation habits.',
      style: 'Bold and tactical',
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
      title: 'The Patient Teacher',
      asset: 'assets/coach/ms.wilson.png',
      voiceAsset: 'assets/coach/voices/ms.wilson.mp3',
      intro:
          'Structured, supportive lessons that build one dependable thinking habit at a time.',
      style: 'Patient and methodical',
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
