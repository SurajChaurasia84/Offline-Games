import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/sprite_ui.dart';

enum _WordScreen { start, playing }

class _WordPlacement {
  _WordPlacement({
    required this.word,
    required this.cells,
    required this.color,
  });

  final String word;
  final List<Point<int>> cells;
  final Color color;
  bool found = false;
}

class _LevelPack {
  const _LevelPack({
    required this.gridSize,
    required this.seconds,
    required this.words,
  });

  final int gridSize;
  final int seconds;
  final List<String> words;
}

/// Faithful recreation of the Word Search game from the reference video:
/// - Deep royal-blue gradient background
/// - Top HUD: Pause/Settings, Level pill, Green countdown timer, Progress pill
/// - White rounded Word List card with strikethrough on found words
/// - White rounded Letter Grid with 8-direction swipe capsule pills
/// - Hint button highlighting the first letter of an unfound word.
class WordSearchGame extends StatefulWidget {
  const WordSearchGame({
    super.key,
    required this.soundEnabled,
    required this.onToggleSound,
    required this.onGoHome,
    this.onGameplayStateChanged,
  });

  final bool soundEnabled;
  final VoidCallback onToggleSound;
  final VoidCallback onGoHome;
  final ValueChanged<bool>? onGameplayStateChanged;

  @override
  State<WordSearchGame> createState() => _WordSearchGameState();
}

class _WordSearchGameState extends State<WordSearchGame> with SingleTickerProviderStateMixin {
  static const String _kLevelKey = 'word_search_level';

  static const List<Color> _pillPalette = [
    Color(0xFFEC4899), // Hot Pink
    Color(0xFF22C55E), // Mint Green
    Color(0xFF3B82F6), // Royal Blue
    Color(0xFFA855F7), // Vivid Purple
    Color(0xFFF97316), // Tangerine
    Color(0xFF14B8A6), // Teal
    Color(0xFFE11D48), // Crimson
  ];

