import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/app_audio.dart';
import '../../core/i18n/l10n.dart';
import '../../core/models/history.dart';
import '../../core/models/stroke.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_components.dart';
import '../../core/widgets/khatty_mascot.dart';
import 'game_levels_page.dart';
import 'game_shell.dart';

/// Level map for **Qalloum's Maze**: 8 themed grid mazes with keys & locked
/// gates, and changing start/goal positions.
class MazeRunnerLevelsPage extends StatelessWidget {
  const MazeRunnerLevelsPage({super.key});

  static const levels = <GameLevelInfo>[
    GameLevelInfo(
      number: 1,
      id: 'game-maze-runner-1',
      titleEn: 'Level 1',
      titleAr: 'المستوى 1',
      subtitleEn: '5×5',
      subtitleAr: '٥×٥',
    ),
    GameLevelInfo(
      number: 2,
      id: 'game-maze-runner-2',
      titleEn: 'Level 2',
      titleAr: 'المستوى 2',
      subtitleEn: '5×5',
      subtitleAr: '٥×٥',
    ),
    GameLevelInfo(
      number: 3,
      id: 'game-maze-runner-3',
      titleEn: 'Level 3',
      titleAr: 'المستوى 3',
      subtitleEn: '6×6',
      subtitleAr: '٦×٦',
    ),
    GameLevelInfo(
      number: 4,
      id: 'game-maze-runner-4',
      titleEn: 'Level 4',
      titleAr: 'المستوى 4',
      subtitleEn: '6×6',
      subtitleAr: '٦×٦',
    ),
    GameLevelInfo(
      number: 5,
      id: 'game-maze-runner-5',
      titleEn: 'Level 5',
      titleAr: 'المستوى 5',
      subtitleEn: '7×7',
      subtitleAr: '٧×٧',
    ),
    GameLevelInfo(
      number: 6,
      id: 'game-maze-runner-6',
      titleEn: 'Level 6',
      titleAr: 'المستوى 6',
      subtitleEn: '7×7',
      subtitleAr: '٧×٧',
    ),
    GameLevelInfo(
      number: 7,
      id: 'game-maze-runner-7',
      titleEn: 'Level 7',
      titleAr: 'المستوى 7',
      subtitleEn: '8×8',
      subtitleAr: '٨×٨',
    ),
    GameLevelInfo(
      number: 8,
      id: 'game-maze-runner-8',
      titleEn: 'Level 8',
      titleAr: 'المستوى 8',
      subtitleEn: '9×9',
      subtitleAr: '٩×٩',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return GameLevelsPage(
      title: l.t("Qalloum's Maze", 'متاهة قلّوم'),
      subtitle: l.t(
        'Guide Qalloum through all 8 mazes!',
        'قد قلّوم عبر المتاهات الثماني!',
      ),
      accentColor: KhattyColors.success,
      bannerBackground: const Color(0xFFE6F6EC),
      levels: levels,
      levelBuilder: (n) => MazeRunnerPage(level: n),
      benefits: const [
        GameBenefit(
          icon: Icons.gesture_rounded,
          titleEn: 'Pencil Control',
          titleAr: 'التحكم بالقلم',
          detailEn: 'Steers smoothly inside walls to strengthen fine-motor precision.',
          detailAr: 'التنقّل داخل الممرات يقوّي الدقّة الحركية الدقيقة.',
        ),
        GameBenefit(
          icon: Icons.route_rounded,
          titleEn: 'Visual Planning',
          titleAr: 'التخطيط البصري',
          detailEn: 'Encourages looking ahead and choosing the right path.',
          detailAr: 'يدرّب الطفل على النظر للأمام واختيار المسار الصحيح.',
        ),
        GameBenefit(
          icon: Icons.remove_red_eye_outlined,
          titleEn: 'Hand-Eye Coordination',
          titleAr: 'تآزر العين واليد',
          detailEn: 'Synchronizes finger movement with visual boundaries.',
          detailAr: 'ينمّي التوافق بين حركة الإصبع والحدود البصرية.',
        ),
      ],
    );
  }
}

class _MazeTheme {
  const _MazeTheme({
    required this.bg,
    required this.floor,
    required this.tileAlt,
    required this.wallBase,
    required this.wallTop,
    required this.border,
    required this.orb,
    required this.trail,
  });

