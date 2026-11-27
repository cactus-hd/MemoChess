import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../models/chess_game.dart';

class GameModeBadge extends StatelessWidget {
  const GameModeBadge({super.key, required this.game, this.compact = false});

  final ChessGame game;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final mode = game.gameModeLabel;
    final asset = game.gameModeAsset;

    return Tooltip(
      message:
          mode == null
              ? 'The PGN does not contain a supported time control.'
              : '$mode · ${game.timeControl}',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 7 : 9,
          vertical: compact ? 4 : 5,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (asset == null)
              Icon(
                Icons.timer_outlined,
                size: compact ? 13 : 15,
                color: AppColors.muted,
              )
            else
              Image.asset(
                asset,
                width: compact ? 14 : 16,
                height: compact ? 14 : 16,
                fit: BoxFit.contain,
              ),
            const SizedBox(width: 5),
            Text(
              mode ?? 'Unknown mode',
              style: TextStyle(
                color: mode == null ? AppColors.muted : AppColors.text,
                fontSize: compact ? 9 : 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