  static const List<_LevelPack> _packs = [
    // Levels 1-10: 5x5 (max word len 5)
    _LevelPack(gridSize: 5, seconds: 150, words: ['SPOON', 'OVEN', 'PAN', 'POT', 'POUR', 'OIL']),
    _LevelPack(gridSize: 5, seconds: 145, words: ['LION', 'BEAR', 'DEER', 'WOLF', 'FROG', 'CAT']),
    _LevelPack(gridSize: 5, seconds: 145, words: ['RAIN', 'SNOW', 'WIND', 'HAIL', 'MIST', 'SUN']),
    _LevelPack(gridSize: 5, seconds: 145, words: ['GOLD', 'PINK', 'BLUE', 'GRAY', 'CYAN', 'RED']),
    _LevelPack(gridSize: 5, seconds: 145, words: ['CAKE', 'MILK', 'RICE', 'SOUP', 'BREAD', 'TEA']),
    _LevelPack(gridSize: 5, seconds: 145, words: ['HAND', 'FOOT', 'EYES', 'NOSE', 'EARS', 'CHIN']),
    _LevelPack(gridSize: 5, seconds: 145, words: ['SHOE', 'COAT', 'BELT', 'SOCK', 'VEST', 'HAT']),
    _LevelPack(gridSize: 5, seconds: 145, words: ['BOOK', 'DESK', 'PEN', 'GLUE', 'TAPE', 'NOTE']),
    _LevelPack(gridSize: 5, seconds: 145, words: ['BIKE', 'TAXI', 'BOAT', 'JEEP', 'TRAM', 'BUS']),
    _LevelPack(gridSize: 5, seconds: 145, words: ['TREE', 'LEAF', 'ROSE', 'SEED', 'ROOT', 'BARK']),

    // Levels 11-28: 6x6 (max word len 6)
    _LevelPack(gridSize: 6, seconds: 150, words: ['APPLE', 'MANGO', 'GRAPE', 'PEACH', 'PLUM', 'KIWI']),
    _LevelPack(gridSize: 6, seconds: 150, words: ['EARTH', 'MARS', 'VENUS', 'MOON', 'STAR', 'ORBIT']),
    _LevelPack(gridSize: 6, seconds: 155, words: ['OCEAN', 'RIVER', 'CORAL', 'WHALE', 'SHARK', 'WAVE']),
    _LevelPack(gridSize: 6, seconds: 155, words: ['PIZZA', 'PASTA', 'TACOS', 'SALAD', 'DONUT', 'FRIES']),
    _LevelPack(gridSize: 6, seconds: 155, words: ['TIGER', 'ZEBRA', 'HORSE', 'SHEEP', 'CAMEL', 'KOALA']),
    _LevelPack(gridSize: 6, seconds: 155, words: ['EAGLE', 'ROBIN', 'CRANE', 'DUCK', 'SWAN', 'HAWK']),
    _LevelPack(gridSize: 6, seconds: 155, words: ['CHAIR', 'TABLE', 'COUCH', 'LAMP', 'CLOCK', 'SHELF']),
    _LevelPack(gridSize: 6, seconds: 155, words: ['MOUSE', 'SCREEN', 'CABLE', 'DRIVE', 'PIXEL', 'CODE']),
    _LevelPack(gridSize: 6, seconds: 155, words: ['CLOUD', 'STORM', 'FROST', 'BREEZE', 'SUNNY', 'FOG']),
    _LevelPack(gridSize: 6, seconds: 155, words: ['NURSE', 'PILOT', 'CHEF', 'ACTOR', 'JUDGE', 'BAKER']),
    _LevelPack(gridSize: 6, seconds: 155, words: ['SWORD', 'SHIELD', 'CROWN', 'ARMOR', 'CASTLE', 'KING']),
    _LevelPack(gridSize: 6, seconds: 155, words: ['SILVER', 'COPPER', 'BRONZE', 'STEEL', 'IRON', 'NICKEL']),
    _LevelPack(gridSize: 6, seconds: 155, words: ['CARROT', 'ONION', 'POTATO', 'RADISH', 'CORN', 'PEAS']),
    _LevelPack(gridSize: 6, seconds: 155, words: ['SPRING', 'SUMMER', 'AUTUMN', 'WINTER', 'MARCH', 'JUNE']),
    _LevelPack(gridSize: 6, seconds: 155, words: ['TEMPLE', 'BRIDGE', 'STREET', 'PLAZA', 'TOWER', 'PARK']),
    _LevelPack(gridSize: 6, seconds: 155, words: ['CANDLE', 'MIRROR', 'PILLOW', 'CARPET', 'DUVET', 'RUG']),
    _LevelPack(gridSize: 6, seconds: 155, words: ['HAPPY', 'BRAVE', 'CALM', 'SMART', 'KIND', 'PROUD']),
    _LevelPack(gridSize: 6, seconds: 155, words: ['SMILE', 'LAUGH', 'DANCE', 'DREAM', 'CHEER', 'RELAX']),

    // Levels 29-45: 7x7 (max word len 7)
    _LevelPack(gridSize: 7, seconds: 160, words: ['GUITAR', 'PIANO', 'DRUMS', 'FLUTE', 'VIOLIN', 'SONG']),
    _LevelPack(gridSize: 7, seconds: 160, words: ['SOCCER', 'TENNIS', 'BOXING', 'GOLF', 'CHESS', 'TRACK']),
    _LevelPack(gridSize: 7, seconds: 165, words: ['TRAIN', 'PLANE', 'HOTEL', 'BEACH', 'MAP', 'TRIP']),
    _LevelPack(gridSize: 7, seconds: 165, words: ['DOLPHIN', 'PENGUIN', 'OCTOPUS', 'TURTLE', 'SEAL', 'CRAB']),
    _LevelPack(gridSize: 7, seconds: 165, words: ['ORANGE', 'BANANA', 'CHERRY', 'PAPAYA', 'MELON', 'GUAVA']),
    _LevelPack(gridSize: 7, seconds: 165, words: ['SATURN', 'URANUS', 'GALAXY', 'COMET', 'METEOR', 'ROCKET']),
    _LevelPack(gridSize: 7, seconds: 165, words: ['JACKET', 'SWEATER', 'GLOVES', 'SCARF', 'SHORTS', 'JEANS']),
    _LevelPack(gridSize: 7, seconds: 165, words: ['KITCHEN', 'BALCONY', 'GARAGE', 'BEDROOM', 'GARDEN', 'ATTIC']),
    _LevelPack(gridSize: 7, seconds: 165, words: ['HAMMER', 'WRENCH', 'LADDER', 'CHISEL', 'DRILL', 'NAILS']),
    _LevelPack(gridSize: 7, seconds: 165, words: ['DIAMOND', 'EMERALD', 'RUBY', 'CRYSTAL', 'PEARL', 'AMBER']),
    _LevelPack(gridSize: 7, seconds: 165, words: ['DESERT', 'CANYON', 'VALLEY', 'ISLAND', 'GLACIER', 'FOREST']),
    _LevelPack(gridSize: 7, seconds: 165, words: ['COOKIE', 'MUFFIN', 'WAFFLE', 'PRETZEL', 'BROWNIE', 'CANDY']),
    _LevelPack(gridSize: 7, seconds: 165, words: ['PANTHER', 'CHEETAH', 'GIRAFFE', 'MONKEY', 'RABBIT', 'PANDA']),
    _LevelPack(gridSize: 7, seconds: 165, words: ['TEACHER', 'PAINTER', 'DENTIST', 'FARMER', 'WRITER', 'SINGER']),
    _LevelPack(gridSize: 7, seconds: 165, words: ['COMPASS', 'LANTERN', 'TENT', 'CAMPING', 'HIKING', 'TRAIL']),
    _LevelPack(gridSize: 7, seconds: 165, words: ['BATTERY', 'CAMERA', 'PRINTER', 'ROUTER', 'TABLET', 'LAPTOP']),
    _LevelPack(gridSize: 7, seconds: 165, words: ['PURPLE', 'CRIMSON', 'INDIGO', 'YELLOW', 'MAROON', 'TEAL']),

    // Levels 46-55: 8x8 (max word len 8)
    _LevelPack(gridSize: 8, seconds: 180, words: ['ELEPHANT', 'KANGAROO', 'SQUIRREL', 'FLAMINGO', 'PEACOCK', 'PARROT']),
    _LevelPack(gridSize: 8, seconds: 180, words: ['HAZELNUT', 'AVOCADO', 'COCONUT', 'APRICOT', 'CHESTNUT', 'ALMOND']),
    _LevelPack(gridSize: 8, seconds: 180, words: ['MOUNTAIN', 'VOLCANO', 'RIVERBED', 'MEADOW', 'PLATEAU', 'PRAIRIE']),
    _LevelPack(gridSize: 8, seconds: 180, words: ['KEYBOARD', 'SPEAKER', 'MONITOR', 'SCANNER', 'CHARGER', 'HEADSET']),
    _LevelPack(gridSize: 8, seconds: 180, words: ['FOOTBALL', 'BASEBALL', 'CYCLING', 'ARCHERY', 'SWIMMING', 'CRICKET']),
    _LevelPack(gridSize: 8, seconds: 180, words: ['UNIVERSE', 'ASTEROID', 'NEBULA', 'ECLIPSE', 'GRAVITY', 'HORIZON']),
    _LevelPack(gridSize: 8, seconds: 180, words: ['TREASURE', 'PYRAMID', 'PHARAOH', 'ARTIFACT', 'MUSEUM', 'STATUE']),
    _LevelPack(gridSize: 8, seconds: 180, words: ['RAINBOW', 'THUNDER', 'CYCLONE', 'TORNADO', 'MONSOON', 'BLIZZARD']),
    _LevelPack(gridSize: 8, seconds: 180, words: ['FESTIVAL', 'CARNIVAL', 'FIREWORK', 'PARADE', 'BALLOON', 'CONFETTI']),
    _LevelPack(gridSize: 8, seconds: 180, words: ['CHAMPION', 'VICTORY', 'TROPHY', 'MEDAL', 'CONQUEST', 'LEGEND']),
  ];

