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
import 'game_shell.dart';

/// Spatial dot-placement game matching Figma `G-08` / `G-09` / `G-10`
/// **Star Constellation**: tap glowing stars in order to light up 3 night-sky
/// constellations, building visual-motor accuracy for dot placement.
class StarConstellationPage extends ConsumerStatefulWidget {
  const StarConstellationPage({super.key, this.showCountdown = false});

  final bool showCountdown;

  static const gameId = 'game-star-constellation';

  @override
  ConsumerState<StarConstellationPage> createState() =>
      _StarConstellationPageState();
}

class _ConstellationSpec {
  const _ConstellationSpec(this.nameEn, this.nameAr, this.stars);

  final String nameEn;
  final String nameAr;
  final List<Offset> stars; // normalized 0..1 coordinates

  String name(L10n l) => l.t(nameEn, nameAr);
}

class _StarConstellationPageState extends ConsumerState<StarConstellationPage> {
  static const _constellations = <_ConstellationSpec>[
    _ConstellationSpec('Smiling Dipper', 'المغرفة المبتسمة', [
      Offset(0.22, 0.56),
      Offset(0.40, 0.68),
      Offset(0.60, 0.68),
      Offset(0.78, 0.52),
    ]),
    _ConstellationSpec('Crown of Stars', 'تاج النجوم', [
      Offset(0.20, 0.64),
      Offset(0.35, 0.36),
      Offset(0.50, 0.56),
      Offset(0.65, 0.36),
      Offset(0.80, 0.64),
    ]),
    _ConstellationSpec('Flying Kite', 'الطائرة الورقية', [
      Offset(0.50, 0.22),
      Offset(0.70, 0.46),
      Offset(0.50, 0.72),
      Offset(0.30, 0.46),
      Offset(0.50, 0.46),
    ]),
  ];

  static const _snapRadius = 0.11;
  static const _nearRadius = 0.22;

  late var _countingDown = widget.showCountdown;
  var _round = 0;
  var _placed = 0;
  var _nearMisses = 0;
  var _finished = false;
  Offset? _lastNearMiss;
  String? _prompt;
  final _accuracies = <double>[];

  _ConstellationSpec get _current => _constellations[_round];

