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
import '../progress/practice_plan.dart';
import 'game_levels_page.dart';
import 'game_shell.dart';

/// Level map for **River Bridge**: 4 progressive bridges from a gentle arch
/// to a tight triple wave.
class RiverBridgeLevelsPage extends StatelessWidget {
  const RiverBridgeLevelsPage({super.key});

  static const levels = <GameLevelInfo>[
    GameLevelInfo(
      number: 1,
      id: 'game-river-bridge-1',
      titleEn: 'Sunny Arch',
      titleAr: 'القوس المشرق',
      subtitleEn: 'Wide arch',
      subtitleAr: 'جسر واسع',
    ),
    GameLevelInfo(
      number: 2,
      id: 'game-river-bridge-2',
      titleEn: 'Calm Brook',
      titleAr: 'الجدول الهادئ',
      subtitleEn: 'Gentle dip',
      subtitleAr: 'انحناء بسيط',
    ),
    GameLevelInfo(
      number: 3,
      id: 'game-river-bridge-3',
      titleEn: 'Gentle Wave',
      titleAr: 'الموجة الهادئة',
      subtitleEn: 'Smooth curve',
      subtitleAr: 'منحنى هادئ',
    ),
    GameLevelInfo(
      number: 4,
      id: 'game-river-bridge-4',
      titleEn: 'Twin Hills',
      titleAr: 'التلّتان',
      subtitleEn: 'Double arch',
      subtitleAr: 'قوسان',
    ),
    GameLevelInfo(
      number: 5,
      id: 'game-river-bridge-5',
      titleEn: 'Stepping Stones',
      titleAr: 'حجارة النهر',
      subtitleEn: 'Alternating peaks',
      subtitleAr: 'قمم متناوبة',
    ),
    GameLevelInfo(
      number: 6,
      id: 'game-river-bridge-6',
      titleEn: 'Rapid River',
      titleAr: 'النهر السريع',
      subtitleEn: 'Triple wave',
      subtitleAr: 'ثلاث أمواج',
    ),
    GameLevelInfo(
      number: 7,
      id: 'game-river-bridge-7',
      titleEn: 'Canyon Bend',
      titleAr: 'منعطف الوادي',
      subtitleEn: 'Steep curve',
      subtitleAr: 'منحنى حاد',
    ),
    GameLevelInfo(
      number: 8,
      id: 'game-river-bridge-8',
      titleEn: 'Sky Bridge',
      titleAr: 'جسر السماء',
      subtitleEn: 'Pro waves',
      subtitleAr: 'أمواج الأبطال',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return GameLevelsPage(
      title: l.t('River Bridge', 'جسر النهر'),
      subtitle: l.t(
        'Trace smoothly across all 4 bridges!',
        'اعبر الجسور الأربعة بيد ثابتة!',
      ),
      accentColor: KhattyColors.pastelSkyStrong,
      bannerBackground: KhattyColors.pastelSky,
      levels: levels,
      levelBuilder: (n) => RiverBridgePage(level: n),
      benefits: const [
        GameBenefit(
          icon: Icons.waves_rounded,
          titleEn: 'Stroke Smoothness',
          titleAr: 'سلاسة الحركة',
          detailEn: 'Practices continuous, steady curves without stopping or jerking.',
          detailAr: 'يدرّب على رسم منحنيات متصلة وثابتة دون تقطّع.',
        ),
        GameBenefit(
          icon: Icons.pan_tool_alt_outlined,
          titleEn: 'Fine Motor Control',
          titleAr: 'التحكم الحركي الدقيق',
          detailEn: 'Strengthens finger steadiness needed for clean letter formation.',
          detailAr: 'يعزّز ثبات الأصابع اللازم لتشكيل الحروف بوضوح.',
        ),
        GameBenefit(
          icon: Icons.timer_outlined,
          titleEn: 'Writing Pace',
          titleAr: 'إيقاع الكتابة',
          detailEn: 'Encourages a calm, even speed from left to right.',
          detailAr: 'يشجّع على سرعة هادئة ومتوازنة أثناء التتبّع.',
        ),
      ],
    );
  }
}

/// Fine-motor continuous path-tracing game matching Figma `S-14` / `S-15`
/// **River Bridge**: trace the glowing golden dot smoothly across a bridge
/// without lifting the pen or drifting off the bridge.
class RiverBridgePage extends ConsumerStatefulWidget {
  const RiverBridgePage({
    super.key,
    this.level = 1,
    this.showCountdown = false,
  });