  final Color bg;
  final Color floor;
  final Color tileAlt;
  final Color wallBase;
  final Color wallTop;
  final Color border;
  final Color orb;
  final Color trail;

  static const garden = _MazeTheme(
    bg: Color(0xFFE7F5EA),
    floor: Color(0xFFFFF8E7),
    tileAlt: Color(0xFFF6ECCF),
    wallBase: Color(0xFF2E8B57),
    wallTop: Color(0xFF52C47C),
    border: Color(0xFF3B9E68),
    orb: KhattyColors.primary,
    trail: Color(0x662F73DA),
  );

  static const castle = _MazeTheme(
    bg: Color(0xFFECEFF4),
    floor: Color(0xFFF8FAFC),
    tileAlt: Color(0xFFE2E8F0),
    wallBase: Color(0xFF475569),
    wallTop: Color(0xFF94A3B8),
    border: Color(0xFF64748B),
    orb: Color(0xFF6366F1),
    trail: Color(0x666366F1),
  );

  static const ocean = _MazeTheme(
    bg: Color(0xFFDFF4FB),
    floor: Color(0xFFEBF9FF),
    tileAlt: Color(0xFFCDEEFB),
    wallBase: Color(0xFF0369A1),
    wallTop: Color(0xFF38BDF8),
    border: Color(0xFF0284C7),
    orb: Color(0xFFFF6B8B),
    trail: Color(0x66FF6B8B),
  );

  static const space = _MazeTheme(
    bg: Color(0xFF1E1B4B),
    floor: Color(0xFF111827),
    tileAlt: Color(0xFF1F2937),
    wallBase: Color(0xFF6D28D9),
    wallTop: Color(0xFFA78BFA),
    border: Color(0xFF8B5CF6),
    orb: Color(0xFF38BDF8),
    trail: Color(0x8038BDF8),
  );

  static const canyon = _MazeTheme(
    bg: Color(0xFFFFEFE4),
    floor: Color(0xFFFFF7ED),
    tileAlt: Color(0xFFFED7AA),
    wallBase: Color(0xFFC2410C),
    wallTop: Color(0xFFFB923C),
    border: Color(0xFFEA580C),
    orb: Color(0xFF0EA5E9),
    trail: Color(0x660EA5E9),
  );

  static const royal = _MazeTheme(
    bg: Color(0xFFF3E8FF),
    floor: Color(0xFFFAF5FF),
    tileAlt: Color(0xFFE9D5FF),
    wallBase: Color(0xFF6B21A8),
    wallTop: Color(0xFFC084FC),
    border: Color(0xFF7E22CE),
    orb: Color(0xFFF59E0B),
    trail: Color(0x66F59E0B),
  );
}

class _MazeLevelSpec {
  const _MazeLevelSpec({
    required this.size,
    required this.seed,
    required this.theme,
    this.hasKey = false,
    this.startCorner = _Corner.topLeft,
    this.goalCorner = _Corner.bottomRight,
  });

  final int size;
  final int seed;
  final _MazeTheme theme;
  final bool hasKey;
  final _Corner startCorner;
  final _Corner goalCorner;
}

enum _Corner { topLeft, bottomLeft, topRight, bottomRight, center }

Offset _cornerOffset(_Corner c, int n) => switch (c) {
  _Corner.topLeft => const Offset(0.5, 0.5),
  _Corner.bottomLeft => Offset(0.5, n - 0.5),
  _Corner.topRight => Offset(n - 0.5, 0.5),
  _Corner.bottomRight => Offset(n - 0.5, n - 0.5),
  _Corner.center => Offset(n ~/ 2 + 0.5, n ~/ 2 + 0.5),
};

class _GridMaze {
  _GridMaze._(this.cols, this.rows, this.hWalls, this.vWalls);

