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

/// Level map for **Star Constellation**: 4 progressive night-sky shapes.
class StarConstellationLevelsPage extends StatelessWidget {
  const StarConstellationLevelsPage({super.key});

  static const levels = <GameLevelInfo>[
    GameLevelInfo(
      number: 1,
      id: 'game-star-constellation-1',
      titleEn: 'Smiling Dipper',
      titleAr: 'المغرفة المبتسمة',
      subtitleEn: '4 stars',
      subtitleAr: '٤ نجوم',
    ),
    GameLevelInfo(
      number: 2,
      id: 'game-star-constellation-2',
      titleEn: 'Mini Triangle',
      titleAr: 'المثلث الصغير',
      subtitleEn: '4 stars',
      subtitleAr: '٤ نجوم',
    ),
    GameLevelInfo(
      number: 3,
      id: 'game-star-constellation-3',
      titleEn: 'Crown of Stars',
      titleAr: 'تاج النجوم',
      subtitleEn: '5 stars',
      subtitleAr: '٥ نجوم',
    ),
    GameLevelInfo(
      number: 4,
      id: 'game-star-constellation-4',
      titleEn: 'Flying Kite',
      titleAr: 'الطائرة الورقية',
      subtitleEn: '5 stars',
      subtitleAr: '٥ نجوم',
    ),
    GameLevelInfo(
      number: 5,
      id: 'game-star-constellation-5',
      titleEn: 'Big Compass',
      titleAr: 'البوصلة الكبرى',
      subtitleEn: '6 stars',
      subtitleAr: '٦ نجوم',
    ),
    GameLevelInfo(
      number: 6,
      id: 'game-star-constellation-6',
      titleEn: 'Star Boat',
      titleAr: 'قارب النجوم',
      subtitleEn: '6 stars',
      subtitleAr: '٦ نجوم',
    ),
    GameLevelInfo(
      number: 7,
      id: 'game-star-constellation-7',
      titleEn: 'Magic Arrow',
      titleAr: 'السهم السحري',
      subtitleEn: '7 stars',
      subtitleAr: '٧ نجوم',
    ),
    GameLevelInfo(
      number: 8,
      id: 'game-star-constellation-8',
      titleEn: 'Galaxy Spiral',
      titleAr: 'حلزون المجرة',
      subtitleEn: '8 stars',
      subtitleAr: '٨ نجوم',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return GameLevelsPage(
      title: l.t('Star Constellation', 'نجوم السماء'),
      subtitle: l.t(
        'Light up all 4 constellations in the night sky!',
        'أضئ جميع اللوحات النجمية الأربع!',
      ),
      accentColor: KhattyColors.pastelLavenderStrong,
      bannerBackground: KhattyColors.pastelLavender,
      levels: levels,
      levelBuilder: (n) => StarConstellationPage(level: n),
      benefits: const [
        GameBenefit(
          icon: Icons.my_location_rounded,
          titleEn: 'Spatial Accuracy',
          titleAr: 'الدقّة المكانية',
          detailEn:
              'Trains placing dots and letters accurately on the writing line.',
          detailAr: 'يدرّب على وضع النقاط والحروف بدقّة على السطر.',
        ),
        GameBenefit(
          icon: Icons.visibility_outlined,
          titleEn: 'Visual-Motor Integration',
          titleAr: 'التكامل البصري الحركي',
          detailEn: 'Links eye tracking to precise tap timing and placement.',
          detailAr: 'يربط بين تتبّع العين ودقّة لمس الهدف.',
        ),
        GameBenefit(
          icon: Icons.format_list_numbered_rounded,
          titleEn: 'Sequence Following',
          titleAr: 'اتّباع التسلسل',
          detailEn: 'Supports multi-step stroke order in letters and words.',
          detailAr: 'يدعم تذكّر ترتيب الخطوات في الحروف والكلمات.',
        ),
      ],
    );
  }
}

/// Spatial dot-placement game matching Figma `G-08` / `G-09` / `G-10`
/// **Star Constellation**: tap glowing stars in order to light up a night-sky
/// constellation, building visual-motor accuracy for dot placement.
class StarConstellationPage extends ConsumerStatefulWidget {
  const StarConstellationPage({
    super.key,
    this.level = 1,
    this.showCountdown = false,
  });

  /// 1-based level (1..4).
  final int level;
  final bool showCountdown;

  static const gameId = 'game-star-constellation';

  @override
  ConsumerState<StarConstellationPage> createState() =>
      _StarConstellationPageState();
}

class _ConstellationSpec {
  const _ConstellationSpec({
    required this.snapRadius,
    required this.stars,
    required this.skyTop,
    required this.skyBottom,
    required this.lineColor,
    this.hideGuides = false,
    this.driftAmp = 0.0,
    this.rainbowLines = false,
  });

