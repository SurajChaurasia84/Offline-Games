import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum _DogeScreen { start, playing }

class _DogeEntity {
  _DogeEntity({required this.pos});
  Offset pos;
  Offset vel = Offset.zero;
  final double radius = 22;
  bool stung = false;
}

class _BeeEntity {
  _BeeEntity({required this.pos, required this.vel, required this.targetDogeIdx});
  Offset pos;
  Offset vel;
  int targetDogeIdx;
  double wingPhase = 0;
}

class _LevelSpec {
  const _LevelSpec({
    required this.level,
    required this.hivesNormalized,
    required this.dogesNormalized,
    required this.platformsNormalized,
    required this.hasHazardBottom,
    required this.beeCount,
    required this.maxInkLength,
    required this.tipArcNormalized,
  });

  final int level;
  final List<Offset> hivesNormalized;
  final List<Offset> dogesNormalized;
  final List<Rect> platformsNormalized; // brick + grass platforms
  final bool hasHazardBottom;
  final int beeCount;
  final double maxInkLength;
  final List<Offset> tipArcNormalized;
}

/// Faithful recreation of Save the Doge from the reference video (04:15–04:35):
/// - Graph paper + brick & grass platforms + purple hazard void
/// - Ink meter with 3-star thresholds + Tips dotted guide
/// - Draw continuous black shield line -> 6s Bee Swarm attack with line-segment bounce physics
/// - Exact Completed! popup with Doge + 3 stars + red ribbon + Next Level.
class SaveTheDogeGame extends StatefulWidget {
  const SaveTheDogeGame({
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
  State<SaveTheDogeGame> createState() => _SaveTheDogeGameState();
}

class _SaveTheDogeGameState extends State<SaveTheDogeGame> with SingleTickerProviderStateMixin {
  static const String _kLevelKey = 'save_doge_level';
  static const int _kSurviveSeconds = 6;
  static const double _kLineRadius = 4.0;

  static final List<_LevelSpec> _levels = [
    // Level 1: Flat ground, 1 Doge, 1 Hive (04:15)
    _LevelSpec(
      level: 1,
      hivesNormalized: [const Offset(0.50, 0.24)],
      dogesNormalized: [const Offset(0.50, 0.78)],
      platformsNormalized: [const Rect.fromLTRB(0.0, 0.83, 1.0, 1.0)],
      hasHazardBottom: false,
      beeCount: 10,
      maxInkLength: 480,
      tipArcNormalized: [
        const Offset(0.32, 0.83),
        const Offset(0.32, 0.68),
        const Offset(0.50, 0.64),
        const Offset(0.68, 0.68),
        const Offset(0.68, 0.83),
      ],
    ),
    // Level 2: V-Pit / Valley, 2 Doges, 2 Hives (04:25)
    _LevelSpec(
      level: 2,
      hivesNormalized: [const Offset(0.28, 0.22), const Offset(0.72, 0.22)],
      dogesNormalized: [const Offset(0.42, 0.66), const Offset(0.58, 0.66)],
      platformsNormalized: [
        const Rect.fromLTRB(0.0, 0.72, 0.36, 1.0),
        const Rect.fromLTRB(0.64, 0.72, 1.0, 1.0),
        const Rect.fromLTRB(0.32, 0.84, 0.68, 1.0),
      ],
      hasHazardBottom: false,
      beeCount: 14,
      maxInkLength: 560,
      tipArcNormalized: [
        const Offset(0.24, 0.68),
        const Offset(0.34, 0.52),
        const Offset(0.66, 0.52),
        const Offset(0.76, 0.68),
      ],
    ),
    // Level 3: Floating brick platform over purple hazard void, 2 Doges, 1 Hive (04:30)
    _LevelSpec(
      level: 3,
      hivesNormalized: [const Offset(0.24, 0.28)],
      dogesNormalized: [const Offset(0.45, 0.61), const Offset(0.61, 0.61)],
      platformsNormalized: [const Rect.fromLTRB(0.28, 0.66, 0.76, 0.80)],
      hasHazardBottom: true,
      beeCount: 14,
      maxInkLength: 560,
      tipArcNormalized: [
        const Offset(0.30, 0.66),
        const Offset(0.30, 0.48),
        const Offset(0.74, 0.48),
        const Offset(0.74, 0.66),
      ],
    ),
    // Level 4: Center hive above twin ledges
    _LevelSpec(
      level: 4,
      hivesNormalized: [const Offset(0.50, 0.18)],
      dogesNormalized: [const Offset(0.25, 0.68), const Offset(0.75, 0.68)],
      platformsNormalized: [
        const Rect.fromLTRB(0.08, 0.73, 0.42, 0.86),
        const Rect.fromLTRB(0.58, 0.73, 0.92, 0.86),
      ],
      hasHazardBottom: true,
      beeCount: 16,
      maxInkLength: 620,
      tipArcNormalized: [
        const Offset(0.14, 0.73),
        const Offset(0.25, 0.55),
        const Offset(0.38, 0.73),
      ],
    ),
    // Level 5: Two flanking hives + narrow bridge
    _LevelSpec(
      level: 5,
      hivesNormalized: [const Offset(0.18, 0.25), const Offset(0.82, 0.25)],
      dogesNormalized: [const Offset(0.50, 0.62)],
      platformsNormalized: [const Rect.fromLTRB(0.34, 0.67, 0.66, 0.80)],
      hasHazardBottom: true,
      beeCount: 18,
      maxInkLength: 520,
      tipArcNormalized: [
        const Offset(0.35, 0.67),
        const Offset(0.35, 0.48),
        const Offset(0.65, 0.48),
        const Offset(0.65, 0.67),
      ],
    ),
  ];

  _DogeScreen _screen = _DogeScreen.start;
  int _level = 1;
  int _unlockedLevel = 1;
  Size _boardSize = Size.zero;

  final List<Offset> _inkPoints = [];
  double _inkUsed = 0;
  bool _isDrawing = false;
  bool _attackStarted = false;
  bool _isWon = false;
  bool _isFailed = false;
  bool _showTip = false;
  int _countdown = _kSurviveSeconds;
  int _starsEarned = 3;

  final List<_DogeEntity> _doges = [];
  final List<_BeeEntity> _bees = [];
  final List<Rect> _platforms = [];
  final List<Offset> _hives = [];

  late final AnimationController _ticker;
  Timer? _countdownTimer;
  double _lastTickSec = 0;
  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    _ticker = AnimationController(vsync: this, duration: const Duration(seconds: 1000))
      ..addListener(_onPhysicsTick);
    _loadLevel();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _ticker.dispose();
    super.dispose();
  }

  _LevelSpec get _spec => _levels[(_level - 1) % _levels.length];

  Future<void> _loadLevel() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final saved = prefs.getInt(_kLevelKey) ?? 1;
    _unlockedLevel = saved;
    _level = saved;
    _resetLevel();
  }