  /// 1-based level (1..4).
  final int level;
  final bool showCountdown;

  static const gameId = 'game-river-bridge';

  @override
  ConsumerState<RiverBridgePage> createState() => _RiverBridgePageState();
}

class _BridgeSpec {
  const _BridgeSpec({
    required this.maxDrift,
    required this.yAt,
    required this.skyTop,
    required this.skyBottom,
    required this.hillColor,
    required this.waterColor,
    required this.deckColor,
    required this.deckWidth,
    this.steppingStones = false,
    this.lanterns = false,
  });

  final double maxDrift;
  final double Function(double t) yAt;
  final Color skyTop;
  final Color skyBottom;
  final Color hillColor;
  final Color waterColor;
  final Color deckColor;
  final double deckWidth;
  final bool steppingStones;
  final bool lanterns;
}

class _RiverBridgePageState extends ConsumerState<RiverBridgePage> {
  static double _zigzag(double t) {
    // 4-segment sharp zig-zag pier.
    final seg = (t * 4).clamp(0.0, 3.999);
    final i = seg.floor();
    final f = seg - i;
    const ys = [0.66, 0.34, 0.68, 0.36, 0.62];
    return ys[i] + (ys[i + 1] - ys[i]) * f;
  }

  static final _bridges = <_BridgeSpec>[
    // L1: classic sunny meadow arch
    _BridgeSpec(
      maxDrift: 0.24,
      yAt: (t) => 0.62 - 0.24 * math.sin(t * math.pi),
      skyTop: const Color(0xFFBFE3FA),
      skyBottom: const Color(0xFFE8F6FE),
      hillColor: KhattyColors.childHill,
      waterColor: KhattyColors.childRiver,
      deckColor: KhattyColors.childWood,
      deckWidth: 36,
    ),
    // L2: morning valley dip
    _BridgeSpec(
      maxDrift: 0.22,
      yAt: (t) => 0.40 + 0.22 * math.sin(t * math.pi),
      skyTop: const Color(0xFFC8EED9),
      skyBottom: const Color(0xFFF1FBF5),
      hillColor: const Color(0xFFA8DCB8),
      waterColor: const Color(0xFF7EC8E3),
      deckColor: const Color(0xFFB98A55),
      deckWidth: 34,
    ),
    // L3: soft peach sunset S-wave
    _BridgeSpec(
      maxDrift: 0.21,
      yAt: (t) => 0.48 - 0.16 * math.sin(t * math.pi * 2),
      skyTop: const Color(0xFFFCE1C6),
      skyBottom: const Color(0xFFFFF6EC),
      hillColor: const Color(0xFFD5E3BA),
      waterColor: const Color(0xFF8ABFE0),
      deckColor: const Color(0xFFB38352),
      deckWidth: 32,
    ),
    // L4: soft lavender zig-zag pier
    _BridgeSpec(
      maxDrift: 0.19,
      yAt: _zigzag,
      skyTop: const Color(0xFFDCE4FA),
      skyBottom: const Color(0xFFF5F7FE),
      hillColor: const Color(0xFFC2D4BC),
      waterColor: const Color(0xFF8BB8DC),
      deckColor: const Color(0xFF9E8A78),
      deckWidth: 30,
    ),
    // L5: emerald lily-pad stepping stones
    _BridgeSpec(
      maxDrift: 0.185,
      yAt: (t) => 0.50 - 0.16 * math.sin(t * math.pi * 2.5),
      skyTop: const Color(0xFFC5ECD8),
      skyBottom: const Color(0xFFEFFAF4),
      hillColor: const Color(0xFF9CD0A4),
      waterColor: const Color(0xFF7CC4DC),
      deckColor: const Color(0xFF4F9D69),
      deckWidth: 28,
      steppingStones: true,
    ),
    // L6: alpine twin peaks
    _BridgeSpec(
      maxDrift: 0.175,
      yAt: (t) => 0.62 - 0.26 * math.sin(t * math.pi * 2).abs(),
      skyTop: const Color(0xFFB8D8F5),
      skyBottom: const Color(0xFFEAF3FC),
      hillColor: const Color(0xFFA9C4B8),
      waterColor: const Color(0xFF6BAAD4),
      deckColor: const Color(0xFFA47548),
      deckWidth: 26,
    ),
    // L7: calm dusk with warm lanterns
    _BridgeSpec(
      maxDrift: 0.165,
      yAt: (t) => 0.48 - 0.17 * math.sin(t * math.pi * 3),
      skyTop: const Color(0xFF284266),
      skyBottom: const Color(0xFF4A6FA0),
      hillColor: const Color(0xFF335473),
      waterColor: const Color(0xFF2D5986),
      deckColor: const Color(0xFFA97B50),
      deckWidth: 24,
      lanterns: true,
    ),
    // L8: starry indigo finale with glowing golden bridge
    _BridgeSpec(
      maxDrift: 0.155,
      yAt: (t) => 0.48 - 0.18 * math.sin(t * math.pi * 4) * (0.7 + 0.3 * t),
      skyTop: const Color(0xFF1F3557),
      skyBottom: const Color(0xFF3C5F8C),
      hillColor: const Color(0xFF2B486B),
      waterColor: const Color(0xFF29517A),
      deckColor: const Color(0xFFC99A5B),
      deckWidth: 24,
      lanterns: true,
    ),
  ];