  String _initialPrompt(L10n l) => l.t(
    'Tap the glowing star to place the dot!',
    'اضغط على النجمة المضيئة لوضع النقطة!',
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        AppAudioScope.of(context).say(_prompt ?? _initialPrompt(context.l10n));
      }
    });
  }

  Future<void> _handleTap(Offset localPos, Size size) async {
    if (_countingDown || _finished || size.isEmpty) return;
    final l = context.l10n;
    final norm = Offset(localPos.dx / size.width, localPos.dy / size.height);
    final target = _current.stars[_placed];
    final dist = (norm - target).distance;

    if (dist <= _snapRadius) {
      final accuracy = (1.0 - dist / _snapRadius).clamp(0.4, 1.0);
      _accuracies.add(accuracy);
      AppAudioScope.of(context).play(Sfx.star);

      if (_placed + 1 < _current.stars.length) {
        setState(() {
          _placed++;
          _lastNearMiss = null;
          _prompt = l.t(
            'Awesome! Dot placed — find the next glowing star.',
            'رائع! ابحث عن النجمة المضيئة التالية.',
          );
        });
        return;
      }

      // Constellation finished
      if (_round < _constellations.length - 1) {
        AppAudioScope.of(context).play(Sfx.success);
        setState(() {
          _round++;
          _placed = 0;
          _lastNearMiss = null;
          _prompt = l.t(
            'Amazing! Now light up ${_current.name(l)}.',
            'مذهل! والآن أضئ ${_current.name(l)}.',
          );
        });
        AppAudioScope.of(context).say(
          l.t(
            'Amazing! You completed the constellation!',
            'مذهل! أكملت لوحة النجوم!',
          ),
        );
        return;
      }

      // All constellations complete
      final overall = (_accuracies.reduce((a, b) => a + b) / _accuracies.length)
          .clamp(0.0, 1.0);
      final stars = overall >= 0.78 ? 3 : (overall >= 0.55 ? 2 : 1);
      final prevToday = todayActivityCount(
        ref.read(appDataProvider).value?.history ?? History.empty,
      );
      await ref
          .read(appDataProvider.notifier)
          .addAttempt(
            Attempt(
              letter: StarConstellationPage.gameId,
              kind: PracticeKind.game,
              stars: stars,
              overall: overall,
              retries: _nearMisses,
              score: {
                'overall': overall,
                'stars': stars,
                'looks': overall,
                'position': overall,
              },
              drawing: Drawing([
                Stroke([
                  for (var i = 0; i < _current.stars.length; i++)
                    StrokePoint(
                      _current.stars[i].dx,
                      _current.stars[i].dy,
                      t: i * 120,
                    ),
                ]),
              ]),
            ),
          );
      if (!mounted) return;
      AppAudioScope.of(context).play(Sfx.success);
      setState(() => _finished = true);
      if (prevToday == 2) {
        await showDailyGoalDialog(context);
      }
      return;
    }

    // Near miss or tap away — gentle warm encouragement (never red)
    _nearMisses++;
    AppAudioScope.of(context).play(Sfx.oops);
    setState(() {
      _lastNearMiss = norm;
      _prompt = dist <= _nearRadius
          ? l.t(
              'So close! Tap right on the glowing star.',
              'قريب جداً! اضغط مباشرةً على النجمة المضيئة.',
            )
          : l.t(
              'Look for the bright golden ring and tap inside it.',
              'ابحث عن الحلقة الذهبية المضيئة واضغط بداخلها.',
            );
    });
  }

  void _restart() {
    setState(() {
      _round = 0;
      _placed = 0;
      _nearMisses = 0;
      _finished = false;
      _lastNearMiss = null;
      _accuracies.clear();
      _prompt = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Keep appDataProvider warm so saving at game completion always persists.
    ref.watch(appDataProvider);
    final l = context.l10n;
    final stars = _accuracies.isEmpty
        ? 3
        : ((_accuracies.reduce((a, b) => a + b) / _accuracies.length) >= 0.78
              ? 3
              : 2);

    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('Star Constellation', 'نجوم السماء')),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 14),
            child: Center(
              child: KhattyPillBadge(
                label: l.t(
                  'Sky ${_round + 1} of ${_constellations.length}',
                  'لوحة ${_round + 1} من ${_constellations.length}',
                ),
                background: KhattyColors.pastelLavender,
                foreground: KhattyColors.pastelLavenderStrong,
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
              title: l.t('Constellations complete!', 'أكملت جميع النجوم!'),
              subtitle: l.t(
                'You lit up every star across the night sky.',
                'أضأت كل النجوم في سماء الليل.',
              ),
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
                        color: KhattyColors.pastelLavender,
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
                              key: const Key('constellation-prompt'),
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
                              key: const Key('constellation-board'),
                              onTapDown: (d) =>
                                  _handleTap(d.localPosition, size),
                              child: CustomPaint(
                                size: size,
                                painter: _ConstellationPainter(
                                  spec: _current,
                                  placedCount: _placed,
                                  nearMiss: _lastNearMiss,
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

class _ConstellationPainter extends CustomPainter {
  const _ConstellationPainter({
    required this.spec,
    required this.placedCount,
    this.nearMiss,
  });

  final _ConstellationSpec spec;
  final int placedCount;
  final Offset? nearMiss;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Night sky gradient
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF162742), Color(0xFF233C63)],
        ).createShader(rect),
    );

    // Decorative background twinkle dots
    final bgPaint = Paint()..color = Colors.white.withValues(alpha: 0.25);
    for (var i = 0; i < 18; i++) {
      final sx = ((i * 73 + 19) % 100) / 100 * w;
      final sy = ((i * 41 + 11) % 100) / 100 * h;
      canvas.drawCircle(Offset(sx, sy), (i % 3) + 1.2, bgPaint);
    }

    Offset pt(int i) => Offset(spec.stars[i].dx * w, spec.stars[i].dy * h);

    // Faint constellation guide lines
    final guidePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.2)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < spec.stars.length - 1; i++) {
      canvas.drawLine(pt(i), pt(i + 1), guidePaint);
    }

    // Lit constellation lines between placed stars
    final litLine = Paint()
      ..color = KhattyColors.star
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < placedCount - 1; i++) {
      canvas.drawLine(pt(i), pt(i + 1), litLine);
    }

    // Near-miss gentle warm ripple
    if (nearMiss != null) {
      final nm = Offset(nearMiss!.dx * w, nearMiss!.dy * h);
      canvas.drawCircle(
        nm,
        16,
        Paint()
          ..color = KhattyColors.amber.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }

    // Draw stars
    for (var i = 0; i < spec.stars.length; i++) {
      final center = pt(i);
      final isPlaced = i < placedCount;
      final isActive = i == placedCount;
      if (isActive) {
        canvas.drawCircle(
          center,
          28,
          Paint()..color = KhattyColors.star.withValues(alpha: 0.22),
        );
        canvas.drawCircle(
          center,
          20,
          Paint()
            ..color = KhattyColors.star
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
      }
      _drawStar(
        canvas,
        center,
        isPlaced ? 16 : (isActive ? 14 : 11),
        isPlaced
            ? KhattyColors.star
            : (isActive
                  ? KhattyColors.starSoft
                  : Colors.white.withValues(alpha: 0.35)),
      );
    }
  }

  void _drawStar(Canvas canvas, Offset c, double r, Color color) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.45;
      final angle = (math.pi / 5) * i - math.pi / 2;
      final x = c.dx + rad * math.cos(angle);
      final y = c.dy + rad * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ConstellationPainter old) =>
      old.spec != spec ||
      old.placedCount != placedCount ||
      old.nearMiss != nearMiss;
}
