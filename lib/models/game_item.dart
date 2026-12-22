import 'package:flutter/material.dart';

class GameItem {
  const GameItem({
    required this.id,
    required this.title,
    required this.category,
    required this.accentTop,
    required this.accentBottom,
    this.iconAsset,
    this.fallbackIcon,
    this.badgeText,
    this.badgeColor,
    this.cardTint,
  });

  final String id;
  final String title;
  final String category;
  final Color accentTop;
  final Color accentBottom;
  final String? iconAsset;
  final IconData? fallbackIcon;
  final String? badgeText;
  final Color? badgeColor;
  final Color? cardTint;
}

class AppColors {
  // Sampled directly from the reference video / screenshot
  static const Color background = Color(0xFF250C2C);
  static const Color appBarPill = Color(0xFF1A0E1C);
  static const Color activeTab = Color(0xFF2F2833);
  static const Color tabInactiveText = Color(0xFF9C90A2);
  static const Color cardSurface = Color(0xFF3E3046);
  static const Color cardBorder = Color(0x1AFFFFFF);
  static const Color subtitleText = Color(0xFFB5A8BC);
  static const Color floatingPill = Color(0xFF4F4258);
  static const Color badgeOrange = Color(0xFFF97316);
  static const Color badgeTeal = Color(0xFF0EA5A4);
}

