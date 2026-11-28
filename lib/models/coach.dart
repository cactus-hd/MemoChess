import 'package:flutter/material.dart';

import '../core/app_theme.dart';

class Coach {
  const Coach({
    required this.id,
    required this.name,
    required this.title,
    required this.asset,
    required this.voiceAsset,
    required this.ratingVoiceDirectory,
    required this.intro,
    required this.style,
    required this.color,
  });

  final String id;
  final String name;
  final String title;
  final String asset;
  final String voiceAsset;
  final String ratingVoiceDirectory;
  final String intro;
  final String style;
  final Color color;

  static const all = <Coach>[
    Coach(
      id: 'gotham',
      name: 'Gotham Chess',
      title: 'The Tactical Showman',
      asset: 'assets/coach/gothamchess.png',
      voiceAsset: 'assets/coach/voices/gothamchess.mp3',
      ratingVoiceDirectory: 'assets/coach/voices/gothamchess',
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
      ratingVoiceDirectory: 'assets/coach/voices/gugu gulab',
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
      ratingVoiceDirectory: 'assets/coach/voices/ms.wilson',
      intro:
          'A beautiful, graceful mentor with affectionate teasing and a little romance—with the chess lesson intact.',
      style: 'Warm and playfully romantic',
      color: AppColors.purple,
    ),
    Coach(
      id: 'nilla',
      name: 'Nilla',
      title: 'The Kind Taskmaster',
      asset: 'assets/coach/nilla.png',
      voiceAsset: 'assets/coach/voices/nilla.mp3',
      ratingVoiceDirectory: 'assets/coach/voices/nilla',
      intro:
          'Warm encouragement, high standards, and no skipping the hard lessons.',
      style: 'Supportive but strict',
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
