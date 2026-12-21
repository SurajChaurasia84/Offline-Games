import 'package:flutter/material.dart';

/// Reusable 3D pill-style universal game header bar matching the reference design:
/// Black outer strip + raised beveled dark charcoal capsule (gradient + top highlight + bottom shadow)
/// containing embossed Back, Favorite, and Sound icons.
class GameHeaderBar extends StatelessWidget {
  const GameHeaderBar({
    super.key,
    required this.isFavorite,
    required this.soundEnabled,
    required this.onBack,
    required this.onToggleFavorite,
    required this.onToggleSound,
  });

  final bool isFavorite;
  final bool soundEnabled;
  final VoidCallback onBack;
  final VoidCallback onToggleFavorite;
  final VoidCallback onToggleSound;

  static const Color _stripBg = Color(0xFF000000);
  static const Color _iconMuted = Color(0xFF969696);
  static const Color _activeColor = Color(0xFFFB7185);

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      color: _stripBg,
      padding: EdgeInsets.fromLTRB(8, topPad + 4, 8, 7),
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF343434),
              Color(0xFF212121),
              Color(0xFF151515),
            ],
            stops: [0.0, 0.45, 1.0],
          ),
          border: Border.all(color: const Color(0xFF6B6B6B), width: 1.3),
          boxShadow: const [
            // Soft outer elevation shadow
            BoxShadow(
              color: Color(0xB3000000),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
            // Subtle bottom rim depth
            BoxShadow(
              color: Color(0xFF0A0A0A),
              blurRadius: 0,
              offset: Offset(0, 2.5),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Top inner glossy specular rim
            Positioned(
              top: 1.5,
              left: 22,
              right: 22,
              child: IgnorePointer(
                child: Container(
                  height: 1.5,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: LinearGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.04),
                        Colors.white.withValues(alpha: 0.28),
                        Colors.white.withValues(alpha: 0.04),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Bottom inner dark bevel line
            Positioned(
              bottom: 1.5,
              left: 22,
              right: 22,
              child: IgnorePointer(
                child: Container(
                  height: 1.2,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: Colors.black.withValues(alpha: 0.45),
                  ),
                ),
              ),
            ),
            // Icons Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _HeaderIconButton(
                  icon: Icons.arrow_back_rounded,
                  color: _iconMuted,
                  size: 28,
                  onTap: onBack,
                  padding: const EdgeInsets.only(left: 18, right: 12),
                ),
                _HeaderIconButton(
                  icon: Icons.favorite_rounded,
                  color: isFavorite ? _activeColor : _iconMuted,
                  size: 26,
                  onTap: onToggleFavorite,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
                _HeaderIconButton(
                  icon: soundEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                  color: soundEnabled ? _iconMuted : _activeColor,
                  size: 28,
                  onTap: onToggleSound,
                  padding: const EdgeInsets.only(left: 12, right: 18),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.color,
    required this.size,
    required this.onTap,
    required this.padding,
  });

  final IconData icon;
  final Color color;
  final double size;
  final VoidCallback onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: double.infinity,
        child: Padding(
          padding: padding,
          child: Center(
            child: Icon(
              icon,
              color: color,
              size: size,
              shadows: const [
                Shadow(
                  color: Color(0xCC000000),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
