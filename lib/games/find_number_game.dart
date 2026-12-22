import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum _FindScreen { title, difficulty, playing }
enum _Difficulty { easy, normal, hard }

/// A-to-Z faithful recreation of the Find Number game from the reference video:
/// 1) Title screen ("FIND THE NUMBER" + magnifying glass + square Play button)
/// 2) Difficulty screen ("DIFFICULTY" + EASY / NORMAL / HARD blue buttons)
/// 3) Graph-paper Gameplay (1→25 Easy, 1→50 Normal, 1→100 Hard) + Pause Game & Win popups.
class FindNumberGame extends StatefulWidget {
  const FindNumberGame({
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
  State<FindNumberGame> createState() => _FindNumberGameState();
}

class _NumberCell {
  _NumberCell({
    required this.value,
    required this.gridRow,
    required this.gridCol,
    required this.jitterX,
    required this.jitterY,
    required this.angle,
    required this.fontSize,
  });

  final int value;
  final int gridRow;
  final int gridCol;
  final double jitterX;
  final double jitterY;
  final double angle;
  final double fontSize;
  bool found = false;
}

class _FindNumberGameState extends State<FindNumberGame> with TickerProviderStateMixin {
  _FindScreen _screen = _FindScreen.title;
  _Difficulty _difficulty = _Difficulty.hard;

  static const int _cols = 10;
  static const int _rows = 10;
  static const int _totalNumbers = 100;

  final List<_NumberCell> _cells = [];
  int _target = 1;
  int _elapsedSeconds = 0;
  int? _bestSeconds;
  bool _isPaused = false;
  bool _isWon = false;
  bool _showHintRing = false;
  int? _wrongNumber;
  int? _justFoundNumber;
  bool _showStartPointer = true;

  Timer? _timer;
  late final AnimationController _pulseCtrl;
  late final AnimationController _targetBounceCtrl;
  late final AnimationController _shakeCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _targetBounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );

    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseCtrl.dispose();
    _targetBounceCtrl.dispose();
    _shakeCtrl.dispose();
    super.dispose();
  }

  String get _bestKey => 'find_number_best_${_difficulty.name}';

