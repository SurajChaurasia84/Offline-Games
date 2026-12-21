import 'package:flutter/material.dart';
import '../models/game_item.dart';
import '../widgets/game_header_bar.dart';

/// Game host screen using the reusable pill-style GameHeaderBar.
class GameShellScreen extends StatelessWidget {
  const GameShellScreen({
    super.key,
    required this.game,
    required this.isFavorite,
    required this.soundEnabled,
    required this.onToggleFavorite,
    required this.onToggleSound,
  });

  final GameItem game;
  final bool isFavorite;
  final bool soundEnabled;
  final VoidCallback onToggleFavorite;
  final VoidCallback onToggleSound;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // Reusable exact-reference pill header bar
          GameHeaderBar(
            isFavorite: isFavorite,
            soundEnabled: soundEnabled,
            onBack: () => Navigator.of(context).pop(),
            onToggleFavorite: onToggleFavorite,
            onToggleSound: onToggleSound,
          ),

          // Game Viewport below the header
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: SizedBox(
                        width: 140,
                        height: 140,
                        child: game.iconAsset != null
                            ? Image.asset(game.iconAsset!, fit: BoxFit.cover)
                            : DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [game.accentTop, game.accentBottom],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                ),
                                child: Icon(
                                  game.fallbackIcon ?? Icons.sports_esports_rounded,
                                  color: Colors.white,
                                  size: 64,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      game.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      game.category,
                      style: const TextStyle(
                        color: AppColors.subtitleText,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
