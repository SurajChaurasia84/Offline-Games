import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/game_item.dart';
import 'game_shell_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const String _kFavKey = 'favorite_games_list';
  static const String _kSoundKey = 'sound_enabled';
  static const String _kVibrationKey = 'vibration_enabled';

  final ScrollController _allScrollController = ScrollController();
  final ScrollController _favScrollController = ScrollController();
  final PageController _pageController = PageController();

  bool _showFavoritesOnly = false;
  bool _isEditMode = false;
  bool _appBarVisible = true;
  bool _showScrollToTop = false;
  bool _soundEnabled = true;
  bool _vibrationEnabled = true;
  double _lastOffset = 0;

  // Seed two favorites initially so the white heart badges match the screenshot out of the box
  Set<String> _favorites = {'word_finder', 'find_number'};

  @override
  void initState() {
    super.initState();
    _loadPrefs();
    _allScrollController.addListener(_onAllScroll);
  }

  @override
  void dispose() {
    _allScrollController.removeListener(_onAllScroll);
    _allScrollController.dispose();
    _favScrollController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final savedFavs = prefs.getStringList(_kFavKey);
    if (!mounted) return;
    setState(() {
      if (savedFavs != null) {
        _favorites = savedFavs.toSet();
      }
      _soundEnabled = prefs.getBool(_kSoundKey) ?? true;
      _vibrationEnabled = prefs.getBool(_kVibrationKey) ?? true;
    });
  }

  Future<void> _saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kFavKey, _favorites.toList());
  }

  Future<void> _setSound(bool value) async {
    setState(() => _soundEnabled = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kSoundKey, value);
  }

  Future<void> _setVibration(bool value) async {
    setState(() => _vibrationEnabled = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kVibrationKey, value);
  }

  void _onAllScroll() {
    if (!_allScrollController.hasClients || _showFavoritesOnly) return;
    final offset = _allScrollController.offset;
    final delta = offset - _lastOffset;

    bool nextAppBar = _appBarVisible;
    if (offset <= 24) {
      nextAppBar = true;
    } else if (delta > 6) {
      nextAppBar = false;
    } else if (delta < -6) {
      nextAppBar = true;
    }

    final nextScrollTop = offset > 140;
    _lastOffset = offset;

    if (nextAppBar != _appBarVisible || nextScrollTop != _showScrollToTop) {
      setState(() {
        _appBarVisible = nextAppBar;
        _showScrollToTop = nextScrollTop;
      });
    }
  }

  void _toggleFavorite(String id) {
    setState(() {
      if (_favorites.contains(id)) {
        _favorites.remove(id);
      } else {
        _favorites.add(id);
      }
      if (_favorites.isEmpty) {
        _isEditMode = false;
      }
    });
    _saveFavorites();
  }

  void _switchTab(bool favoritesOnly) {
    final targetPage = favoritesOnly ? 1 : 0;
    if (_showFavoritesOnly == favoritesOnly) return;
    _pageController.animateToPage(
      targetPage,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  void _onPageChanged(int index) {
    final isFavTab = index == 1;
    setState(() {
      _showFavoritesOnly = isFavTab;
      _isEditMode = false;
      _appBarVisible = true;
      _showScrollToTop = !isFavTab && _allScrollController.hasClients && _allScrollController.offset > 140;
      if (_allScrollController.hasClients) {
        _lastOffset = _allScrollController.offset;
      }
    });
  }

  void _scrollToTop() {
    if (!_allScrollController.hasClients) return;
    setState(() => _appBarVisible = true);
    _allScrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _openGame(GameItem game) {
    if (_showFavoritesOnly && _isEditMode) {
      _toggleFavorite(game.id);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StatefulBuilder(
          builder: (ctx, setModalState) {
            return GameShellScreen(
              game: game,
              isFavorite: _favorites.contains(game.id),
              soundEnabled: _soundEnabled,
              onToggleFavorite: () {
                _toggleFavorite(game.id);
                setModalState(() {});
              },
              onToggleSound: () {
                _setSound(!_soundEnabled);
                setModalState(() {});
              },
            );
          },
        ),
      ),
    );
  }

  void _openSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1D0D22),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Settings',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      value: _soundEnabled,
                      activeThumbColor: const Color(0xFF22C55E),
                      secondary: Icon(
                        _soundEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                        color: Colors.white70,
                      ),
                      title: const Text('Sound Effects', style: TextStyle(color: Colors.white)),
                      onChanged: (v) {
                        _setSound(v);
                        setSheetState(() {});
                      },
                    ),
                    SwitchListTile(
                      value: _vibrationEnabled,
                      activeThumbColor: const Color(0xFF22C55E),
                      secondary: const Icon(Icons.vibration_rounded, color: Colors.white70),
                      title: const Text('Vibration', style: TextStyle(color: Colors.white)),
                      onChanged: (v) {
                        _setVibration(v);
                        setSheetState(() {});
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final favGames = kGameCatalog.where((g) => _favorites.contains(g.id)).toList();
    final topPad = MediaQuery.of(context).padding.top;
    const barRowHeight = 68.0;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Swipeable PageView: All Games (0) <-> Favorite (1)
          PageView(
            controller: _pageController,
            onPageChanged: _onPageChanged,
            physics: const BouncingScrollPhysics(),
            children: [
              _buildGridPage(
                games: kGameCatalog,
                controller: _allScrollController,
                topPad: topPad + barRowHeight + 10,
                isFavTab: false,
              ),
              _buildGridPage(
                games: favGames,
                controller: _favScrollController,
                topPad: topPad + barRowHeight + 10,
                isFavTab: true,
              ),
            ],
          ),

          // Solid App Bar row that smoothly slides under the status bar on scroll
          AnimatedPositioned(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            top: _appBarVisible ? topPad : -(barRowHeight + 24),
            left: 0,
            right: 0,
            child: _buildAppBar(),
          ),

          // Always-solid Status Bar background so cards never bleed behind status bar icons
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: topPad,
            child: const ColoredBox(color: AppColors.background),
          ),

          // Floating "↑ Scroll to top" pill (All Games tab)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            bottom: _showScrollToTop ? MediaQuery.of(context).padding.bottom + 20 : -80,
            left: 0,
            right: 0,
            child: Center(
              child: _FloatingPillButton(
                icon: Icons.arrow_upward_rounded,
                label: 'Scroll to top',
                onTap: _scrollToTop,
              ),
            ),
          ),

          // Floating "Edit" pill (Favorite tab)
          AnimatedPositioned(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            bottom: (_showFavoritesOnly && _favorites.isNotEmpty)
                ? MediaQuery.of(context).padding.bottom + 20
                : -80,
            left: 0,
            right: 0,
            child: Center(
              child: _FloatingPillButton(
                icon: _isEditMode ? Icons.check_rounded : Icons.edit_rounded,
                label: _isEditMode ? 'Done' : 'Edit',
                backgroundColor: _isEditMode ? const Color(0xFFFB7185) : AppColors.floatingPill,
                onTap: () => setState(() => _isEditMode = !_isEditMode),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGridPage({
    required List<GameItem> games,
    required ScrollController controller,
    required double topPad,
    required bool isFavTab,
  }) {
    if (games.isEmpty && isFavTab) {
      return const Center(
        child: Text(
          'No favorite games yet.\nTap a game and press ♡ to add it.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppColors.subtitleText,
            fontSize: 15,
            height: 1.5,
          ),
        ),
      );
    }

    return GridView.builder(
      controller: controller,
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: EdgeInsets.fromLTRB(14, topPad, 14, 96),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 12,
        childAspectRatio: 0.67,
      ),
      itemCount: games.length,
      itemBuilder: (context, index) {
        final game = games[index];
        return _GameCard(
          game: game,
          isFavorite: _favorites.contains(game.id),
          isEditMode: isFavTab && _isEditMode,
          onTap: () => _openGame(game),
        );
      },
    );
  }

  Widget _buildAppBar() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 10),
          decoration: const BoxDecoration(
            color: AppColors.background,
            boxShadow: [
              BoxShadow(
                color: Color(0x880D0312),
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Segmented Pill: All Games | Favorite (3D recessed track + raised sliding capsule)
              Expanded(
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF120814),
                        Color(0xFF1E1022),
                        Color(0xFF28172D),
                      ],
                    ),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.16), width: 1.1),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x99000000),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: AnimatedBuilder(
                    animation: _pageController,
                    builder: (context, _) {
                      double page = _showFavoritesOnly ? 1.0 : 0.0;
                      if (_pageController.hasClients && _pageController.position.haveDimensions) {
                        page = (_pageController.page ?? page).clamp(0.0, 1.0);
                      }
                      final alignX = -1.0 + 2.0 * page;
                      final allColor = Color.lerp(Colors.white, AppColors.tabInactiveText, page)!;
                      final favColor = Color.lerp(AppColors.tabInactiveText, Colors.white, page)!;

                      return Stack(
                        children: [
                          // Raised 3D sliding active capsule
                          Align(
                            alignment: Alignment(alignX, 0),
                            child: FractionallySizedBox(
                              widthFactor: 0.5,
                              heightFactor: 1.0,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  gradient: const LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0xFF4B4050),
                                      Color(0xFF332B37),
                                      Color(0xFF241E28),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.22),
                                    width: 1,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x88000000),
                                      blurRadius: 6,
                                      offset: Offset(0, 2.5),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          // Tap labels on top
                          Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _switchTab(false),
                                  child: Center(
                                    child: Text(
                                      'All Games',
                                      style: TextStyle(
                                        color: allColor,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        shadows: const [
                                          Shadow(color: Color(0x99000000), blurRadius: 3, offset: Offset(0, 1.5)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () => _switchTab(true),
                                  child: Center(
                                    child: Text(
                                      'Favorite',
                                      style: TextStyle(
                                        color: favColor,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        shadows: const [
                                          Shadow(color: Color(0x99000000), blurRadius: 3, offset: Offset(0, 1.5)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Raised 3D Circular Settings button (replaces Trophy icon)
              GestureDetector(
                onTap: _openSettings,
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF36243B),
                        Color(0xFF211226),
                        Color(0xFF140918),
                      ],
                    ),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.18), width: 1.1),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x99000000),
                        blurRadius: 8,
                        offset: Offset(0, 3.5),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.settings_rounded,
                    color: Color(0xFFBFB3C6),
                    size: 25,
                    shadows: [
                      Shadow(
                        color: Color(0xAA000000),
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        // Soft bottom shadow fade so cards smoothly disappear under the bar
        IgnorePointer(
          child: Container(
            height: 16,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x9916051B),
                  Color(0x0016051B),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.game,
    required this.isFavorite,
    required this.isEditMode,
    required this.onTap,
  });

  final GameItem game;
  final bool isFavorite;
  final bool isEditMode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: game.cardTint ?? AppColors.cardSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.cardBorder, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Square top artwork with corner badges
            AspectRatio(
              aspectRatio: 1,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.all(Radius.circular(17)),
                    child: game.iconAsset != null
                        ? Image.asset(
                            game.iconAsset!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _buildFallbackArtwork(),
                          )
                        : _buildFallbackArtwork(),
                  ),

                  // Bottom-right numeric level badge (like 100 / 90 / 150)
                  if (game.badgeText != null)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: game.badgeColor ?? AppColors.badgeOrange,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(12),
                            bottomRight: Radius.circular(17),
                          ),
                        ),
                        child: Text(
                          game.badgeText!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            height: 1.05,
                          ),
                        ),
                      ),
                    ),

                  // Top-right white Heart badge (matches screenshot!) or X in Edit Mode
                  if (isFavorite)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: isEditMode ? const Color(0xFFFB7185) : const Color(0x991E1624),
                          borderRadius: const BorderRadius.only(
                            bottomLeft: Radius.circular(14),
                            topRight: Radius.circular(17),
                          ),
                        ),
                        child: Icon(
                          isEditMode ? Icons.close_rounded : Icons.favorite_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Bottom title + category
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      game.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.2,
                        fontWeight: FontWeight.w600,
                        height: 1.12,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      game.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.subtitleText,
                        fontSize: 9.8,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFallbackArtwork() {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [game.accentTop, game.accentBottom],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(
          game.fallbackIcon ?? Icons.sports_esports_rounded,
          color: game.accentTop.computeLuminance() > 0.7 ? const Color(0xFF1E293B) : Colors.white,
          size: 46,
        ),
      ),
    );
  }
}

class _FloatingPillButton extends StatelessWidget {
  const _FloatingPillButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.backgroundColor = AppColors.floatingPill,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFF6B5C75), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x88000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.white, size: 19),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