  Future<void> _saveLevel(int lvl) async {
    if (lvl > _unlockedLevel) _unlockedLevel = lvl;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kLevelKey, lvl);
  }

  void _startPlayingLevel(int lvl) {
    _level = lvl;
    _screen = _DogeScreen.playing;
    _boardSize = Size.zero;
    widget.onGameplayStateChanged?.call(true);
    _resetLevel();
  }

  void _resetLevel() {
    _countdownTimer?.cancel();
    _ticker.stop();

    setState(() {
      _inkPoints.clear();
      _inkUsed = 0;
      _isDrawing = false;
      _attackStarted = false;
      _isWon = false;
      _isFailed = false;
      _showTip = false;
      _countdown = _kSurviveSeconds;
      _starsEarned = 3;
      _bees.clear();
      _rebuildEntities();
    });
  }

  void _rebuildEntities() {
    if (_boardSize == Size.zero) return;
    final w = _boardSize.width;
    final h = _boardSize.height;
    final s = _spec;

    _platforms
      ..clear()
      ..addAll(s.platformsNormalized.map((r) => Rect.fromLTRB(r.left * w, r.top * h, r.right * w, r.bottom * h)));

    _hives
      ..clear()
      ..addAll(s.hivesNormalized.map((o) => Offset(o.dx * w, o.dy * h)));

    _doges
      ..clear()
      ..addAll(s.dogesNormalized.map((o) => _DogeEntity(pos: Offset(o.dx * w, o.dy * h))));
  }

  void _onPanStart(DragStartDetails details) {
    if (_attackStarted || _isWon || _isFailed) return;
    final p = details.localPosition;
    if (!_isPointValidForInk(p)) return;

    setState(() {
      _isDrawing = true;
      _showTip = false;
      _inkPoints
        ..clear()
        ..add(p);
      _inkUsed = 0;
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (!_isDrawing || _attackStarted) return;
    if (_inkUsed >= _spec.maxInkLength) return;

    final p = details.localPosition;
    if (p.dx < 4 || p.dx > _boardSize.width - 4 || p.dy < 4 || p.dy > _boardSize.height - 4) return;
    if (!_isPointValidForInk(p)) return;

    final last = _inkPoints.last;
    final dist = (p - last).distance;
    if (dist < 4.5) return;

    setState(() {
      _inkPoints.add(p);
      _inkUsed += dist;
    });
  }

  void _onPanEnd() {
    if (!_isDrawing) return;
    _isDrawing = false;
    if (_inkPoints.length < 2) {
      setState(() {
        _inkPoints.clear();
        _inkUsed = 0;
      });
      return;
    }
    _startBeeAttack();
  }

  bool _isPointValidForInk(Offset p) {
    for (final d in _doges) {
      if ((p - d.pos).distance < d.radius + 4) return false;
    }
    for (final h in _hives) {
      if ((p - h).distance < 26) return false;
    }
    return true;
  }

  void _startBeeAttack() {
    if (widget.soundEnabled) SystemSound.play(SystemSoundType.click);
    HapticFeedback.lightImpact();

    final ratio = _inkUsed / _spec.maxInkLength;
    _starsEarned = ratio < 0.45 ? 3 : (ratio < 0.78 ? 2 : 1);

    _bees.clear();
    for (int i = 0; i < _spec.beeCount; i++) {
      final hive = _hives[i % _hives.length];
      final angle = _rng.nextDouble() * pi * 2;
      _bees.add(
        _BeeEntity(
          pos: hive + Offset(cos(angle) * 14, sin(angle) * 14),
          vel: Offset(cos(angle) * 110, sin(angle) * 110),
          targetDogeIdx: i % _doges.length,
        ),
      );
    }

    setState(() {
      _attackStarted = true;
      _countdown = _kSurviveSeconds;
    });

    _lastTickSec = 0;
    _ticker.repeat();

    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_attackStarted || _isWon || _isFailed) return;
      if (_countdown <= 1) {
        _onWin();
      } else {
        setState(() => _countdown--);
      }
    });
  }

  void _onPhysicsTick() {
    if (!_attackStarted || _isWon || _isFailed || _boardSize == Size.zero) return;

    final nowSec = _ticker.lastElapsedDuration?.inMicroseconds != null
        ? _ticker.lastElapsedDuration!.inMicroseconds / 1e6
        : 0.0;
    double dt = nowSec - _lastTickSec;
    if (dt <= 0 || dt > 0.05) dt = 0.016;
    _lastTickSec = nowSec;

    // 1. Update Doge gravity & platform landing
    for (final doge in _doges) {
      doge.vel = Offset(doge.vel.dx, doge.vel.dy + 420 * dt);
      doge.pos += doge.vel * dt;

      for (final plat in _platforms) {
        if (doge.pos.dx >= plat.left - 6 &&
            doge.pos.dx <= plat.right + 6 &&
            doge.pos.dy + doge.radius >= plat.top &&
            doge.pos.dy - doge.radius < plat.top + 24 &&
            doge.vel.dy >= 0) {
          doge.pos = Offset(doge.pos.dx, plat.top - doge.radius);
          doge.vel = Offset(doge.vel.dx * 0.85, 0);
        }
      }

      if (_spec.hasHazardBottom && doge.pos.dy + doge.radius >= _boardSize.height - 46) {
        doge.stung = true;
        _onFail();
        return;
      }
    }

    // 2. Update Bees (seek Doges, bounce off ink segments & platforms)
    const beeSpeed = 230.0;
    const beeRadius = 9.0;

    for (final bee in _bees) {
      bee.wingPhase += dt * 32;
      final target = _doges[bee.targetDogeIdx].pos;
      final toTarget = target - bee.pos;
      final dist = toTarget.distance;
      if (dist > 1) {
        final desired = (toTarget / dist) * beeSpeed;
        // Steering + slight buzz jitter
        final jitter = Offset((_rng.nextDouble() - 0.5) * 45, (_rng.nextDouble() - 0.5) * 45);
        bee.vel = Offset.lerp(bee.vel, desired + jitter, dt * 3.8)!;
      }

      bee.pos += bee.vel * dt;

      // Screen bounds bounce
      if (bee.pos.dx < beeRadius) {
        bee.pos = Offset(beeRadius, bee.pos.dy);
        bee.vel = Offset(bee.vel.dx.abs(), bee.vel.dy);
      } else if (bee.pos.dx > _boardSize.width - beeRadius) {
        bee.pos = Offset(_boardSize.width - beeRadius, bee.pos.dy);
        bee.vel = Offset(-bee.vel.dx.abs(), bee.vel.dy);
      }
      if (bee.pos.dy < beeRadius) {
        bee.pos = Offset(bee.pos.dx, beeRadius);
        bee.vel = Offset(bee.vel.dx, bee.vel.dy.abs());
      } else if (bee.pos.dy > _boardSize.height - beeRadius) {
        bee.pos = Offset(bee.pos.dx, _boardSize.height - beeRadius);
        bee.vel = Offset(bee.vel.dx, -bee.vel.dy.abs());
      }

      // Platform bounce
      for (final plat in _platforms) {
        if (plat.inflate(beeRadius).contains(bee.pos)) {
          bee.vel = Offset(bee.vel.dx, -bee.vel.dy.abs() * 0.9);
          bee.pos = Offset(bee.pos.dx, plat.top - beeRadius - 1);
        }
      }

      // Drawn ink line segments collision + reflection
      for (int i = 0; i < _inkPoints.length - 1; i++) {
        final a = _inkPoints[i];
        final b = _inkPoints[i + 1];
        final closest = _closestPointOnSegment(bee.pos, a, b);
        final diff = bee.pos - closest;
        final d = diff.distance;
        const minDist = beeRadius + _kLineRadius;

        if (d < minDist && d > 0.0001) {
          final normal = diff / d;
          bee.pos = closest + normal * (minDist + 0.6);
          final dot = bee.vel.dx * normal.dx + bee.vel.dy * normal.dy;
          if (dot < 0) {
            bee.vel = (bee.vel - normal * (2.0 * dot)) * 0.85;
          }
        }
      }

      // Check sting on any Doge
      for (final doge in _doges) {
        if ((bee.pos - doge.pos).distance < doge.radius + beeRadius - 3) {
          doge.stung = true;
          _onFail();
          return;
        }
      }
    }

    if (mounted) setState(() {});
  }

  Offset _closestPointOnSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final lenSq = ab.dx * ab.dx + ab.dy * ab.dy;
    if (lenSq < 0.0001) return a;
    final t = ((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / lenSq;
    return a + ab * t.clamp(0.0, 1.0);
  }

  void _onWin() {
    _countdownTimer?.cancel();
    _ticker.stop();
    if (widget.soundEnabled) SystemSound.play(SystemSoundType.click);
    HapticFeedback.lightImpact();
    _saveLevel(_level + 1);
    setState(() {
      _countdown = 0;
      _isWon = true;
    });
  }

  void _onFail() {
    _countdownTimer?.cancel();
    _ticker.stop();
    HapticFeedback.heavyImpact();
    setState(() => _isFailed = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_screen == _DogeScreen.start) {
      return _buildStartScreen();
    }

    final inkRemainingFrac = (1.0 - (_inkUsed / _spec.maxInkLength)).clamp(0.0, 1.0);

    return ColoredBox(
      color: const Color(0xFFFAFDFE),
      child: Stack(
        children: [
          // Graph-paper background
          const Positioned.fill(
            child: CustomPaint(painter: _DogeGraphPainter()),
          ),

          Column(
            children: [
              // Top HUD matching 04:15 / 04:25 / 04:30
              _buildHud(inkRemainingFrac),

              // Main Interactive Physics Board
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final newSize = Size(constraints.maxWidth, constraints.maxHeight);
                    if (_boardSize != newSize) {
                      _boardSize = newSize;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted && !_attackStarted && _doges.isEmpty) {
                          setState(_rebuildEntities);
                        }
                      });
                    }

                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanStart: _onPanStart,
                      onPanUpdate: _onPanUpdate,
                      onPanEnd: (_) => _onPanEnd(),
                      child: Stack(
                        children: [
                          CustomPaint(
                            size: newSize,
                            painter: _DogeWorldPainter(
                              platforms: _platforms,
                              hasHazardBottom: _spec.hasHazardBottom,
                              hives: _hives,
                              doges: _doges,
                              bees: _bees,
                              inkPoints: _inkPoints,
                              tipPoints: _showTip
                                  ? _spec.tipArcNormalized
                                      .map((o) => Offset(o.dx * newSize.width, o.dy * newSize.height))
                                      .toList()
                                  : null,
                            ),
                          ),

                          // Countdown Stopwatch Badge on top-right (04:15 / 04:25)
                          if (_attackStarted && !_isWon && !_isFailed)
                            Positioned(
                              top: 10,
                              right: 14,
                              child: Container(
                                width: 52,
                                height: 52,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                  border: Border.all(color: const Color(0xFF334155), width: 2.5),
                                  boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 3))],
                                ),
                                child: Text(
                                  '$_countdown',
                                  style: const TextStyle(
                                    color: Color(0xFF1E293B),
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),

                          // "Tips" pill on top-left when drawing (04:25 / 04:30)
                          if (!_attackStarted && !_isWon && !_isFailed)
                            Positioned(
                              top: 10,
                              left: 14,
                              child: GestureDetector(
                                onTap: () => setState(() => _showTip = !_showTip),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFF7DD3FC), Color(0xFF38BDF8)],
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: const Color(0xFF0284C7), width: 1.8),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.lightbulb_rounded, color: Color(0xFFFDE047), size: 18),
                                      SizedBox(width: 4),
                                      Text(
                                        'Tips',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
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
                  },
                ),
              ),
            ],
          ),

          if (_isWon) _buildCompletedOverlay(),
          if (_isFailed) _buildFailedOverlay(),
        ],
      ),
    );
  }

  Widget _buildStartScreen() {
    return ColoredBox(
      color: const Color(0xFFFAFDFE),
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: _DogeGraphPainter()),
          ),
          SafeArea(
            top: false,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Cute Doge Preview Badge
                    SizedBox(
                      width: 110,
                      height: 110,
                      child: CustomPaint(
                        painter: _DogeWorldPainter(
                          platforms: const [],
                          hasHazardBottom: false,
                          hives: const [],
                          doges: [_DogeEntity(pos: const Offset(55, 62))],
                          bees: [
                            _BeeEntity(pos: const Offset(20, 26), vel: Offset.zero, targetDogeIdx: 0),
                            _BeeEntity(pos: const Offset(92, 24), vel: Offset.zero, targetDogeIdx: 0),
                          ],
                          inkPoints: const [],
                          tipPoints: null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'SAVE THE DOGE',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF1E293B),
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Draw a shield to protect Doge from the bees!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Level Selector Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: const Color(0xFFE2E8F0), width: 2),
                        boxShadow: const [
                          BoxShadow(color: Color(0x18000000), blurRadius: 14, offset: Offset(0, 6)),
                        ],
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'SELECT LEVEL',
                            style: TextStyle(
                              color: Color(0xFF475569),
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            alignment: WrapAlignment.center,
                            children: List.generate(_levels.length, (i) {
                              final lvl = i + 1;
                              final unlocked = lvl <= _unlockedLevel;
                              final completed = lvl < _unlockedLevel;
                              final selected = lvl == _level;
                              return GestureDetector(
                                onTap: unlocked ? () => _startPlayingLevel(lvl) : null,
                                child: Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    gradient: unlocked
                                        ? LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: selected
                                                ? const [Color(0xFF4ADE80), Color(0xFF16A34A)]
                                                : const [Color(0xFF60A5FA), Color(0xFF2563EB)],
                                          )
                                        : null,
                                    color: unlocked ? null : const Color(0xFFE2E8F0),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: unlocked ? Colors.white : const Color(0xFFCBD5E1),
                                      width: 2,
                                    ),
                                    boxShadow: unlocked
                                        ? const [BoxShadow(color: Color(0x28000000), blurRadius: 6, offset: Offset(0, 3))]
                                        : null,
                                  ),
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      if (unlocked)
                                        Text(
                                          '$lvl',
                                          style: const TextStyle(
                                            color: Colors.white,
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
                                          child: Icon(Icons.check_circle_rounded, color: Color(0xFFFDE047), size: 15),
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
                    // Primary Play Button
                    GestureDetector(
                      onTap: () => _startPlayingLevel(_level),
                      child: Container(
                        width: 220,
                        height: 54,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFF4ADE80), Color(0xFF16A34A)],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: const [
                            BoxShadow(color: Color(0xFF15803D), offset: Offset(0, 4)),
                            BoxShadow(color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 6)),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 30),
                            const SizedBox(width: 6),
                            Text(
                              'PLAY LEVEL $_level',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ],
                        ),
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

  Widget _buildHud(double inkRemainingFrac) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      color: const Color(0xEBFFFFFF),
      child: Column(
        children: [
          Row(
            children: [
              _CircleHudBtn(icon: Icons.home_rounded, onTap: widget.onGoHome),
              const SizedBox(width: 8),
              _CircleHudBtn(icon: Icons.refresh_rounded, onTap: _resetLevel),
              Expanded(
                child: Center(
                  child: Text(
                    'Level $_level',
                    style: const TextStyle(
                      color: Color(0xFF1E293B),
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 42),
              _CircleHudBtn(
                icon: Icons.grid_view_rounded,
                onTap: () {
                  _countdownTimer?.cancel();
                  _ticker.stop();
                  setState(() => _screen = _DogeScreen.start);
                  widget.onGameplayStateChanged?.call(false);
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Ink Progress Bar with 3 star markers (04:15 / 04:25)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.edit_rounded, color: Color(0xFF16A34A), size: 20),
              const SizedBox(width: 8),
              SizedBox(
                width: 220,
                height: 16,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFF64748B), width: 1.5),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: inkRemainingFrac,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF84CC16), Color(0xFFFACC15)],
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    // Star threshold icons along bar
                    for (final frac in [0.22, 0.55, 0.85])
                      Positioned(
                        left: 220 * frac - 9,
                        top: -3,
                        child: Icon(
                          Icons.star_rounded,
                          size: 20,
                          color: inkRemainingFrac >= frac ? const Color(0xFFF59E0B) : const Color(0xFF94A3B8),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Exact 04:20 "Level Completed!" popup with Doge + Red Ribbon + 3 Stars
  Widget _buildCompletedOverlay() {
    return Container(
      color: const Color(0x990F172A),
      alignment: Alignment.center,
      child: Container(
        width: 300,
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF475569), Color(0xFF1E293B)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF94A3B8), width: 2),
          boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 24, offset: Offset(0, 10))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Happy Doge circle badge
            Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFDE68A),
                border: Border.all(color: const Color(0xFFF59E0B), width: 3),
              ),
              child: const CustomPaint(painter: _MiniDogeHeadPainter()),
            ),
            const SizedBox(height: 8),
            // Red Ribbon with 3 Stars
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF991B1B), width: 2),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (int i = 0; i < 3; i++)
                    Icon(
                      Icons.star_rounded,
                      size: i == 1 ? 38 : 30,
                      color: i < _starsEarned ? const Color(0xFFFDE047) : const Color(0xFF7F1D1D),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Level $_level',
              style: const TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const Text(
              'Completed!',
              style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _resetLevel,
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFFFDE047), Color(0xFFF59E0B)]),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFB45309), width: 2),
                      ),
                      child: const Icon(Icons.refresh_rounded, color: Color(0xFF451A03), size: 28),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: GestureDetector(
                    onTap: () {
                      setState(() => _level++);
                      _resetLevel();
                    },
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF60A5FA), Color(0xFF2563EB)]),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFF1E3A8A), width: 2),
                      ),
                      child: const Text(
                        'Next Level',
                        style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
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

  Widget _buildFailedOverlay() {
    return Container(
      color: const Color(0x880F172A),
      alignment: Alignment.center,
      child: Container(
        width: 276,
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFFB7185), width: 2.2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.sentiment_very_dissatisfied_rounded, color: Color(0xFFFB7185), size: 52),
            const SizedBox(height: 8),
            const Text(
              'Oh no! Stung!',
              style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 18),
            GestureDetector(
              onTap: _resetLevel,
              child: Container(
                width: double.infinity,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF4ADE80), Color(0xFF16A34A)]),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  'Try Again',
                  style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleHudBtn extends StatelessWidget {
  const _CircleHudBtn({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(colors: [Color(0xFF60A5FA), Color(0xFF2563EB)]),
          border: Border.all(color: const Color(0xFF1E3A8A), width: 1.8),
        ),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }
}

class _DogeGraphPainter extends CustomPainter {
  const _DogeGraphPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFFE6EEF5)
      ..strokeWidth = 1.0;
    const step = 22.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DogeWorldPainter extends CustomPainter {
  _DogeWorldPainter({
    required this.platforms,
    required this.hasHazardBottom,
    required this.hives,
    required this.doges,
    required this.bees,
    required this.inkPoints,
    required this.tipPoints,
  });

  final List<Rect> platforms;
  final bool hasHazardBottom;
  final List<Offset> hives;
  final List<_DogeEntity> doges;
  final List<_BeeEntity> bees;
  final List<Offset> inkPoints;
  final List<Offset>? tipPoints;

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Purple hazard void at bottom (04:30)
    if (hasHazardBottom) {
      final hazPaint = Paint()..color = const Color(0xFF9F7FB8);
      canvas.drawRect(Rect.fromLTRB(0, size.height - 46, size.width, size.height), hazPaint);
    }

    // 2. Brick + Green Grass Platforms
    final brickPaint = Paint()..color = const Color(0xFFB87A64);
    final mortarPaint = Paint()
      ..color = const Color(0xFF945C46)
      ..strokeWidth = 1.5;
    final grassPaint = Paint()..color = const Color(0xFF34D399);
    final borderPaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    for (final rect in platforms) {
      canvas.drawRect(rect, brickPaint);
      // Brick lines
      for (double y = rect.top + 22; y < rect.bottom; y += 22) {
        canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), mortarPaint);
      }
      // Green grass cap
      canvas.drawRect(Rect.fromLTWH(rect.left, rect.top, rect.width, 10), grassPaint);
      canvas.drawRect(rect, borderPaint);
    }

    // 3. Optional Tip dotted arc
    if (tipPoints != null && tipPoints!.length > 1) {
      final tipPaint = Paint()
        ..color = const Color(0x8838BDF8)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      final path = Path()..moveTo(tipPoints!.first.dx, tipPoints!.first.dy);
      for (int i = 1; i < tipPoints!.length; i++) {
        path.lineTo(tipPoints![i].dx, tipPoints![i].dy);
      }
      canvas.drawPath(path, tipPaint);
    }

    // 4. Beehives
    for (final h in hives) {
      _drawHive(canvas, h);
    }

    // 5. Doges
    for (final d in doges) {
      _drawDoge(canvas, d.pos, d.radius, d.stung);
    }

    // 6. Drawn Ink Shield
    if (inkPoints.length > 1) {
      final inkPaint = Paint()
        ..color = const Color(0xFF111827)
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      final path = Path()..moveTo(inkPoints.first.dx, inkPoints.first.dy);
      for (int i = 1; i < inkPoints.length; i++) {
        path.lineTo(inkPoints[i].dx, inkPoints[i].dy);
      }
      canvas.drawPath(path, inkPaint);
    }

    // 7. Bees
    for (final b in bees) {
      _drawBee(canvas, b);
    }
  }

  void _drawHive(Canvas canvas, Offset center) {
    final fill = Paint()..color = const Color(0xFFD97706);
    final stripe = Paint()..color = const Color(0xFFB45309);
    final hole = Paint()..color = const Color(0xFF451A03);
    final stroke = Paint()
      ..color = const Color(0xFF78350F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final rect = Rect.fromCenter(center: center, width: 46, height: 50);
    canvas.drawOval(rect, fill);
    canvas.drawLine(Offset(center.dx - 18, center.dy - 8), Offset(center.dx + 18, center.dy - 8), stripe..strokeWidth = 3);
    canvas.drawLine(Offset(center.dx - 20, center.dy + 6), Offset(center.dx + 20, center.dy + 6), stripe);
    canvas.drawOval(rect, stroke);
    canvas.drawCircle(Offset(center.dx, center.dy + 12), 7, hole);
  }

  void _drawDoge(Canvas canvas, Offset c, double r, bool stung) {
    final fur = Paint()..color = stung ? const Color(0xFFFCA5A5) : const Color(0xFFF59E0B);
    final muzzle = Paint()..color = const Color(0xFFFEF3C7);
    final stroke = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;

    // Ears
    final earL = Path()
      ..moveTo(c.dx - r * 0.72, c.dy - r * 0.35)
      ..lineTo(c.dx - r * 0.85, c.dy - r * 1.05)
      ..lineTo(c.dx - r * 0.20, c.dy - r * 0.75)
      ..close();
    final earR = Path()
      ..moveTo(c.dx + r * 0.72, c.dy - r * 0.35)
      ..lineTo(c.dx + r * 0.85, c.dy - r * 1.05)
      ..lineTo(c.dx + r * 0.20, c.dy - r * 0.75)
      ..close();
    canvas.drawPath(earL, fur);
    canvas.drawPath(earL, stroke);
    canvas.drawPath(earR, fur);
    canvas.drawPath(earR, stroke);

    // Head + cream cheeks
    canvas.drawCircle(c, r, fur);
    canvas.drawOval(Rect.fromCenter(center: Offset(c.dx, c.dy + r * 0.26), width: r * 1.5, height: r * 1.15), muzzle);
    canvas.drawCircle(c, r, stroke);

    // Eyes + Nose
    final dark = Paint()..color = const Color(0xFF1E293B);
    if (stung) {
      // Dizzy X eyes
      canvas.drawLine(Offset(c.dx - 10, c.dy - 6), Offset(c.dx - 4, c.dy), stroke);
      canvas.drawLine(Offset(c.dx - 4, c.dy - 6), Offset(c.dx - 10, c.dy), stroke);
      canvas.drawLine(Offset(c.dx + 4, c.dy - 6), Offset(c.dx + 10, c.dy), stroke);
      canvas.drawLine(Offset(c.dx + 10, c.dy - 6), Offset(c.dx + 4, c.dy), stroke);
    } else {
      canvas.drawCircle(Offset(c.dx - r * 0.36, c.dy - r * 0.14), 3.4, dark);
      canvas.drawCircle(Offset(c.dx + r * 0.36, c.dy - r * 0.14), 3.4, dark);
    }
    canvas.drawOval(Rect.fromCenter(center: Offset(c.dx, c.dy + r * 0.12), width: 9, height: 6), dark);
  }

  void _drawBee(Canvas canvas, _BeeEntity b) {
    final body = Paint()..color = const Color(0xFFFACC15);
    final black = Paint()..color = const Color(0xFF111827);
    final wing = Paint()..color = const Color(0xCCFFFFFF);

    final flap = sin(b.wingPhase) * 3.5;
    canvas.drawOval(Rect.fromCenter(center: Offset(b.pos.dx - 3, b.pos.dy - 7 + flap), width: 9, height: 6), wing);
    canvas.drawOval(Rect.fromCenter(center: Offset(b.pos.dx + 3, b.pos.dy - 7 - flap), width: 9, height: 6), wing);

    canvas.drawOval(Rect.fromCenter(center: b.pos, width: 16, height: 12), body);
    canvas.drawLine(Offset(b.pos.dx - 2, b.pos.dy - 5), Offset(b.pos.dx - 2, b.pos.dy + 5), black..strokeWidth = 2.2);
    canvas.drawLine(Offset(b.pos.dx + 3, b.pos.dy - 5), Offset(b.pos.dx + 3, b.pos.dy + 5), black);
  }

  @override
  bool shouldRepaint(covariant _DogeWorldPainter oldDelegate) => true;
}

class _MiniDogeHeadPainter extends CustomPainter {
  const _MiniDogeHeadPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2 + 2);
    final fur = Paint()..color = const Color(0xFFF59E0B);
    final muzzle = Paint()..color = const Color(0xFFFEF3C7);
    final dark = Paint()..color = const Color(0xFF1E293B);
    canvas.drawCircle(c, 24, fur);
    canvas.drawOval(Rect.fromCenter(center: Offset(c.dx, c.dy + 6), width: 34, height: 24), muzzle);
    canvas.drawCircle(Offset(c.dx - 8, c.dy - 4), 3, dark);
    canvas.drawCircle(Offset(c.dx + 8, c.dy - 4), 3, dark);
    canvas.drawOval(Rect.fromCenter(center: Offset(c.dx, c.dy + 3), width: 8, height: 5), dark);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