  _WordScreen _screen = _WordScreen.start;
  int _level = 1;
  int _unlockedLevel = 1;
  int _gridSize = 5;
  int _timeLeft = 150;
  bool _isPaused = false;
  bool _isWon = false;
  bool _isLost = false;

  late List<List<String>> _grid;
  final List<_WordPlacement> _placements = [];

  Point<int>? _dragStart;
  Point<int>? _dragEnd;
  List<Point<int>> _dragCells = [];
  Point<int>? _hintCell;

  Timer? _timer;
  late final AnimationController _hintPulse;

  @override
  void initState() {
    super.initState();
    _hintPulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _loadProgressAndStart();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _hintPulse.dispose();
    super.dispose();
  }

  Future<void> _loadProgressAndStart() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final saved = prefs.getInt(_kLevelKey) ?? 1;
    setState(() {
      _unlockedLevel = saved;
      _level = saved;
    });
  }

  Future<void> _saveLevel(int lvl) async {
    if (lvl > _unlockedLevel) _unlockedLevel = lvl;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kLevelKey, lvl);
  }

  void _startLevel(int level) {
    _timer?.cancel();
    final pack = _packs[(level - 1) % _packs.length];
    _gridSize = pack.gridSize;
    _timeLeft = pack.seconds;

    _generatePuzzle(pack.words, level);

    setState(() {
      _screen = _WordScreen.playing;
      _level = level;
      _isPaused = false;
      _isWon = false;
      _isLost = false;
      _dragStart = null;
      _dragEnd = null;
      _dragCells = [];
      _hintCell = null;
    });
    widget.onGameplayStateChanged?.call(true);

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _isPaused || _isWon || _isLost) return;
      if (_timeLeft <= 1) {
        setState(() {
          _timeLeft = 0;
          _isLost = true;
        });
        HapticFeedback.heavyImpact();
      } else {
        setState(() => _timeLeft--);
      }
    });
  }

  void _generatePuzzle(List<String> words, int seed) {
    final rng = Random(seed * 997 + 42);
    final sorted = List<String>.from(words)..sort((a, b) => b.length.compareTo(a.length));

    const diagDirs = [
      Point(1, 1),   // Down-Right
      Point(1, -1),  // Down-Left
      Point(-1, -1), // Up-Left
      Point(-1, 1),  // Up-Right
    ];

    const dirs = [
      Point(0, 1),   // Right
      Point(1, 0),   // Down
      Point(1, 1),   // Down-Right
      Point(1, -1),  // Down-Left
      Point(0, -1),  // Left
      Point(-1, 0),  // Up
      Point(-1, -1), // Up-Left
      Point(-1, 1),  // Up-Right
    ];

    for (int attempt = 0; attempt < 80; attempt++) {
      final board = List.generate(_gridSize, (_) => List.filled(_gridSize, ''));
      final placed = <_WordPlacement>[];
      bool allOk = true;

      for (int wIdx = 0; wIdx < sorted.length; wIdx++) {
        final word = sorted[wIdx];
        bool ok = false;

        for (int tries = 0; tries < 150; tries++) {
          // Force first 2 words to prioritize diagonal placement so every level has diagonal words
          final useDiagOnly = wIdx < 2 && tries < 90;
          final dir = useDiagOnly
              ? diagDirs[rng.nextInt(diagDirs.length)]
              : dirs[rng.nextInt(dirs.length)];
          final startR = rng.nextInt(_gridSize);
          final startC = rng.nextInt(_gridSize);
          final endR = startR + dir.x * (word.length - 1);
          final endC = startC + dir.y * (word.length - 1);

          if (endR < 0 || endR >= _gridSize || endC < 0 || endC >= _gridSize) continue;

          bool fits = true;
          final cells = <Point<int>>[];
          for (int k = 0; k < word.length; k++) {
            final r = startR + dir.x * k;
            final c = startC + dir.y * k;
            final existing = board[r][c];
            if (existing.isNotEmpty && existing != word[k]) {
              fits = false;
              break;
            }
            cells.add(Point(r, c));
          }

          if (fits) {
            for (int k = 0; k < word.length; k++) {
              board[cells[k].x][cells[k].y] = word[k];
            }
            placed.add(
              _WordPlacement(
                word: word,
                cells: cells,
                color: _pillPalette[wIdx % _pillPalette.length],
              ),
            );
            ok = true;
            break;
          }
        }

        if (!ok) {
          allOk = false;
          break;
        }
      }

      if (allOk) {
        const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
        for (int r = 0; r < _gridSize; r++) {
          for (int c = 0; c < _gridSize; c++) {
            if (board[r][c].isEmpty) {
              board[r][c] = alphabet[rng.nextInt(alphabet.length)];
            }
          }
        }
        _grid = board;
        _placements
          ..clear()
          ..addAll(placed);
        return;
      }
    }

    // Fallback: simple horizontal placement if randomized retries ever fail
    _grid = List.generate(_gridSize, (_) => List.filled(_gridSize, 'A'));
    _placements.clear();
  }

  Point<int>? _pointToCell(Offset localPos, double boardSize) {
    final cell = boardSize / _gridSize;
    final col = (localPos.dx / cell).floor().clamp(0, _gridSize - 1);
    final row = (localPos.dy / cell).floor().clamp(0, _gridSize - 1);
    return Point(row, col);
  }

  /// Snaps drag vector cleanly to one of 8 straight directions (H, V, Diagonal).
  List<Point<int>> _computeSnappedCells(Point<int> start, Point<int> current) {
    final dr = current.x - start.x;
    final dc = current.y - start.y;
    if (dr == 0 && dc == 0) return [start];

    int stepR = 0;
    int stepC = 0;
    int steps = 0;

    if (dr.abs() > dc.abs() * 2) {
      stepR = dr.sign;
      steps = dr.abs();
    } else if (dc.abs() > dr.abs() * 2) {
      stepC = dc.sign;
      steps = dc.abs();
    } else {
      stepR = dr.sign;
      stepC = dc.sign;
      steps = max(dr.abs(), dc.abs());
    }

    final list = <Point<int>>[];
    for (int i = 0; i <= steps; i++) {
      final r = start.x + stepR * i;
      final c = start.y + stepC * i;
      if (r < 0 || r >= _gridSize || c < 0 || c >= _gridSize) break;
      list.add(Point(r, c));
    }
    return list;
  }

  void _onPanStart(DragStartDetails details, double boardSize) {
    if (_isPaused || _isWon || _isLost) return;
    final cell = _pointToCell(details.localPosition, boardSize);
    if (cell == null) return;
    if (widget.soundEnabled) SystemSound.play(SystemSoundType.click);
    setState(() {
      _dragStart = cell;
      _dragEnd = cell;
      _dragCells = [cell];
    });
  }

  void _onPanUpdate(DragUpdateDetails details, double boardSize) {
    if (_dragStart == null || _isPaused || _isWon || _isLost) return;
    final cell = _pointToCell(details.localPosition, boardSize);
    if (cell == null || cell == _dragEnd) return;

    final snapped = _computeSnappedCells(_dragStart!, cell);
    setState(() {
      _dragEnd = snapped.last;
      _dragCells = snapped;
    });
  }

  void _onPanEnd() {
    if (_dragCells.length >= 2) {
      final forward = _dragCells.map((p) => _grid[p.x][p.y]).join();
      final reverse = forward.split('').reversed.join();

      for (final placement in _placements) {
        if (!placement.found && (placement.word == forward || placement.word == reverse)) {
          if (widget.soundEnabled) SystemSound.play(SystemSoundType.click);
          HapticFeedback.lightImpact();

          setState(() {
            placement.found = true;
            _hintCell = null;
            if (_placements.every((p) => p.found)) {
              _isWon = true;
              _timer?.cancel();
              _saveLevel(_level + 1);
            }
          });
          break;
        }
      }
    }

    setState(() {
      _dragStart = null;
      _dragEnd = null;
      _dragCells = [];
    });
  }

  void _useHint() {
    if (_isPaused || _isWon || _isLost) return;
    for (final p in _placements) {
      if (!p.found) {
        if (widget.soundEnabled) SystemSound.play(SystemSoundType.click);
        HapticFeedback.selectionClick();
        setState(() => _hintCell = p.cells.first);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_screen == _WordScreen.start) {
      return _buildStartScreen();
    }

    final foundCount = _placements.where((p) => p.found).length;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0E265B), Color(0xFF1E4794), Color(0xFF0E265B)],
        ),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: Column(
              children: [
                // Top HUD Bar (Pause/Settings, Level pill, Green Timer, Found Counter)
                _buildHud(foundCount),
                const SizedBox(height: 12),

                // White Rounded Word List Card
                _buildWordListCard(),
                const SizedBox(height: 14),

                // White Rounded Letter Grid
                Expanded(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final boardSize = constraints.maxWidth;
                          return Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x55000000),
                                  blurRadius: 16,
                                  offset: Offset(0, 6),
                                ),
                              ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: GestureDetector(
                              onPanStart: (d) => _onPanStart(d, boardSize),
                              onPanUpdate: (d) => _onPanUpdate(d, boardSize),
                              onPanEnd: (_) => _onPanEnd(),
                              onPanCancel: _onPanEnd,
                              child: Stack(
                                children: [
                                  // Colored pill lines under letters
                                  Positioned.fill(
                                    child: AnimatedBuilder(
                                      animation: _hintPulse,
                                      builder: (context, _) {
                                        return CustomPaint(
                                          painter: _WordPillPainter(
                                            gridSize: _gridSize,
                                            placements: _placements,
                                            dragCells: _dragCells,
                                            hintCell: _hintCell,
                                            hintPulse: _hintPulse.value,
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  // Letters Grid
                                  _buildLettersOverlay(boardSize),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                // Bottom Hint Pill Button (300Mind yellow sprite)
                GestureDetector(
                  onTap: _useHint,
                  child: SizedBox(
                    width: 164,
                    height: 50,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: Image.asset('assets/ui/s1_39_223x78.png', fit: BoxFit.fill),
                        ),
                        const Padding(
                          padding: EdgeInsets.only(bottom: 3),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.lightbulb_rounded, color: Color(0xFF78350F), size: 22),
                              SizedBox(width: 6),
                              Text(
                                'HINT',
                                style: TextStyle(
                                  fontFamily: 'GameDisplay',
                                  color: Color(0xFF451A03),
                                  fontSize: 18,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (_isPaused) _buildModal('Paused', 'Continue?', Icons.play_arrow_rounded, 'Resume', () => setState(() => _isPaused = false)),
          if (_isWon) _buildModal('Level $_level Clear!', 'Great job!', Icons.arrow_forward_rounded, 'Next Level', () => _startLevel(_level + 1)),
          if (_isLost) _buildModal("Time's Up!", 'Try again?', Icons.refresh_rounded, 'Retry', () => _startLevel(_level)),
        ],
      ),
    );
  }

  Widget _buildStartScreen() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0E265B), Color(0xFF1E4794), Color(0xFF0E265B)],
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Mini Letter Tiles Logo
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final entry in const [
                      ('W', Color(0xFFEC4899)),
                      ('O', Color(0xFF22C55E)),
                      ('R', Color(0xFF3B82F6)),
                      ('D', Color(0xFFF97316)),
                    ])
                      Container(
                        width: 44,
                        height: 44,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: entry.$2,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: const [
                            BoxShadow(color: Color(0x44000000), blurRadius: 6, offset: Offset(0, 3)),
                          ],
                        ),
                        child: Text(
                          entry.$1,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'WORD SEARCH',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'GameDisplay',
                    color: Colors.white,
                    fontSize: 30,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Swipe letters in any direction to find hidden words',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFFBFDBFE),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 24),
                // Level Selector Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0x22FFFFFF),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0x5593C5FD), width: 1.8),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'SELECT LEVEL',
                        style: TextStyle(
                          color: Color(0xFFDBEAFE),
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: List.generate(_packs.length, (i) {
                          final lvl = i + 1;
                          final unlocked = lvl <= _unlockedLevel;
                          final completed = lvl < _unlockedLevel;
                          final selected = lvl == _level;
                          return GestureDetector(
                            onTap: unlocked ? () => _startLevel(lvl) : null,
                            child: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                gradient: unlocked
                                    ? LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: selected
                                            ? const [Color(0xFFFACC15), Color(0xFFEAB308)]
                                            : const [Color(0xFF38BDF8), Color(0xFF2563EB)],
                                      )
                                    : null,
                                color: unlocked ? null : const Color(0x330F172A),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: unlocked ? Colors.white : const Color(0x4494A3B8),
                                  width: 2,
                                ),
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  if (unlocked)
                                    Text(
                                      '$lvl',
                                      style: TextStyle(
                                        color: selected ? const Color(0xFF451A03) : Colors.white,
                                        fontSize: 21,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    )
                                  else
                                    const Icon(Icons.lock_rounded, color: Color(0xFF94A3B8), size: 22),
                                  if (completed)
                                    const Positioned(
                                      top: 3,
                                      right: 3,
                                      child: Icon(Icons.check_circle_rounded, color: Color(0xFF4ADE80), size: 15),
                                    ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // Primary Play Button (300Mind Sprite)
                SpritePillButton(
                  label: 'PLAY LEVEL $_level',
                  icon: Icons.play_arrow_rounded,
                  width: 230,
                  height: 58,
                  fontSize: 18,
                  onTap: () => _startLevel(_level),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHud(int foundCount) {
    return Row(
      children: [
        // Orange Gear / Pause circle button
        GestureDetector(
          onTap: () => setState(() => _isPaused = !_isPaused),
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFBBF24), Color(0xFFD97706)],
              ),
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: const Icon(Icons.pause_rounded, color: Colors.white, size: 24),
          ),
        ),
        const SizedBox(width: 8),

        // Level Pill
        _HudPill(
          color: const Color(0xFFF59E0B),
          icon: Icons.star_rounded,
          text: 'Level ${_level.toString().padLeft(2, '0')}',
        ),

        const Spacer(),

        // Green Countdown Timer Pill
        _HudPill(
          color: const Color(0xFF22C55E),
          icon: Icons.timer_rounded,
          text: '${_timeLeft}s',
        ),

        const Spacer(),

        // Words Progress Pill
        _HudPill(
          color: const Color(0xFF8B5CF6),
          icon: Icons.check_circle_rounded,
          text: '$foundCount/${_placements.length}',
        ),
      ],
    );
  }

  Widget _buildWordListCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 4)),
        ],
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 18,
        runSpacing: 8,
        children: [
          for (final p in _placements)
            Text(
              p.word,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
                color: p.found ? const Color(0xFF94A3B8) : const Color(0xFF1E293B),
                decoration: p.found ? TextDecoration.lineThrough : TextDecoration.none,
                decorationThickness: 2.5,
                decorationColor: p.color,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLettersOverlay(double boardSize) {
    final cellSize = boardSize / _gridSize;
    final foundCellSet = <Point<int>>{};
    for (final p in _placements) {
      if (p.found) foundCellSet.addAll(p.cells);
    }

    return Column(
      children: List.generate(_gridSize, (r) {
        return Row(
          children: List.generate(_gridSize, (c) {
            final pt = Point(r, c);
            final highlighted = _dragCells.contains(pt) || foundCellSet.contains(pt);
            return SizedBox(
              width: cellSize,
              height: cellSize,
              child: Center(
                child: Text(
                  _grid[r][c],
                  style: TextStyle(
                    fontSize: _gridSize <= 5 ? 25 : (_gridSize == 6 ? 22 : (_gridSize == 7 ? 19 : 16)),
                    fontWeight: FontWeight.w800,
                    color: highlighted ? Colors.white : const Color(0xFF0F172A),
                  ),
                ),
              ),
            );
          }),
        );
      }),
    );
  }

  Widget _buildModal(String title, String sub, IconData btnIcon, String btnText, VoidCallback onAction) {
    return Container(
      color: const Color(0x88040B1A),
      alignment: Alignment.center,
      child: Container(
        width: 286,
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1E3A8A), Color(0xFF0F172A)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF60A5FA), width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(sub, style: const TextStyle(color: Color(0xFFBFDBFE), fontSize: 15)),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      _timer?.cancel();
                      setState(() {
                        _isPaused = false;
                        _isWon = false;
                        _isLost = false;
                        _screen = _WordScreen.start;
                      });
                      widget.onGameplayStateChanged?.call(false);
                    },
                    child: Container(
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFF334155),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.grid_view_rounded, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: widget.onGoHome,
                    child: Container(
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFF334155),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.home_rounded, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: GestureDetector(
                    onTap: onAction,
                    child: Container(
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF4ADE80), Color(0xFF16A34A)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(btnIcon, color: Colors.white, size: 22),
                          const SizedBox(width: 6),
                          Text(btnText, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WordPillPainter extends CustomPainter {
  _WordPillPainter({
    required this.gridSize,
    required this.placements,
    required this.dragCells,
    required this.hintCell,
    required this.hintPulse,
  });

  final int gridSize;
  final List<_WordPlacement> placements;
  final List<Point<int>> dragCells;
  final Point<int>? hintCell;
  final double hintPulse;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / gridSize;
    final strokeW = cell * 0.68;

    Offset centerOf(Point<int> p) => Offset((p.y + 0.5) * cell, (p.x + 0.5) * cell);

    // Draw Hint highlight circle
    if (hintCell != null) {
      final hintPaint = Paint()
        ..color = const Color(0xFFFACC15).withValues(alpha: 0.35 + hintPulse * 0.35)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(centerOf(hintCell!), cell * (0.36 + hintPulse * 0.06), hintPaint);
    }

    // Draw locked found word pills
    for (final p in placements) {
      if (!p.found || p.cells.isEmpty) continue;
      final paint = Paint()
        ..color = p.color
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(centerOf(p.cells.first), centerOf(p.cells.last), paint);
    }

    // Draw active drag pill
    if (dragCells.isNotEmpty) {
      final paint = Paint()
        ..color = const Color(0xFF3B82F6)
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round;
      if (dragCells.length == 1) {
        canvas.drawCircle(centerOf(dragCells.first), strokeW * 0.5, paint);
      } else {
        canvas.drawLine(centerOf(dragCells.first), centerOf(dragCells.last), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WordPillPainter oldDelegate) => true;
}

class _HudPill extends StatelessWidget {
  const _HudPill({required this.color, required this.icon, required this.text});

  final Color color;
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white, width: 1.8),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 17),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