  final int cols;
  final int rows;
  final List<List<bool>> hWalls;
  final List<List<bool>> vWalls;

  factory _GridMaze.generate(int cols, int rows, int seed) {
    final rng = math.Random(seed);
    final hWalls = List.generate(rows + 1, (_) => List.filled(cols, true));
    final vWalls = List.generate(rows, (_) => List.filled(cols + 1, true));
    final visited = List.generate(rows, (_) => List.filled(cols, false));

    void carve(int r, int c) {
      visited[r][c] = true;
      final dirs = [(-1, 0), (1, 0), (0, -1), (0, 1)]..shuffle(rng);
      for (final (dr, dc) in dirs) {
        final nr = r + dr;
        final nc = c + dc;
        if (nr < 0 || nr >= rows || nc < 0 || nc >= cols || visited[nr][nc]) {
          continue;
        }
        if (dr == -1) hWalls[r][c] = false;
        if (dr == 1) hWalls[r + 1][c] = false;
        if (dc == -1) vWalls[r][c] = false;
        if (dc == 1) vWalls[r][c + 1] = false;
        carve(nr, nc);
      }
    }

    carve(0, 0);
    return _GridMaze._(cols, rows, hWalls, vWalls);
  }

  List<(Offset, Offset)> wallSegments() {
    final segs = <(Offset, Offset)>[];
    for (var r = 0; r <= rows; r++) {
      for (var c = 0; c < cols; c++) {
        if (hWalls[r][c]) {
          segs.add((
            Offset(c.toDouble(), r.toDouble()),
            Offset(c + 1.0, r.toDouble()),
          ));
        }
      }
    }
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c <= cols; c++) {
        if (vWalls[r][c]) {
          segs.add((
            Offset(c.toDouble(), r.toDouble()),
            Offset(c.toDouble(), r + 1.0),
          ));
        }
      }
    }
    return segs;
  }
}

class MazeRunnerPage extends ConsumerStatefulWidget {
  const MazeRunnerPage({super.key, this.level = 1});

  final int level;
  static const gameId = 'game-maze-runner';

  @override
  ConsumerState<MazeRunnerPage> createState() => _MazeRunnerPageState();
}

