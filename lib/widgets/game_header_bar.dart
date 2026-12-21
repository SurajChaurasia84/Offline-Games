import 'package:flutter/material.dart';

/// Reusable pill-style universal game header bar matching the reference design:
/// Black outer strip + rounded dark charcoal capsule with crisp gray border
/// containing chunky Back, Favorite, and Sound icons.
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
  static const Color _pillBg = Color(0xFF212121);
  static const Color _pillBorder = Color(0xFF5F5F5F);
  static const Color _iconMuted = Color(0xFF8C8C8C);
  static const Color _activeColor = Color(0xFFFB7185);

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      color: _stripBg,
      padding: EdgeInsets.fromLTRB(8, topPad + 4, 8, 6),
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: _pillBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: _pillBorder, width: 1.2),
        ),
        child: Row(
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
            child: Icon(icon, color: color, size: size),
          ),
        ),
      ),
    );
  }
}
