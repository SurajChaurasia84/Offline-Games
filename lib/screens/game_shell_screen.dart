import 'package:flutter/material.dart';
import '../games/find_number_game.dart';
import '../games/save_the_doge_game.dart';
import '../games/word_search_game.dart';
import '../models/game_item.dart';
import '../widgets/game_header_bar.dart';
import '../widgets/sprite_ui.dart';

/// Game host screen using the reusable 3D pill GameHeaderBar
/// and an exit confirmation popup only when leaving active gameplay.
class GameShellScreen extends StatefulWidget {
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
  State<GameShellScreen> createState() => _GameShellScreenState();
}

class _GameShellScreenState extends State<GameShellScreen> {
  bool _inGameplay = false;

  void _setInGameplay(bool value) {
    if (mounted && _inGameplay != value) {
      setState(() => _inGameplay = value);
    }
  }

  Future<void> _handleBackPressed(BuildContext context) async {
    if (!_inGameplay) {
      Navigator.of(context).pop();
      return;
    }
    await _confirmExit(context);
  }

  Future<void> _confirmExit(BuildContext context) async {
    final shouldExit = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0xAA0A0410),
      builder: (ctx) => const _ExitGameDialog(),
    );
    if (shouldExit == true && context.mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBackPressed(context);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            // Reusable exact-reference 3D pill header bar
            GameHeaderBar(
              isFavorite: widget.isFavorite,
              soundEnabled: widget.soundEnabled,
              onBack: () => _handleBackPressed(context),
              onToggleFavorite: widget.onToggleFavorite,
              onToggleSound: widget.onToggleSound,
            ),

            // Game Viewport below the header
            Expanded(
              child: SafeArea(
                top: false,
                child: game.id == 'find_number'
                    ? FindNumberGame(
                        soundEnabled: widget.soundEnabled,
                        onToggleSound: widget.onToggleSound,
                        onGoHome: () => _handleBackPressed(context),
                        onGameplayStateChanged: _setInGameplay,
                      )
                    : game.id == 'word_finder'
                        ? WordSearchGame(
                            soundEnabled: widget.soundEnabled,
                            onToggleSound: widget.onToggleSound,
                            onGoHome: () => _handleBackPressed(context),
                            onGameplayStateChanged: _setInGameplay,
                          )
                        : game.id == 'save_the_doge'
                            ? SaveTheDogeGame(
                                soundEnabled: widget.soundEnabled,
                                onToggleSound: widget.onToggleSound,
                                onGoHome: () => _handleBackPressed(context),
                                onGameplayStateChanged: _setInGameplay,
                              )
                            : Center(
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
      ),
    );
  }
}

class _ExitGameDialog extends StatelessWidget {
  const _ExitGameDialog();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: SizedBox(
          width: 300,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: Image.asset('assets/ui/panel_blue.png', fit: BoxFit.fill),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(26, 28, 26, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Exit Game?',
                      style: TextStyle(
                        fontFamily: 'GameDisplay',
                        color: Colors.white,
                        fontSize: 28,
                        letterSpacing: 0.8,
                        shadows: [
                          Shadow(color: Color(0x66000000), offset: Offset(0, 2), blurRadius: 4),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        SpritePillButton(
                          label: 'Exit',
                          isRed: true,
                          width: 112,
                          height: 46,
                          fontSize: 16,
                          icon: Icons.home_rounded,
                          onTap: () => Navigator.of(context).pop(true),
                        ),
                        SpritePillButton(
                          label: 'Stay',
                          isRed: false,
                          width: 112,
                          height: 46,
                          fontSize: 16,
                          icon: Icons.play_arrow_rounded,
                          onTap: () => Navigator.of(context).pop(false),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