class _MazeRunnerPageState extends ConsumerState<MazeRunnerPage>
    with SingleTickerProviderStateMixin {
  static const _specs = <_MazeLevelSpec>[
    // L1: classic sunny garden
    _MazeLevelSpec(size: 5, seed: 42, theme: _MazeTheme.garden),
    // L2: garden with key & locked gate
    _MazeLevelSpec(size: 5, seed: 77, theme: _MazeTheme.garden, hasKey: true),
    // L3: castle courtyard (reversed bottom-left -> top-right)
    _MazeLevelSpec(
      size: 6,
      seed: 108,
      theme: _MazeTheme.castle,
      startCorner: _Corner.bottomLeft,
      goalCorner: _Corner.topRight,
    ),
    // L4: castle + key unlocks the goal gate
    _MazeLevelSpec(size: 6, seed: 314, theme: _MazeTheme.castle, hasKey: true),
    // L5: ocean reef (top-right -> bottom-left)
    _MazeLevelSpec(
      size: 7,
      seed: 256,
      theme: _MazeTheme.ocean,
      startCorner: _Corner.topRight,
      goalCorner: _Corner.bottomLeft,
    ),
    // L6: dark space station — escape from center to corner!
    _MazeLevelSpec(
      size: 7,
      seed: 404,
      theme: _MazeTheme.space,
      startCorner: _Corner.center,
      goalCorner: _Corner.topRight,
    ),
    // L7: sunset canyon with key & locked gate
    _MazeLevelSpec(size: 8, seed: 519, theme: _MazeTheme.canyon, hasKey: true),
    // L8: royal labyrinth — 9×9, key + corner -> center!
    _MazeLevelSpec(
      size: 9,
      seed: 888,
      theme: _MazeTheme.royal,
      hasKey: true,
      goalCorner: _Corner.center,
    ),
  ];

  late final AnimationController _glowCtrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat(reverse: true);

  _GridMaze? _mazeCache;
  List<(Offset, Offset)>? _wallsCache;
  Offset? _keyPos;
  var _hasPickedKey = false;

  Offset _orb = const Offset(0.5, 0.5);
  final _trail = <Offset>[];
  var _dragging = false;
  var _bumped = false;
  var _bumps = 0;
  var _finished = false;
  Timer? _bumpFlash;

  int get _level => widget.level.clamp(1, _specs.length);
  _MazeLevelSpec get _spec => _specs[_level - 1];
  GameLevelInfo get _levelInfo => MazeRunnerLevelsPage.levels[_level - 1];
  Offset get _start => _cornerOffset(_spec.startCorner, _spec.size);
  Offset get _goal => _cornerOffset(_spec.goalCorner, _spec.size);
  bool get _goalUnlocked => !_spec.hasKey || _hasPickedKey;

  _GridMaze get _maze {
    final existing = _mazeCache;
    if (existing != null && existing.cols == _spec.size) return existing;
    final created = _GridMaze.generate(_spec.size, _spec.size, _spec.seed);
    _mazeCache = created;
    _wallsCache = created.wallSegments();
    return created;
  }

  List<(Offset, Offset)> get _walls {
    _maze;
    return _wallsCache!;
  }

  int get _stars {
    if (_bumps <= 1) return 3;
    if (_bumps <= 4) return 2;
    return 1;
  }

  @override
  void initState() {
    super.initState();
    _initMaze();
  }

  void _initMaze() {
    _mazeCache = null;
    _wallsCache = null;
    _maze;

    // Deterministically scatter collectibles on cells other than start/goal.
    final candidates = <Offset>[];
    for (var r = 0; r < _spec.size; r++) {
      for (var c = 0; c < _spec.size; c++) {
        final p = Offset(c + 0.5, r + 0.5);
        if ((p - _start).distance < 0.5 || (p - _goal).distance < 0.5) continue;
        candidates.add(p);
      }
    }
    candidates.shuffle(math.Random(_spec.seed * 7 + 13));

    if (_spec.hasKey && candidates.isNotEmpty) {
      _keyPos = candidates.first;
    } else {
      _keyPos = null;
    }
    _hasPickedKey = false;

    _orb = _start;
    _trail
      ..clear()
      ..add(_orb);
    _dragging = false;
    _bumped = false;
    _bumps = 0;
    _finished = false;
  }

  @override
  void dispose() {
    _bumpFlash?.cancel();
    _glowCtrl.dispose();
    super.dispose();
  }

  Offset _toGrid(Offset local, Rect board) => Offset(
    (local.dx - board.left) / (board.width / _maze.cols),
    (local.dy - board.top) / (board.height / _maze.rows),
  );

  bool _hitsWall(Offset from, Offset to) {
    final dist = (to - from).distance;
    final steps = math.max(1, (dist / 0.08).ceil());
    const hitRadius = 0.21;
    for (var s = 1; s <= steps; s++) {
      final p = Offset.lerp(from, to, s / steps)!;
      if (p.dx < hitRadius ||
          p.dy < hitRadius ||
          p.dx > _maze.cols - hitRadius ||
          p.dy > _maze.rows - hitRadius) {
        return true;
      }
      for (final (a, b) in _walls) {
        if (_distToSegment(p, a, b) < hitRadius) return true;
      }
    }
    return false;
  }

  void _onDown(Offset local, Rect board) {
    if (_finished) return;
    final g = _toGrid(local, board);
    if ((g - _orb).distance <= 0.85) {
      setState(() {
        _dragging = true;
        _bumped = false;
      });
    }
  }

  void _onMove(Offset local, Rect board) {
    if (!_dragging || _finished) return;
    final next = _toGrid(local, board);
    if ((next - _orb).distance < 0.02) return;

    if (_hitsWall(_orb, next)) {
      AppAudioScope.of(context).play(Sfx.oops);
      _bumpFlash?.cancel();
      setState(() {
        _dragging = false;
        _bumped = true;
        _bumps++;
      });
      _bumpFlash = Timer(const Duration(milliseconds: 550), () {
        if (mounted) setState(() => _bumped = false);
      });
      return;
    }

    if (_keyPos != null &&
        !_hasPickedKey &&
        (next - _keyPos!).distance < 0.42) {
      _hasPickedKey = true;
      AppAudioScope.of(context).play(Sfx.star);
    }

    setState(() {
      _orb = next;
      _trail.add(next);
    });

    if (_goalUnlocked && (_orb - _goal).distance <= 0.44) {
      _completeLevel();
    }
  }

  void _onUp() {
    if (_dragging) setState(() => _dragging = false);
  }

  void _completeLevel() {
    AppAudioScope.of(context).play(Sfx.success);
    setState(() {
      _dragging = false;
      _finished = true;
    });
    unawaited(
      ref
          .read(appDataProvider.notifier)
          .addAttempt(
            Attempt(
              letter: _levelInfo.id,
              kind: PracticeKind.trace,
              stars: _stars,
              overall: _stars / 3,
              score: {'level': _level, 'bumps': _bumps},
              drawing: Drawing([
                Stroke(const [StrokePoint(0, 0)]),
              ]),
            ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = _spec.theme;
    final isDark = theme == _MazeTheme.space;
    final hint = _bumped
        ? l.t('Oops! Grab the dot to keep going', 'أوه! المس النقطة وأكمل')
        : (_spec.hasKey && !_hasPickedKey)
        ? l.t('Find the golden key first!', 'ابحث عن المفتاح الذهبي أولاً!')
        : l.t('Reach the golden star!', 'وصل إلى النجمة الذهبية!');

    return Scaffold(
      backgroundColor: theme.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: isDark ? Colors.white : null,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          l.t('Level $_level', 'المستوى $_level'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (!_finished)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 14),
              child: Center(
                child: KhattyPillBadge(
                  label: _bumps == 0 ? '★' : '$_bumps',
                  background: _bumped
                      ? KhattyColors.amberSoft
                      : KhattyColors.surfaceCard,
                  foreground: _bumped
                      ? KhattyColors.riskModerate
                      : KhattyColors.childInk,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: _finished
            ? GameCelebrationCard(
                title: l.t('Level $_level Complete!', 'أنهيت المستوى $_level!'),
                subtitle: _level < _specs.length
                    ? l.t(
                        'Level ${_level + 1} is unlocked!',
                        'تم فتح المستوى ${_level + 1}!',
                      )
                    : l.t(
                        'You conquered every maze!',
                        'لقد اجتزت كل المتاهات!',
                      ),
                stars: _stars,
                onPlayAgain: () => setState(_initMaze),
                onDone: () => Navigator.of(context).pop(),
              )
            : Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: const [
                          BoxShadow(
                            color: KhattyColors.cardShadow,
                            blurRadius: 10,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const QalloumMascot(
                            pose: QalloumPose.wave,
                            height: 40,
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              hint,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    color: _bumped
                                        ? KhattyColors.riskModerate
                                        : KhattyColors.childInk,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Expanded(
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final side = constraints.biggest.shortestSide;
                              const pad = 16.0;
                              final board = Rect.fromLTWH(
                                pad,
                                pad,
                                side - pad * 2,
                                side - pad * 2,
                              );
                              return Container(
                                decoration: BoxDecoration(
                                  color: theme.floor,
                                  borderRadius: BorderRadius.circular(28),
                                  border: Border.all(
                                    color: _bumped
                                        ? KhattyColors.amber
                                        : theme.border,
                                    width: 4,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: KhattyColors.cardShadow,
                                      blurRadius: 18,
                                      offset: Offset(0, 8),
                                    ),
                                  ],
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onPanDown: (d) =>
                                      _onDown(d.localPosition, board),
                                  onPanUpdate: (d) =>
                                      _onMove(d.localPosition, board),
                                  onPanEnd: (_) => _onUp(),
                                  onPanCancel: _onUp,
                                  child: AnimatedBuilder(
                                    animation: _glowCtrl,
                                    builder: (context, _) => CustomPaint(
                                      size: Size.square(side),
                                      painter: _ThemedMazePainter(
                                        board: board,
                                        cols: _maze.cols,
                                        rows: _maze.rows,
                                        walls: _walls,
                                        start: _start,
                                        goal: _goal,
                                        goalUnlocked: _goalUnlocked,
                                        keyPos: _hasPickedKey ? null : _keyPos,
                                        orb: _orb,
                                        trail: List.of(_trail),
                                        theme: theme,
                                        bumped: _bumped,
                                        dragging: _dragging,
                                        glow: _glowCtrl.value,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _ThemedMazePainter extends CustomPainter {
  _ThemedMazePainter({
    required this.board,
    required this.cols,
    required this.rows,
    required this.walls,
    required this.start,
    required this.goal,
    required this.goalUnlocked,
    required this.keyPos,
    required this.orb,
    required this.trail,
    required this.theme,
    required this.bumped,
    required this.dragging,
    required this.glow,
  });

  final Rect board;
  final int cols;
  final int rows;
  final List<(Offset, Offset)> walls;
  final Offset start;
  final Offset goal;
  final bool goalUnlocked;
  final Offset? keyPos;
  final Offset orb;
  final List<Offset> trail;
  final _MazeTheme theme;
  final bool bumped;
  final bool dragging;
  final double glow;

  Offset _px(Offset g) => Offset(
    board.left + g.dx * (board.width / cols),
    board.top + g.dy * (board.height / rows),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final cell = board.width / cols;

    // Subtle checkerboard tiles.
    final tilePaint = Paint()..color = theme.tileAlt.withValues(alpha: 0.55);
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if ((r + c).isOdd) {
          canvas.drawRect(
            Rect.fromLTWH(
              board.left + c * cell,
              board.top + r * cell,
              cell,
              cell,
            ),
            tilePaint,
          );
        }
      }
    }

    // Start pad.
    canvas.drawCircle(
      _px(start),
      cell * 0.32,
      Paint()..color = theme.orb.withValues(alpha: 0.2),
    );

    // Goal star (locked gray ring until key is collected).
    final goalPx = _px(goal);
    if (goalUnlocked) {
      canvas.drawCircle(
        goalPx,
        cell * (0.34 + glow * 0.08),
        Paint()
          ..color = KhattyColors.star.withValues(alpha: 0.25 + glow * 0.15),
      );
      _drawStar(canvas, goalPx, cell * 0.30, KhattyColors.star);
    } else {
      canvas.drawCircle(
        goalPx,
        cell * 0.30,
        Paint()..color = KhattyColors.surfaceBorder,
      );
      _drawLock(canvas, goalPx, cell * 0.18);
    }

    // Golden key collectible.
    if (keyPos != null) {
      final kp = _px(keyPos!);
      canvas.drawCircle(
        kp,
        cell * (0.28 + glow * 0.04),
        Paint()..color = KhattyColors.star.withValues(alpha: 0.3),
      );
      _drawKey(canvas, kp, cell * 0.24);
    }

    // Player trail.
    if (trail.length >= 2) {
      final path = Path()..moveTo(_px(trail.first).dx, _px(trail.first).dy);
      for (var i = 1; i < trail.length; i++) {
        final p = _px(trail[i]);
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = theme.trail
          ..style = PaintingStyle.stroke
          ..strokeWidth = cell * 0.16
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // 3D layered walls.
    final wallW = math.max(8.0, cell * 0.20);
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = wallW
      ..strokeCap = StrokeCap.round;
    final basePaint = Paint()
      ..color = bumped ? KhattyColors.amber : theme.wallBase
      ..style = PaintingStyle.stroke
      ..strokeWidth = wallW
      ..strokeCap = StrokeCap.round;
    final topPaint = Paint()
      ..color = bumped ? const Color(0xFFFFB74D) : theme.wallTop
      ..style = PaintingStyle.stroke
      ..strokeWidth = wallW * 0.56
      ..strokeCap = StrokeCap.round;

    for (final (a, b) in walls) {
      canvas.drawLine(
        _px(a).translate(0, 3),
        _px(b).translate(0, 3),
        shadowPaint,
      );
    }
    for (final (a, b) in walls) {
      canvas.drawLine(_px(a), _px(b), basePaint);
    }
    for (final (a, b) in walls) {
      canvas.drawLine(
        _px(a).translate(0, -1.2),
        _px(b).translate(0, -1.2),
        topPaint,
      );
    }

    // Player glowing orb.
    final orbPx = _px(orb);
    final orbR = cell * (dragging ? 0.26 : 0.24 + glow * 0.03);
    canvas.drawCircle(
      orbPx,
      orbR * 1.45,
      Paint()..color = theme.orb.withValues(alpha: 0.25),
    );
    canvas.drawCircle(
      orbPx,
      orbR,
      Paint()..color = bumped ? KhattyColors.amber : theme.orb,
    );
    canvas.drawCircle(
      orbPx,
      orbR,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawCircle(
      orbPx.translate(-orbR * 0.28, -orbR * 0.28),
      orbR * 0.25,
      Paint()..color = Colors.white.withValues(alpha: 0.65),
    );
  }

  void _drawStar(Canvas canvas, Offset c, double r, Color color) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.46;
      final a = -math.pi / 2 + i * math.pi / 5;
      final p = Offset(c.dx + math.cos(a) * rad, c.dy + math.sin(a) * rad);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFD97706)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  void _drawKey(Canvas canvas, Offset c, double r) {
    final p = Paint()
      ..color = const Color(0xFFD97706)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(3.5, r * 0.28)
      ..strokeCap = StrokeCap.round;
    // Key ring.
    canvas.drawCircle(
      c.translate(-r * 0.42, 0),
      r * 0.42,
      Paint()..color = KhattyColors.star,
    );
    canvas.drawCircle(c.translate(-r * 0.42, 0), r * 0.42, p);
    // Shaft + teeth.
    canvas.drawLine(c, c.translate(r * 0.9, 0), p);
    canvas.drawLine(
      c.translate(r * 0.52, 0),
      c.translate(r * 0.52, r * 0.35),
      p,
    );
    canvas.drawLine(
      c.translate(r * 0.85, 0),
      c.translate(r * 0.85, r * 0.35),
      p,
    );
  }

  void _drawLock(Canvas canvas, Offset c, double r) {
    final rect = Rect.fromCenter(
      center: c.translate(0, r * 0.25),
      width: r * 1.4,
      height: r * 1.15,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: c.translate(0, -r * 0.25),
        width: r * 0.9,
        height: r * 1.0,
      ),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = KhattyColors.textMuted
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(r * 0.25)),
      Paint()..color = KhattyColors.textMuted,
    );
  }

  @override
  bool shouldRepaint(_ThemedMazePainter old) =>
      old.orb != orb ||
      old.trail.length != trail.length ||
      old.bumped != bumped ||
      old.dragging != dragging ||
      old.goalUnlocked != goalUnlocked ||
      old.glow != glow;
}

double _distToSegment(Offset p, Offset a, Offset b) {
  final ab = b - a;
  final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
  if (len2 == 0) return (p - a).distance;
  final t = (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / len2).clamp(
    0.0,
    1.0,
  );
  return (p - Offset(a.dx + ab.dx * t, a.dy + ab.dy * t)).distance;
}