const List<GameItem> kGameCatalog = [
  GameItem(
    id: 'water_sort',
    title: 'WATER SORT',
    category: 'PUZZLE',
    accentTop: Color(0xFF38BDF8),
    accentBottom: Color(0xFF1D4ED8),
    iconAsset: 'assets/icons/icon_water_sort.png',
    badgeText: '100',
    badgeColor: AppColors.badgeTeal,
    cardTint: Color(0xFF353D56),
  ),
  GameItem(
    id: 'game_2048',
    title: '2048 MERGE',
    category: 'BRAIN',
    accentTop: Color(0xFFFBBF24),
    accentBottom: Color(0xFFB45309),
    iconAsset: 'assets/icons/icon_game_2048.png',
    cardTint: Color(0xFF4B3A3A),
  ),
  GameItem(
    id: 'color_blocks',
    title: 'COLOR BLOCKS',
    category: 'PUZZLE',
    accentTop: Color(0xFF34D399),
    accentBottom: Color(0xFF047857),
    iconAsset: 'assets/icons/icon_color_blocks.png',
    cardTint: Color(0xFF2F4447),
  ),
  GameItem(
    id: 'word_finder',
    title: 'WORD SEARCH',
    category: 'PUZZLE',
    accentTop: Color(0xFFA78BFA),
    accentBottom: Color(0xFF4C1D95),
    iconAsset: 'assets/icons/icon_word_finder.png',
    cardTint: Color(0xFF423454),
  ),
  GameItem(
    id: 'color_pop',
    title: 'COLOR POP',
    category: 'ARCADE',
    accentTop: Color(0xFFF472B6),
    accentBottom: Color(0xFF7E22CE),
    iconAsset: 'assets/icons/icon_color_pop.png',
    badgeText: '90',
    badgeColor: AppColors.badgeOrange,
    cardTint: Color(0xFF493250),
  ),
  GameItem(
    id: 'maze_paint',
    title: 'COLOR MAZE',
    category: 'PUZZLE',
    accentTop: Color(0xFFFB7185),
    accentBottom: Color(0xFF9F1239),
    iconAsset: 'assets/icons/icon_maze_paint.png',
    cardTint: Color(0xFF4A3142),
  ),
  GameItem(
    id: 'nuts_bolts',
    title: 'NUTS & BOLTS',
    category: 'PUZZLE',
    accentTop: Color(0xFFFB923C),
    accentBottom: Color(0xFF9A3412),
    iconAsset: 'assets/icons/icon_nuts_bolts.jpg',
    badgeText: '150',
    badgeColor: AppColors.badgeOrange,
    cardTint: Color(0xFF4B3736),
  ),
  GameItem(
    id: 'save_the_doge',
    title: 'SAVE THE DOGE',
    category: 'PUZZLE',
    accentTop: Color(0xFFFDE68A),
    accentBottom: Color(0xFFF59E0B),
    fallbackIcon: Icons.pets_rounded,
    badgeText: '150',
    badgeColor: AppColors.badgeOrange,
    cardTint: Color(0xFF4A3D39),
  ),
  GameItem(
    id: 'find_number',
    title: 'FIND NUMBER',
    category: 'PUZZLE',
    accentTop: Color(0xFFF8FAFC),
    accentBottom: Color(0xFFE2E8F0),
    fallbackIcon: Icons.looks_one_rounded,
    cardTint: Color(0xFF463B50),
  ),
  GameItem(
    id: 'knife_hit',
    title: 'KNIFE HIT',
    category: 'ACTION',
    accentTop: Color(0xFF334155),
    accentBottom: Color(0xFF0F172A),
    fallbackIcon: Icons.gps_fixed_rounded,
    cardTint: Color(0xFF333A4D),
  ),
  GameItem(
    id: 'tic_tac_toe',
    title: 'TIC TAC TOE',
    category: 'BOARD',
    accentTop: Color(0xFF2563EB),
    accentBottom: Color(0xFF1E3A8A),
    fallbackIcon: Icons.grid_3x3_rounded,
    cardTint: Color(0xFF2D3856),
  ),
  GameItem(
    id: 'pool_shoot',
    title: 'POOL SHOOT',
    category: 'PUZZLE',
    accentTop: Color(0xFF22C55E),
    accentBottom: Color(0xFF14532D),
    fallbackIcon: Icons.sports_baseball_rounded,
    cardTint: Color(0xFF2F443E),
  ),
  GameItem(
    id: 'ludo_classic',
    title: 'LUDO',
    category: 'BOARD',
    accentTop: Color(0xFFEF4444),
    accentBottom: Color(0xFF991B1B),
    fallbackIcon: Icons.casino_rounded,
    cardTint: Color(0xFF493240),
  ),
  GameItem(
    id: 'jigsaw_puzzle',
    title: 'JIGSAW PUZZLE',
    category: 'PUZZLE',
    accentTop: Color(0xFFF59E0B),
    accentBottom: Color(0xFFB45309),
    fallbackIcon: Icons.extension_rounded,
    cardTint: Color(0xFF4A3D39),
  ),
  GameItem(
    id: 'snake_run',
    title: 'SNAKE RUN',
    category: 'ARCADE',
    accentTop: Color(0xFF10B981),
    accentBottom: Color(0xFF047857),
    fallbackIcon: Icons.route_rounded,
    badgeText: '100',
    badgeColor: AppColors.badgeOrange,
    cardTint: Color(0xFF2E4544),
  ),
  GameItem(
    id: 'math_quiz',
    title: 'MATH QUIZ',
    category: 'BRAIN',
    accentTop: Color(0xFF6366F1),
    accentBottom: Color(0xFF3730A3),
    fallbackIcon: Icons.calculate_rounded,
    cardTint: Color(0xFF393658),
  ),
  GameItem(
    id: 'archery_pro',
    title: 'ARCHERS RANDOM',
    category: 'ACTION',
    accentTop: Color(0xFF0EA5E9),
    accentBottom: Color(0xFF0369A1),
    fallbackIcon: Icons.track_changes_rounded,
    cardTint: Color(0xFF2F3F52),
  ),
  GameItem(
    id: 'four_colors',
    title: '4 COLORS',
    category: 'BOARD',
    accentTop: Color(0xFFEC4899),
    accentBottom: Color(0xFF9D174D),
    fallbackIcon: Icons.style_rounded,
    cardTint: Color(0xFF49324A),
  ),
  GameItem(
    id: 'tile_match',
    title: 'TILE MATCH',
    category: 'PUZZLE',
    accentTop: Color(0xFF84CC16),
    accentBottom: Color(0xFF4D7C0F),
    fallbackIcon: Icons.apps_rounded,
    cardTint: Color(0xFF3A4439),
  ),
];