  final double snapRadius;
  final List<Offset> stars; // normalized 0..1 coordinates
  final Color skyTop;
  final Color skyBottom;
  final Color lineColor;
  final bool hideGuides;
  final double driftAmp;
  final bool rainbowLines;
}

class _StarConstellationPageState extends ConsumerState<StarConstellationPage>
    with SingleTickerProviderStateMixin {
  static const _constellations = <_ConstellationSpec>[
    // L1: classic dipper (static, crisp night sky)
    _ConstellationSpec(
      snapRadius: 0.125,
      skyTop: Color(0xFF162742),
      skyBottom: Color(0xFF233C63),
      lineColor: KhattyColors.star,
      stars: [
        Offset(0.22, 0.56),
        Offset(0.40, 0.68),
        Offset(0.60, 0.68),
        Offset(0.78, 0.52),
      ],
    ),
    // L2: house in aurora teal sky
    _ConstellationSpec(
      snapRadius: 0.118,
      skyTop: Color(0xFF0F3D3E),
      skyBottom: Color(0xFF1E6068),
      lineColor: Color(0xFF6EE7B7),
      stars: [
        Offset(0.26, 0.72),
        Offset(0.26, 0.44),
        Offset(0.50, 0.22),
        Offset(0.74, 0.44),
        Offset(0.74, 0.72),
      ],
    ),
    // L3: glowing heart in rose twilight
    _ConstellationSpec(
      snapRadius: 0.11,
      skyTop: Color(0xFF3B1539),
      skyBottom: Color(0xFF702459),
      lineColor: Color(0xFFF9A8D4),
      stars: [
        Offset(0.50, 0.76),
        Offset(0.24, 0.50),
        Offset(0.32, 0.28),
        Offset(0.50, 0.40),
        Offset(0.68, 0.28),
        Offset(0.76, 0.50),
      ],
    ),
    // L4: hidden guide lines (crown) — pure spatial tapping!
    _ConstellationSpec(
      snapRadius: 0.105,
      skyTop: Color(0xFF1E1B4B),
      skyBottom: Color(0xFF3730A3),
      lineColor: Color(0xFFFDE047),
      hideGuides: true,
      stars: [
        Offset(0.20, 0.66),
        Offset(0.34, 0.34),
        Offset(0.50, 0.54),
        Offset(0.66, 0.34),
        Offset(0.80, 0.66),
      ],
    ),
    // L5: drifting floating stars!
    _ConstellationSpec(
      snapRadius: 0.105,
      skyTop: Color(0xFF0C4A6E),
      skyBottom: Color(0xFF0369A1),
      lineColor: Color(0xFF7DD3FC),
      driftAmp: 0.045,
      stars: [
        Offset(0.50, 0.22),
        Offset(0.72, 0.46),
        Offset(0.50, 0.72),
        Offset(0.28, 0.46),
        Offset(0.50, 0.46),
      ],
    ),
    // L6: rocket launch in sunset indigo
    _ConstellationSpec(
      snapRadius: 0.098,
      skyTop: Color(0xFF311042),
      skyBottom: Color(0xFF881337),
      lineColor: Color(0xFFFDBA74),
      stars: [
        Offset(0.50, 0.16),
        Offset(0.66, 0.42),
        Offset(0.66, 0.70),
        Offset(0.50, 0.80),
        Offset(0.34, 0.70),
        Offset(0.34, 0.42),
      ],
    ),
    // L7: hidden lines + drifting stars!
    _ConstellationSpec(
      snapRadius: 0.094,
      skyTop: Color(0xFF0F172A),
      skyBottom: Color(0xFF1E3A8A),
      lineColor: Color(0xFFA78BFA),
      hideGuides: true,
      driftAmp: 0.05,
      stars: [
        Offset(0.20, 0.50),
        Offset(0.56, 0.50),
        Offset(0.56, 0.26),
        Offset(0.82, 0.50),
        Offset(0.56, 0.74),
        Offset(0.36, 0.62),
      ],
    ),
    // L8: galaxy spiral — drifting + hidden lines + rainbow stardust!
    _ConstellationSpec(
      snapRadius: 0.09,
      skyTop: Color(0xFF090D16),
      skyBottom: Color(0xFF3B0764),
      lineColor: KhattyColors.star,
      hideGuides: true,
      driftAmp: 0.035,
      rainbowLines: true,
      stars: [
        Offset(0.50, 0.50),
        Offset(0.62, 0.42),
        Offset(0.66, 0.60),
        Offset(0.42, 0.66),
        Offset(0.28, 0.46),
        Offset(0.46, 0.24),
        Offset(0.74, 0.28),
        Offset(0.82, 0.62),
      ],
    ),
  ];

  static const _nearRadius = 0.22;

  late final AnimationController _driftCtrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  late var _countingDown = widget.showCountdown;
  var _placed = 0;
  var _nearMisses = 0;
  var _finished = false;
  Offset? _lastNearMiss;
  String? _prompt;
  final _accuracies = <double>[];

  int get _level => widget.level.clamp(1, _constellations.length);
  GameLevelInfo get _levelInfo =>
      StarConstellationLevelsPage.levels[_level - 1];
  _ConstellationSpec get _current => _constellations[_level - 1];

  Offset _starNorm(int i) {
    final base = _current.stars[i];
    if (_current.driftAmp == 0) return base;
    final phase = _driftCtrl.value * 2 * math.pi + i * 1.4;
    return Offset(
      (base.dx + math.cos(phase) * _current.driftAmp).clamp(0.12, 0.88),
      (base.dy + math.sin(phase) * _current.driftAmp * 0.8).clamp(0.14, 0.86),
    );
  }

  String _initialPrompt(L10n l) => _current.driftAmp > 0
      ? l.t(
          'Catch the drifting glowing star!',
          'اصطد النجمة المضيئة المتحرّكة!',
        )
      : _current.hideGuides
      ? l.t(
          'No lines this time — find the glowing star!',
          'بلا خطوط هذه المرة — ابحث عن النجمة المضيئة!',
        )
      : l.t(
          'Tap the glowing star to place the dot!',
          'اضغط على النجمة المضيئة لوضع النقطة!',
        );

  @override
  void initState() {
    super.initState();
    if (_current.driftAmp > 0) {
      _driftCtrl.repeat();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        AppAudioScope.of(context).say(_prompt ?? _initialPrompt(context.l10n));
      }
    });
  }

  @override
  void dispose() {
    _driftCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleTap(Offset localPos, Size size) async {
    if (_countingDown || _finished || size.isEmpty) return;
    final l = context.l10n;
    final norm = Offset(localPos.dx / size.width, localPos.dy / size.height);
    final target = _starNorm(_placed);
    final dist = (norm - target).distance;

    final snapRadius = _current.snapRadius;
    if (dist <= snapRadius) {
      final accuracy = (1.0 - dist / snapRadius).clamp(0.4, 1.0);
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

      // Constellation level complete!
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
              letter: _levelInfo.id,
              kind: PracticeKind.game,
              stars: stars,
              overall: overall,
              retries: _nearMisses,
              score: {
                'level': _level,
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
        title: Text(l.t('Level $_level', 'المستوى $_level')),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 14),
            child: Center(
              child: KhattyPillBadge(
                label: '$_level / ${_constellations.length}',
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
              title: l.t('Level $_level Complete!', 'أنهيت المستوى $_level!'),
              subtitle: _level < _constellations.length
                  ? l.t(
                      'Level ${_level + 1} is unlocked!',
                      'تم فتح المستوى ${_level + 1}!',
                    )
                  : l.t(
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
                              child: AnimatedBuilder(
                                animation: _driftCtrl,
                                builder: (context, _) => CustomPaint(
                                  size: size,
                                  painter: _ConstellationPainter(
                                    spec: _current,
                                    placedCount: _placed,
                                    driftPhase: _driftCtrl.value,
                                    nearMiss: _lastNearMiss,
                                  ),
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
    this.driftPhase = 0.0,
    this.nearMiss,
  });

  final _ConstellationSpec spec;
  final int placedCount;
  final double driftPhase;
  final Offset? nearMiss;

  static const _rainbow = [
    Color(0xFFFF6B8B),
    Color(0xFFFFB703),
    Color(0xFF34D399),
    Color(0xFF38BDF8),
    Color(0xFFA78BFA),
    Color(0xFFF472B6),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Themed sky gradient.
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [spec.skyTop, spec.skyBottom],
        ).createShader(rect),
    );

    // Decorative background twinkle dots.
    final bgPaint = Paint()..color = Colors.white.withValues(alpha: 0.28);
    for (var i = 0; i < 22; i++) {
      final sx = ((i * 73 + 19) % 100) / 100 * w;
      final sy = ((i * 41 + 11) % 100) / 100 * h;
      canvas.drawCircle(Offset(sx, sy), (i % 3) + 1.2, bgPaint);
    }

    Offset pt(int i) {
      final base = spec.stars[i];
      if (spec.driftAmp == 0) return Offset(base.dx * w, base.dy * h);
      final ph = driftPhase * 2 * math.pi + i * 1.4;
      final nx = (base.dx + math.cos(ph) * spec.driftAmp).clamp(0.12, 0.88);
      final ny = (base.dy + math.sin(ph) * spec.driftAmp * 0.8).clamp(
        0.14,
        0.86,
      );
      return Offset(nx * w, ny * h);
    }

    // Faint constellation guide lines (hidden on memory/challenge levels).
    if (!spec.hideGuides) {
      final guidePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke;
      for (var i = 0; i < spec.stars.length - 1; i++) {
        canvas.drawLine(pt(i), pt(i + 1), guidePaint);
      }
    }

    // Lit constellation lines between placed stars.
    for (var i = 0; i < placedCount - 1; i++) {
      canvas.drawLine(
        pt(i),
        pt(i + 1),
        Paint()
          ..color = spec.rainbowLines
              ? _rainbow[i % _rainbow.length]
              : spec.lineColor
          ..strokeWidth = 4.5
          ..strokeCap = StrokeCap.round,
      );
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
      old.driftPhase != driftPhase ||
      old.nearMiss != nearMiss;
}
