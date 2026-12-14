import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/app_audio.dart';
import '../../core/models/history.dart';
import '../../core/models/stroke.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_components.dart';
import '../../core/widgets/khatty_mascot.dart';
import '../progress/practice_plan.dart';
import 'game_shell.dart';

/// Fine-motor continuous path-tracing game matching Figma `S-14` / `S-15`
/// **River Bridge**: trace the glowing golden dot smoothly across 3 bridges
/// without lifting the pen or drifting off the bridge.
class RiverBridgePage extends ConsumerStatefulWidget {
  const RiverBridgePage({super.key, this.showCountdown = false});

  final bool showCountdown;

  static const gameId = 'game-river-bridge';

  @override
  ConsumerState<RiverBridgePage> createState() => _RiverBridgePageState();
}

class _BridgeSpec {
  const _BridgeSpec(this.name, this.yAt);

  final String name;

  /// Normalized y (0..1) for a normalized x in 0.1..0.9.
  final double Function(double t) yAt;
}

class _RiverBridgePageState extends ConsumerState<RiverBridgePage> {
  static final _bridges = <_BridgeSpec>[
    _BridgeSpec('Sunny Arch', (t) => 0.62 - 0.24 * math.sin(t * math.pi)),
    _BridgeSpec('Gentle Wave', (t) => 0.52 - 0.18 * math.sin(t * math.pi * 2)),
    _BridgeSpec(
      'Twin Hills',
      (t) => 0.64 - 0.26 * math.sin(t * math.pi * 2).abs(),
    ),
  ];

  late var _countingDown = widget.showCountdown;
  var _round = 0;
  var _progress = 0.0; // 0..1 along current bridge
  var _tracing = false;
  var _drifting = false;
  var _retries = 0;
  var _finished = false;
  String _prompt = 'Follow the glowing dot across the bridge!';
  final _currentPoints = <Offset>[]; // normalized 0..1
  final _allRoundScores = <double>[];
  final _offPathSamples = <double>[];
  Timer? _hesitationTimer;
  var _startedAtMs = 0;

  _BridgeSpec get _bridge => _bridges[_round];

  @override
  void initState() {
    super.initState();
    _scheduleHesitation();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppAudioScope.of(context).say(_prompt);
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
      setState(
        () => _prompt = 'Keep going, champion! Start on the glowing dot.',
      );
      AppAudioScope.of(context).say('Keep going, champion!');
    });
  }

  Offset _pointOnBridge(double t) {
    final x = 0.1 + 0.8 * t.clamp(0.0, 1.0);
    return Offset(x, _bridge.yAt(t.clamp(0.0, 1.0)));
  }

  void _handleStart(Offset localPos, Size size) {
    if (_countingDown || _finished || size.isEmpty) return;
    _hesitationTimer?.cancel();
    final norm = Offset(localPos.dx / size.width, localPos.dy / size.height);
    final startDot = _pointOnBridge(0);
    if ((norm - startDot).distance > 0.16) {
      setState(() => _prompt = 'Start at the glowing dot on the left!');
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
      _prompt = 'Steady hands — keep crossing!';
    });
  }

  void _handleUpdate(Offset localPos, Size size) {
    if (!_tracing || _finished || size.isEmpty) return;
    final norm = Offset(
      (localPos.dx / size.width).clamp(0.0, 1.0),
      (localPos.dy / size.height).clamp(0.0, 1.0),
    );
    final t = ((norm.dx - 0.1) / 0.8).clamp(0.0, 1.0);
    final expectedY = _bridge.yAt(t);
    final dy = (norm.dy - expectedY).abs();
    _offPathSamples.add(dy);
    _currentPoints.add(norm);

    if (dy > 0.22) {
      // Gentle retry (never harsh red)
      _retries++;
      AppAudioScope.of(context).play(Sfx.oops);
      setState(() {
        _tracing = false;
        _drifting = true;
        _progress = 0.0;
        _currentPoints.clear();
        _prompt = "No worries! Let's try crossing again.";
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
        _prompt = 'Try crossing all the way to the other side!';
      });
      _scheduleHesitation();
    }
  }

  Future<void> _completeRound() async {
    _tracing = false;
    final meanErr = _offPathSamples.isEmpty
        ? 0.0
        : _offPathSamples.reduce((a, b) => a + b) / _offPathSamples.length;
    final steadiness = (1.0 - meanErr / 0.18).clamp(0.25, 1.0);
    _allRoundScores.add(steadiness);
    AppAudioScope.of(context).play(Sfx.star);

    if (_round < _bridges.length - 1) {
      setState(() {
        _round++;
        _progress = 0.0;
        _drifting = false;
        _currentPoints.clear();
        _prompt = 'You crossed the bridge! Ready for ${_bridge.name}?';
      });
      AppAudioScope.of(context).say('You crossed the bridge!');
      _scheduleHesitation();
      return;
    }

    // All 3 bridges complete!
    final overall =
        (_allRoundScores.reduce((a, b) => a + b) / _allRoundScores.length)
            .clamp(0.0, 1.0);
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
            letter: RiverBridgePage.gameId,
            kind: PracticeKind.game,
            stars: stars,
            overall: overall,
            retries: _retries,
            score: {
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
      _round = 0;
      _progress = 0.0;
      _tracing = false;
      _drifting = false;
      _retries = 0;
      _finished = false;
      _allRoundScores.clear();
      _currentPoints.clear();
      _offPathSamples.clear();
      _prompt = 'Follow the glowing dot across the bridge!';
    });
    _scheduleHesitation();
  }

  @override
  Widget build(BuildContext context) {
    // Keep appDataProvider warm so saving at game completion always persists.
    ref.watch(appDataProvider);
    final stars = _allRoundScores.isEmpty
        ? 3
        : ((_allRoundScores.reduce((a, b) => a + b) / _allRoundScores.length) >=
                  0.8
              ? 3
              : 2);

    return Scaffold(
      appBar: AppBar(
        title: const Text('River Bridge'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: KhattyPillBadge(
                label: 'Bridge ${_round + 1} of ${_bridges.length}',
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
              title: 'You crossed every bridge!',
              subtitle:
                  'Steady, smooth strokes helped Qalloum cross all 3 rivers.',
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
                              _prompt,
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

    // Sky
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = KhattyColors.childSky,
    );

    // Distant hills
    final hillPath = Path()
      ..moveTo(0, h * 0.72)
      ..quadraticBezierTo(w * 0.25, h * 0.45, w * 0.55, h * 0.68)
      ..quadraticBezierTo(w * 0.8, h * 0.46, w, h * 0.66)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(hillPath, Paint()..color = KhattyColors.childHill);

    // River water
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.68, w, h * 0.32),
      Paint()..color = KhattyColors.childRiver,
    );

    // Bridge path
    final bridgePath = Path();
    const steps = 60;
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

    // Wooden bridge deck
    canvas.drawPath(
      bridgePath,
      Paint()
        ..color = KhattyColors.childWood
        ..style = PaintingStyle.stroke
        ..strokeWidth = 34
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Cream center guide line
    canvas.drawPath(
      bridgePath,
      Paint()
        ..color = KhattyColors.creamBg.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );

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

    // Glowing active guide dot
    final guideT = (progress + 0.04).clamp(0.0, 1.0);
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