  late var _countingDown = widget.showCountdown;
  var _progress = 0.0; // 0..1 along current bridge
  var _tracing = false;
  var _drifting = false;
  var _retries = 0;
  var _finished = false;
  String? _prompt;
  final _currentPoints = <Offset>[]; // normalized 0..1
  final _offPathSamples = <double>[];
  double? _lastScore;
  Timer? _hesitationTimer;
  var _startedAtMs = 0;

  int get _level => widget.level.clamp(1, _bridges.length);
  GameLevelInfo get _levelInfo => RiverBridgeLevelsPage.levels[_level - 1];
  _BridgeSpec get _bridge => _bridges[_level - 1];

  String _initialPrompt(L10n l) => l.t(
    'Follow the glowing dot across the bridge!',
    'اتبع النقطة المضيئة عبر الجسر!',
  );

  @override
  void initState() {
    super.initState();
    _scheduleHesitation();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        AppAudioScope.of(context).say(_prompt ?? _initialPrompt(context.l10n));
      }
    });
  }

  @override
  void dispose() {
    _hesitationTimer?.cancel();
    super.dispose();
  }

  void _scheduleHesitation() {
    _hesitationTimer?.cancel();
    _hesitationTimer = Timer(const Duration(seconds: 4), () {
      if (!mounted || _finished || _tracing) return;
      final l = context.l10n;
      setState(
        () => _prompt = l.t(
          'Keep going, champion! Start on the glowing dot.',
          'واصل يا بطل! ابدأ من النقطة المضيئة.',
        ),
      );
      AppAudioScope.of(context)
          .say(l.t('Keep going, champion!', 'واصل يا بطل!'));
    });
  }

  Offset _pointOnBridge(double t) {
    final x = 0.1 + 0.8 * t.clamp(0.0, 1.0);
    return Offset(x, _bridge.yAt(t.clamp(0.0, 1.0)));
  }

  void _handleStart(Offset localPos, Size size) {
    if (_countingDown || _finished || size.isEmpty) return;
    _hesitationTimer?.cancel();
    final l = context.l10n;
    final norm = Offset(localPos.dx / size.width, localPos.dy / size.height);
    final startDot = _pointOnBridge(0);
    if ((norm - startDot).distance > 0.16) {
      setState(
        () => _prompt = l.t(
          'Start at the glowing dot on the left!',
          'ابدأ من النقطة المضيئة على اليسار!',
        ),
      );
      return;
    }
    _startedAtMs = DateTime.now().millisecondsSinceEpoch;
    setState(() {
      _tracing = true;
      _drifting = false;
      _progress = 0.0;
      _currentPoints
        ..clear()
        ..add(norm);
      _offPathSamples.clear();
      _prompt = l.t(
        'Steady hands — keep crossing!',
        'بيد ثابتة — واصل العبور!',
      );
    });
  }

  void _handleUpdate(Offset localPos, Size size) {
    if (!_tracing || _finished || size.isEmpty) return;
    final l = context.l10n;
    final norm = Offset(
      (localPos.dx / size.width).clamp(0.0, 1.0),
      (localPos.dy / size.height).clamp(0.0, 1.0),
    );
    final t = ((norm.dx - 0.1) / 0.8).clamp(0.0, 1.0);
    final expectedY = _bridge.yAt(t);
    final dy = (norm.dy - expectedY).abs();
    _offPathSamples.add(dy);
    _currentPoints.add(norm);

    if (dy > _bridge.maxDrift) {
      // Gentle retry (never harsh red)
      _retries++;
      AppAudioScope.of(context).play(Sfx.oops);
      setState(() {
        _tracing = false;
        _drifting = true;
        _progress = 0.0;
        _currentPoints.clear();
        _prompt = l.t(
          "No worries! Let's try crossing again.",
          'لا بأس! لنجرّب العبور مرة أخرى.',
        );
      });
      _scheduleHesitation();
      return;
    }

    final nextProgress = math.max(_progress, t);
    setState(() {
      _drifting = dy > 0.11;
      _progress = nextProgress;
    });

    if (_progress >= 0.94) {
      _completeRound();
    }
  }

  void _handleEnd() {
    if (!_tracing || _finished) return;
    if (_progress < 0.94) {
      _retries++;
      AppAudioScope.of(context).play(Sfx.oops);
      setState(() {
        _tracing = false;
        _progress = 0.0;
        _currentPoints.clear();
        _prompt = context.l10n.t(
          'Try crossing all the way to the other side!',
          'حاول العبور حتى الجهة الأخرى!',
        );
      });
      _scheduleHesitation();
    }
  }

  Future<void> _completeRound() async {
    _tracing = false;
    final meanErr = _offPathSamples.isEmpty
        ? 0.0
        : _offPathSamples.reduce((a, b) => a + b) / _offPathSamples.length;
    final overall = (1.0 - meanErr / (_bridge.maxDrift * 0.85)).clamp(
      0.25,
      1.0,
    );
    _lastScore = overall;
    final stars = overall >= 0.8 ? 3 : (overall >= 0.55 ? 2 : 1);
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final pts = _currentPoints.isEmpty
        ? const [StrokePoint(0.1, 0.5), StrokePoint(0.9, 0.5, t: 500)]
        : [
            for (var i = 0; i < _currentPoints.length; i++)
              StrokePoint(
                _currentPoints[i].dx,
                _currentPoints[i].dy,
                t: math.max(
                  0,
                  (nowMs - _startedAtMs) *
                      i ~/
                      math.max(1, _currentPoints.length),
                ),
              ),
          ];

    final prevToday = todayActivityCount(
      ref.read(appDataProvider).value?.history ?? History.empty,
    );
    await ref
        .read(appDataProvider.notifier)
        .addAttempt(
          Attempt(
            letter: _levelInfo.id,
            kind: PracticeKind.game,
            stars: stars,
            overall: overall,
            retries: _retries,
            score: {
              'level': _level,
              'overall': overall,
              'stars': stars,
              'movement': overall,
              'position': overall,
            },
            drawing: Drawing([Stroke(pts)]),
          ),
        );

    if (!mounted) return;
    AppAudioScope.of(context).play(Sfx.success);
    setState(() => _finished = true);
    if (prevToday == 2) {
      await showDailyGoalDialog(context);
    }
  }

  void _restart() {
    setState(() {
      _progress = 0.0;
      _tracing = false;
      _drifting = false;
      _retries = 0;
      _finished = false;
      _lastScore = null;
      _currentPoints.clear();
      _offPathSamples.clear();
      _prompt = null;
    });
    _scheduleHesitation();
  }

  @override
  Widget build(BuildContext context) {
    // Keep appDataProvider warm so saving at game completion always persists.
    ref.watch(appDataProvider);
    final l = context.l10n;
    final score = _lastScore ?? 1.0;
    final stars = score >= 0.8 ? 3 : (score >= 0.55 ? 2 : 1);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('Level $_level', 'المستوى $_level')),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 14),
            child: Center(
              child: KhattyPillBadge(
                label: '$_level / ${_bridges.length}',
                background: KhattyColors.pastelSky,
                foreground: KhattyColors.primaryDark,
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_finished)
            GameCelebrationCard(
              title: l.t('Level $_level Complete!', 'أنهيت المستوى $_level!'),
              subtitle: _level < _bridges.length
                  ? l.t(
                      'Level ${_level + 1} is unlocked!',
                      'تم فتح المستوى ${_level + 1}!',
                    )
                  : l.t('You crossed every bridge!', 'عبرت جميع الجسور!'),
              stars: stars,
              onPlayAgain: _restart,
              onDone: () => Navigator.of(context).pop(),
            )
          else
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: _drifting
                            ? KhattyColors.amberSoft
                            : KhattyColors.pastelSky,
                        borderRadius: BorderRadius.circular(KhattyRadii.card),
                      ),
                      child: Row(
                        children: [
                          const QalloumMascot(
                            pose: QalloumPose.wave,
                            height: 44,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _prompt ?? _initialPrompt(l),
                              key: const Key('river-bridge-prompt'),
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    color: KhattyColors.childInk,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final size = Size(
                            constraints.maxWidth,
                            constraints.maxHeight,
                          );
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(
                              KhattyRadii.childCard,
                            ),
                            child: GestureDetector(
                              key: const Key('river-bridge-board'),
                              onPanStart: (d) =>
                                  _handleStart(d.localPosition, size),
                              onPanUpdate: (d) =>
                                  _handleUpdate(d.localPosition, size),
                              onPanEnd: (_) => _handleEnd(),
                              child: CustomPaint(
                                size: size,
                                painter: _RiverBridgePainter(
                                  bridge: _bridge,
                                  progress: _progress,
                                  drifting: _drifting,
                                  trail: List.of(_currentPoints),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (_countingDown)
            GameCountdownOverlay(
              onFinished: () => setState(() => _countingDown = false),
            ),
        ],
      ),
    );
  }
}

class _RiverBridgePainter extends CustomPainter {
  const _RiverBridgePainter({
    required this.bridge,
    required this.progress,
    required this.drifting,
    required this.trail,
  });

  final _BridgeSpec bridge;
  final double progress;
  final bool drifting;
  final List<Offset> trail;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Sky gradient.
    final fullRect = Offset.zero & size;
    canvas.drawRect(
      fullRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [bridge.skyTop, bridge.skyBottom],
        ).createShader(fullRect),
    );

    // Twinkling stars in twilight/night levels.
    if (bridge.lanterns) {
      final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.7);
      for (var i = 0; i < 16; i++) {
        final sx = ((i * 67 + 13) % 96) / 100 * w;
        final sy = ((i * 37 + 9) % 42) / 100 * h;
        canvas.drawCircle(Offset(sx, sy), (i % 2) + 1.5, starPaint);
      }
    }

    // Distant hills.
    final hillPath = Path()
      ..moveTo(0, h * 0.76)
      ..quadraticBezierTo(w * 0.25, h * 0.52, w * 0.55, h * 0.72)
      ..quadraticBezierTo(w * 0.8, h * 0.52, w, h * 0.70)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hillPath, Paint()..color = bridge.hillColor);

    // River water (kept below every bridge curve).
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.74, w, h * 0.26),
      Paint()..color = bridge.waterColor,
    );

    // Bridge path.
    final bridgePath = Path();
    const steps = 80;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final x = (0.1 + 0.8 * t) * w;
      final y = bridge.yAt(t) * h;
      if (i == 0) {
        bridgePath.moveTo(x, y);
      } else {
        bridgePath.lineTo(x, y);
      }
    }

    if (bridge.steppingStones) {
      // Lily-pad stepping stones along the path!
      for (var i = 0; i <= 10; i++) {
        final t = i / 10;
        final p = Offset((0.1 + 0.8 * t) * w, bridge.yAt(t) * h);
        canvas.drawCircle(
          p.translate(0, 3),
          bridge.deckWidth * 0.72,
          Paint()..color = Colors.black.withValues(alpha: 0.14),
        );
        canvas.drawCircle(
          p,
          bridge.deckWidth * 0.72,
          Paint()..color = bridge.deckColor,
        );
        canvas.drawCircle(
          p,
          bridge.deckWidth * 0.45,
          Paint()..color = const Color(0xFF86EFAC),
        );
      }
    } else {
      // Wooden / stone bridge deck with shadow.
      canvas.drawPath(
        bridgePath.shift(const Offset(0, 4)),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = bridge.deckWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        bridgePath,
        Paint()
          ..color = bridge.deckColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = bridge.deckWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // Glowing lanterns along night bridges.
    if (bridge.lanterns) {
      for (var i = 1; i < 8; i++) {
        final t = i / 8;
        final lp = Offset((0.1 + 0.8 * t) * w, bridge.yAt(t) * h - 18);
        canvas.drawCircle(
          lp,
          12,
          Paint()..color = KhattyColors.star.withValues(alpha: 0.28),
        );
        canvas.drawCircle(lp, 4.5, Paint()..color = const Color(0xFFFFE082));
      }
    }

    // Cream center guide line.
    if (!bridge.steppingStones) {
      canvas.drawPath(
        bridgePath,
        Paint()
          ..color = KhattyColors.creamBg.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }

    // Learner's trail
    if (trail.length > 1) {
      final userPath = Path()..moveTo(trail.first.dx * w, trail.first.dy * h);
      for (final p in trail.skip(1)) {
        userPath.lineTo(p.dx * w, p.dy * h);
      }
      canvas.drawPath(
        userPath,
        Paint()
          ..color = drifting ? KhattyColors.amber : KhattyColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // Destination star flag
    final endPt = Offset(0.9 * w, bridge.yAt(1.0) * h);
    canvas.drawCircle(endPt, 18, Paint()..color = KhattyColors.starSoft);
    canvas.drawCircle(endPt, 12, Paint()..color = KhattyColors.star);

    // Glowing active guide dot: sits exactly at start before tracing, then
    // stays slightly ahead of the fingertip while dragging.
    final guideT = trail.isEmpty ? 0.0 : (progress + 0.04).clamp(0.0, 1.0);
    final dot = Offset((0.1 + 0.8 * guideT) * w, bridge.yAt(guideT) * h);
    canvas.drawCircle(
      dot,
      24,
      Paint()..color = KhattyColors.star.withValues(alpha: 0.35),
    );
    canvas.drawCircle(dot, 14, Paint()..color = KhattyColors.star);
    canvas.drawCircle(dot, 6, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_RiverBridgePainter old) =>
      old.bridge != bridge ||
      old.progress != progress ||
      old.drifting != drifting ||
      old.trail.length != trail.length;
}