  Future<void> _loadBestTime() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _bestSeconds = prefs.getInt(_bestKey));
  }

  Future<void> _saveBestTime(int seconds) async {
    if (_bestSeconds != null && seconds >= _bestSeconds!) return;
    _bestSeconds = seconds;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_bestKey, seconds);
  }

  void _selectDifficulty(_Difficulty diff) {
    if (widget.soundEnabled) SystemSound.play(SystemSoundType.click);
    HapticFeedback.selectionClick();
    _difficulty = diff;
    _loadBestTime();
    _startNewGame();
  }

  void _startNewGame() {
    _timer?.cancel();
    final rng = Random();
    final nums = List<int>.generate(_totalNumbers, (i) => i + 1);

    // Same 1-100 across all modes; only randomness/scatter changes by difficulty
    if (_difficulty == _Difficulty.easy) {
      // Gentle local shuffle in groups of 5 (roughly top-to-bottom order)
      for (int start = 0; start < _totalNumbers; start += 5) {
        final end = min(start + 5, _totalNumbers);
        nums.sublist(start, end);
        for (int i = end - 1; i > start; i--) {
          final j = start + rng.nextInt(i - start + 1);
          final tmp = nums[i];
          nums[i] = nums[j];
          nums[j] = tmp;
        }
      }
    } else if (_difficulty == _Difficulty.normal) {
      // Medium band shuffle (groups of 25)
      for (int start = 0; start < _totalNumbers; start += 25) {
        final end = min(start + 25, _totalNumbers);
        for (int i = end - 1; i > start; i--) {
          final j = start + rng.nextInt(i - start + 1);
          final tmp = nums[i];
          nums[i] = nums[j];
          nums[j] = tmp;
        }
      }
    } else {
      // Full random scatter across all 100 cells
      nums.shuffle(rng);
    }

    final jitterAmp = _difficulty == _Difficulty.easy
        ? 0.10
        : _difficulty == _Difficulty.normal
            ? 0.22
            : 0.30;
    final tiltAmp = _difficulty == _Difficulty.easy
        ? 0.0
        : _difficulty == _Difficulty.normal
            ? 0.12
            : 0.28;

    _cells.clear();
    for (int i = 0; i < _totalNumbers; i++) {
      final row = i ~/ _cols;
      final col = i % _cols;
      _cells.add(
        _NumberCell(
          value: nums[i],
          gridRow: row,
          gridCol: col,
          jitterX: (rng.nextDouble() - 0.5) * jitterAmp,
          jitterY: (rng.nextDouble() - 0.5) * jitterAmp,
          angle: (rng.nextDouble() - 0.5) * 2 * tiltAmp,
          fontSize: 16.0 + rng.nextDouble() * 3.5,
        ),
      );
    }

    setState(() {
      _screen = _FindScreen.playing;
      _target = 1;
      _elapsedSeconds = 0;
      _isPaused = false;
      _isWon = false;
      _showHintRing = false;
      _wrongNumber = null;
      _justFoundNumber = null;
      _showStartPointer = true;
    });
    widget.onGameplayStateChanged?.call(true);

    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _isPaused || _isWon || _screen != _FindScreen.playing) return;
      setState(() => _elapsedSeconds++);
    });
  }

  void _onCellTap(_NumberCell cell) {
    if (_isPaused || _isWon || cell.found) return;

    if (cell.value == _target) {
      if (widget.soundEnabled) SystemSound.play(SystemSoundType.click);
      HapticFeedback.lightImpact();

      setState(() {
        cell.found = true;
        _justFoundNumber = cell.value;
        _showHintRing = false;
        _showStartPointer = false;
        _wrongNumber = null;

        if (_target >= _totalNumbers) {
          _isWon = true;
          _timer?.cancel();
          _saveBestTime(_elapsedSeconds);
        } else {
          _target++;
        }
      });

      _targetBounceCtrl.forward(from: 0.0);
    } else {
      HapticFeedback.mediumImpact();
      setState(() => _wrongNumber = cell.value);
      _shakeCtrl.forward(from: 0.0).then((_) {
        if (mounted && _wrongNumber == cell.value) {
          setState(() => _wrongNumber = null);
        }
      });
    }
  }

  void _triggerHint() {
    if (_isPaused || _isWon) return;
    if (widget.soundEnabled) SystemSound.play(SystemSoundType.click);
    HapticFeedback.selectionClick();
    setState(() => _showHintRing = true);
  }

  void _togglePause() {
    if (_isWon) return;
    if (widget.soundEnabled) SystemSound.play(SystemSoundType.click);
    setState(() => _isPaused = !_isPaused);
  }

  String _formatTime(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFFAFDFE),
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: _GraphPaperPainter()),
          ),

          if (_screen == _FindScreen.title) _buildTitleScreen(),
          if (_screen == _FindScreen.difficulty) _buildDifficultyScreen(),
          if (_screen == _FindScreen.playing) _buildGameScreen(),
        ],
      ),
    );
  }

  /// Screen 1: "FIND THE NUMBER" + Magnifying Glass + Square Play Button
  Widget _buildTitleScreen() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              // Magnifying glass behind title (exact video screenshot!)
              Transform.rotate(
                angle: -0.25,
                child: const Icon(
                  Icons.search_rounded,
                  size: 130,
                  color: Color(0xFF64B5E5),
                ),
              ),
              // Bold outlined "FIND THE NUMBER" text
              Stack(
                children: [
                  Text(
                    'FIND THE NUMBER',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'GameDisplay',
                      fontSize: 33,
                      letterSpacing: 0.8,
                      foreground: Paint()
                        ..style = PaintingStyle.stroke
                        ..strokeWidth = 6
                        ..color = const Color(0xFF1F5D8C),
                    ),
                  ),
                  const Text(
                    'FIND THE NUMBER',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'GameDisplay',
                      fontSize: 33,
                      letterSpacing: 0.8,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 54),
          // White-filled blue-bordered square Play button
          AnimatedBuilder(
            animation: _pulseCtrl,
            builder: (context, child) {
              final scale = 1.0 + _pulseCtrl.value * 0.05;
              return Transform.scale(scale: scale, child: child);
            },
            child: _PauseSquareBtn(
              icon: Icons.play_arrow_rounded,
              size: 92,
              iconSize: 60,
              onTap: () {
                if (widget.soundEnabled) SystemSound.play(SystemSoundType.click);
                HapticFeedback.lightImpact();
                setState(() => _screen = _FindScreen.difficulty);
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Screen 2: "DIFFICULTY" + EASY / NORMAL / HARD blue buttons
  Widget _buildDifficultyScreen() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'DIFFICULTY',
            style: TextStyle(
              color: Color(0xFF2B6CB0),
              fontSize: 34,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 36),
          _DifficultyButton(
            label: 'EASY',
            tilt: -0.02,
            onTap: () => _selectDifficulty(_Difficulty.easy),
          ),
          const SizedBox(height: 22),
          _DifficultyButton(
            label: 'NORMAL',
            tilt: 0.015,
            onTap: () => _selectDifficulty(_Difficulty.normal),
          ),
          const SizedBox(height: 22),
          _DifficultyButton(
            label: 'HARD',
            tilt: -0.015,
            onTap: () => _selectDifficulty(_Difficulty.hard),
          ),
        ],
      ),
    );
  }

  /// Screen 3: Gameplay Board + Pause + Win
  Widget _buildGameScreen() {
    return Stack(
      children: [
        Column(
          children: [
            _buildHudBar(),
            Container(height: 2, color: const Color(0xFF69B4E4)),
            Expanded(
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 160),
                opacity: _isPaused ? 0.0 : 1.0,
                child: IgnorePointer(
                  ignoring: _isPaused || _isWon,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final cellW = constraints.maxWidth / _cols;
                      final cellH = constraints.maxHeight / _rows;

                      return Stack(
                        children: [
                          for (final cell in _cells) _buildNumberItem(cell, cellW, cellH),
                          if (_showStartPointer) _buildStartPointerHint(cellW, cellH),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_isPaused) _buildPauseOverlay(),
        if (_isWon) _buildWinOverlay(),
      ],
    );
  }

  Widget _buildHudBar() {
    return Container(
      height: 58,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      color: const Color(0xE8FFFFFF),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(
              _formatTime(_elapsedSeconds),
              style: const TextStyle(
                color: Color(0xFF475569),
                fontSize: 18,
                fontWeight: FontWeight.w500,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: AnimatedBuilder(
                animation: _targetBounceCtrl,
                builder: (context, child) {
                  final scale = 1.0 + sin(_targetBounceCtrl.value * pi) * 0.24;
                  return Transform.scale(scale: scale, child: child);
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.ads_click_rounded, color: Color(0xFF3A7EA8), size: 24),
                    const SizedBox(width: 6),
                    Text(
                      '$_target',
                      style: const TextStyle(
                        color: Color(0xFF2B6CB0),
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        height: 1.0,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _HudSquareButton(icon: Icons.lightbulb_rounded, onTap: _triggerHint),
              const SizedBox(width: 8),
              _HudSquareButton(icon: Icons.menu_rounded, onTap: _togglePause),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNumberItem(_NumberCell cell, double cellW, double cellH) {
    final cx = (cell.gridCol + 0.5 + cell.jitterX) * cellW;
    final cy = (cell.gridRow + 0.5 + cell.jitterY) * cellH;
    final isWrong = _wrongNumber == cell.value;
    final isHinted = _showHintRing && cell.value == _target;
    final isJustFound = _justFoundNumber == cell.value;

    final boxW = cellW * 1.05;
    final boxH = cellH * 0.92;

    return Positioned(
      left: cx - boxW / 2,
      top: cy - boxH / 2,
      width: boxW,
      height: boxH,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _onCellTap(cell),
        child: AnimatedBuilder(
          animation: Listenable.merge([_pulseCtrl, _shakeCtrl]),
          builder: (context, child) {
            double dx = 0;
            if (isWrong) {
              dx = sin(_shakeCtrl.value * pi * 5) * 6 * (1 - _shakeCtrl.value);
            }
            double scale = 1.0;
            if (isHinted) {
              scale = 1.0 + _pulseCtrl.value * 0.22;
            } else if (isJustFound) {
              scale = 1.0 + (1 - _targetBounceCtrl.value) * 0.14;
            }
            return Transform.translate(
              offset: Offset(dx, 0),
              child: Transform.scale(scale: scale, child: child),
            );
          },
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (isHinted)
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0x3338BDF8),
                    border: Border.all(color: const Color(0xFF0284C7), width: 2.2),
                  ),
                ),
              if (cell.found)
                Container(
                  width: 30,
                  height: 34,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFF2563EB), width: 2.0),
                    color: const Color(0x142563EB),
                  ),
                ),
              Transform.rotate(
                angle: cell.angle,
                child: Text(
                  '${cell.value}',
                  style: TextStyle(
                    fontFamily: 'AristonComic',
                    fontSize: cell.fontSize + 2.0,
                    fontWeight: FontWeight.w400,
                    color: isWrong
                        ? const Color(0xFFDC2626)
                        : cell.found
                            ? const Color(0xFF1D4ED8)
                            : const Color(0xFF1E293B),
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStartPointerHint(double cellW, double cellH) {
    final first = _cells.firstWhere((c) => c.value == 1);
    final cx = (first.gridCol + 0.5 + first.jitterX) * cellW;
    final cy = (first.gridRow + 0.5 + first.jitterY) * cellH;

    return Positioned(
      left: cx - 10,
      top: cy + 8,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _pulseCtrl,
          builder: (context, child) => Transform.translate(offset: Offset(0, _pulseCtrl.value * 7), child: child),
          child: const Icon(Icons.touch_app_rounded, color: Color(0xFF2B6CB0), size: 32),
        ),
      ),
    );
  }

  Widget _buildPauseOverlay() {
    return Center(
      child: Container(
        width: 286,
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
        decoration: BoxDecoration(
          color: const Color(0xFF93CCF0),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF2C82B9), width: 2.5),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 6))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Pause Game',
              style: TextStyle(color: Color(0xFF0F2F4C), fontSize: 28, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _PauseSquareBtn(icon: Icons.home_outlined, size: 62, iconSize: 34, onTap: widget.onGoHome),
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _PauseSquareBtn(icon: Icons.play_arrow_rounded, size: 86, iconSize: 54, onTap: _togglePause),
                ),
                _PauseSquareBtn(
                  icon: widget.soundEnabled ? Icons.volume_up_outlined : Icons.volume_off_outlined,
                  size: 62,
                  iconSize: 34,
                  onTap: widget.onToggleSound,
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: _startNewGame,
              icon: const Icon(Icons.refresh_rounded, color: Color(0xFF0F2F4C), size: 20),
              label: const Text('Restart', style: TextStyle(color: Color(0xFF0F2F4C), fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWinOverlay() {
    return Container(
      color: const Color(0x660F172A),
      alignment: Alignment.center,
      child: Container(
        width: 294,
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
        decoration: BoxDecoration(
          color: const Color(0xFF93CCF0),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF2C82B9), width: 2.8),
          boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 20, offset: Offset(0, 8))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events_rounded, color: Color(0xFFF59E0B), size: 52),
            const SizedBox(height: 8),
            Text(
              'All $_totalNumbers Found!',
              style: const TextStyle(color: Color(0xFF0F2F4C), fontSize: 22, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
            Text(
              'Time: ${_formatTime(_elapsedSeconds)}',
              style: const TextStyle(color: Color(0xFF0F2F4C), fontSize: 20, fontWeight: FontWeight.w700),
            ),
            if (_bestSeconds != null) ...[
              const SizedBox(height: 4),
              Text(
                'Best: ${_formatTime(_bestSeconds!)}',
                style: const TextStyle(color: Color(0xFF1D4ED8), fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _PauseSquareBtn(icon: Icons.home_outlined, size: 62, iconSize: 32, onTap: widget.onGoHome),
                _PauseSquareBtn(icon: Icons.refresh_rounded, size: 74, iconSize: 40, onTap: _startNewGame),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DifficultyButton extends StatelessWidget {
  const _DifficultyButton({required this.label, required this.tilt, required this.onTap});

  final String label;
  final double tilt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Transform.rotate(
        angle: tilt,
        child: Container(
          width: 210,
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF39A2DB), Color(0xFF237FB8)],
            ),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: const Color(0xFF185B87), width: 2),
            boxShadow: const [
              BoxShadow(color: Color(0x33000000), offset: Offset(0, 4), blurRadius: 6),
            ],
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}

class _GraphPaperPainter extends CustomPainter {
  const _GraphPaperPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE1EEF7)
      ..strokeWidth = 1.0;

    const step = 22.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HudSquareButton extends StatelessWidget {
  const _HudSquareButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFA6D8F7), Color(0xFF75BCE9)],
          ),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFF3E8DC1), width: 1.5),
          boxShadow: const [BoxShadow(color: Color(0xFF3E8DC1), offset: Offset(0, 2), blurRadius: 0)],
        ),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    );
  }
}

class _PauseSquareBtn extends StatelessWidget {
  const _PauseSquareBtn({
    required this.icon,
    required this.size,
    required this.iconSize,
    required this.onTap,
  });

  final IconData icon;
  final double size;
  final double iconSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFFFFF), Color(0xFFDCEEFB)],
          ),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFF2C82B9), width: 2.2),
          boxShadow: const [BoxShadow(color: Color(0xFF2C82B9), offset: Offset(0, 3), blurRadius: 0)],
        ),
        child: Icon(icon, color: const Color(0xFF2C82B9), size: iconSize),
      ),
    );
  }
}
