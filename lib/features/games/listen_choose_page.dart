import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio/app_audio.dart';
import '../../core/i18n/app_language.dart';
import '../../core/i18n/l10n.dart';
import '../../core/models/history.dart';
import '../../core/models/stroke.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_mascot.dart';
import 'game_shell.dart';

/// Audio-visual balloon-popping game (**Listen & Pop**): Qalloum speaks a
/// letter or short word aloud (just the target, e.g. "q" or "dog"), and the
/// child pops the matching floating balloon among look-alike distractors.
class ListenChoosePage extends ConsumerStatefulWidget {
  const ListenChoosePage({super.key});

  static const gameId = 'game-listen-choose';

  @override
  ConsumerState<ListenChoosePage> createState() => _ListenChoosePageState();
}

class _Round {
  const _Round({
    required this.target,
    required this.choices,
    required this.isWord,
  });

  final String target;
  final List<String> choices;
  final bool isWord;
}

class _ListenChoosePageState extends ConsumerState<ListenChoosePage>
    with TickerProviderStateMixin {
  static const _totalRounds = 8;

  static const _enLetterGroups = <List<String>>[
    ['b', 'd', 'p', 'q'],
    ['m', 'n', 'u', 'w'],
    ['c', 'o', 'e', 'a'],
    ['f', 't', 'i', 'l'],
    ['g', 'q', 'p', 'y'],
    ['s', 'z', 'c', 'x'],
  ];

  static const _enWordGroups = <List<String>>[
    ['dog', 'bog', 'dot', 'dig'],
    ['cat', 'hat', 'bat', 'mat'],
    ['sun', 'fun', 'run', 'bun'],
    ['bed', 'bad', 'dad', 'pad'],
  ];

  static const _arLetterGroups = <List<String>>[
    ['ب', 'ت', 'ث', 'ن'],
    ['ج', 'ح', 'خ', 'ع'],
    ['د', 'ذ', 'ر', 'ز'],
    ['س', 'ش', 'ص', 'ض'],
    ['ع', 'غ', 'ف', 'ق'],
    ['ط', 'ظ', 'ص', 'ض'],
  ];

  static const _arWordGroups = <List<String>>[
    ['دار', 'نار', 'دور', 'نور'],
    ['ورد', 'برد', 'ولد', 'يد'],
    ['قمر', 'شمس', 'سمك', 'قلم'],
    ['باب', 'توت', 'موز', 'نور'],
  ];

  static const _balloonPalettes = <(Color body, Color rim, Color text)>[
    (Color(0xFFFF6B8B), Color(0xFFD93B62), Colors.white),
    (Color(0xFF38BDF8), Color(0xFF0284C7), Colors.white),
    (Color(0xFFA78BFA), Color(0xFF7C3AED), Colors.white),
    (Color(0xFFFFB703), Color(0xFFD97706), Color(0xFF1F3A5F)),
  ];

  late final AnimationController _floatCtrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();

  late final AnimationController _popCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  late final AnimationController _pulseCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );

  late final AnimationController _shakeCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  );

  final _rng = math.Random();
  late List<_Round> _rounds;
  var _initialized = false;
  var _roundIdx = 0;
  var _mistakes = 0;
  var _streak = 0;
  var _roundHadMistake = false;
  var _finished = false;
  String? _poppedCorrect;
  String? _shakingChoice;
  final _wrongTapped = <String>{};
  Timer? _advanceTimer;

  _Round get _current => _rounds[_roundIdx];

  int get _stars {
    if (_mistakes <= 1) return 3;
    if (_mistakes <= 4) return 2;
    return 1;
  }

  List<_Round> _buildRounds(AppLanguage lang) {
    final letterGroups = lang.isArabic ? _arLetterGroups : _enLetterGroups;
    final wordGroups = lang.isArabic ? _arWordGroups : _enWordGroups;
    final out = <_Round>[];

    final lPool = List<List<String>>.of(letterGroups)..shuffle(_rng);
    for (var i = 0; i < 5; i++) {
      final group = List<String>.of(lPool[i % lPool.length])..shuffle(_rng);
      final target = group[_rng.nextInt(group.length)];
      out.add(_Round(target: target, choices: group, isWord: false));
    }
    final wPool = List<List<String>>.of(wordGroups)..shuffle(_rng);
    for (var i = 0; i < _totalRounds - 5; i++) {
      final group = List<String>.of(wPool[i % wPool.length])..shuffle(_rng);
      final target = group[_rng.nextInt(group.length)];
      out.add(_Round(target: target, choices: group, isWord: true));
    }
    return out;
  }

  void _speakCurrent() {
    if (!mounted || _finished) return;
    _pulseCtrl.forward(from: 0);
    AppAudioScope.of(context).say(_current.target, force: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final lang =
          ref.read(appDataProvider).value?.current?.language ?? AppLanguage.en;
      _rounds = _buildRounds(lang);
      WidgetsBinding.instance.addPostFrameCallback((_) => _speakCurrent());
    }
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    _floatCtrl.dispose();
    _popCtrl.dispose();
    _pulseCtrl.dispose();
    _shakeCtrl.dispose();
    super.dispose();
  }

  void _onTapChoice(String choice) {
    if (_finished || _poppedCorrect != null || _wrongTapped.contains(choice)) {
      return;
    }
    final audio = AppAudioScope.of(context);
    if (choice == _current.target) {
      audio.play(Sfx.star);
      setState(() {
        _poppedCorrect = choice;
        _streak = _roundHadMistake ? 1 : _streak + 1;
      });
      _popCtrl.forward(from: 0);
      _advanceTimer?.cancel();
      _advanceTimer = Timer(const Duration(milliseconds: 700), _nextRound);
    } else {
      audio.play(Sfx.oops);
      setState(() {
        _mistakes++;
        _streak = 0;
        _roundHadMistake = true;
        _shakingChoice = choice;
        _wrongTapped.add(choice);
      });
      _shakeCtrl.forward(from: 0);
    }
  }

  void _nextRound() {
    if (!mounted) return;
    if (_roundIdx + 1 < _rounds.length) {
      setState(() {
        _roundIdx++;
        _poppedCorrect = null;
        _shakingChoice = null;
        _roundHadMistake = false;
        _wrongTapped.clear();
      });
      _popCtrl.reset();
      _speakCurrent();
      return;
    }

    AppAudioScope.of(context).play(Sfx.success);
    setState(() {
      _finished = true;
      _poppedCorrect = null;
    });
    unawaited(
      ref
          .read(appDataProvider.notifier)
          .addAttempt(
            Attempt(
              letter: ListenChoosePage.gameId,
              kind: PracticeKind.trace,
              stars: _stars,
              overall: _stars / 3,
              score: {'mistakes': _mistakes, 'rounds': _rounds.length},
              drawing: Drawing([
                Stroke(const [StrokePoint(0, 0)]),
              ]),
            ),
          ),
    );
  }

  void _restart() {
    _advanceTimer?.cancel();
    final lang =
        ref.read(appDataProvider).value?.current?.language ?? AppLanguage.en;
    setState(() {
      _rounds = _buildRounds(lang);
      _roundIdx = 0;
      _mistakes = 0;
      _streak = 0;
      _roundHadMistake = false;
      _finished = false;
      _poppedCorrect = null;
      _shakingChoice = null;
      _wrongTapped.clear();
    });
    _popCtrl.reset();
    WidgetsBinding.instance.addPostFrameCallback((_) => _speakCurrent());
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          l.t('Listen & Pop', 'استمع وافقع'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (!_finished && _streak >= 2)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: KhattyColors.amber,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.local_fire_department_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '${_streak}x',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Colors.white,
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
      body: _finished
          ? SafeArea(
              child: GameCelebrationCard(
                title: l.t('Balloon Pop Champion!', 'بطل فرقعة البالونات!'),
                subtitle: l.t(
                  'You popped every matching balloon with Qalloum!',
                  'لقد فرقعت كل البالونات الصحيحة مع قلّوم!',
                ),
                stars: _stars,
                onPlayAgain: _restart,
                onDone: () => Navigator.of(context).pop(),
              ),
            )
          : Stack(
              fit: StackFit.expand,
              children: [
                // Playful animated sky + sun + clouds + rolling hills backdrop.
                AnimatedBuilder(
                  animation: _floatCtrl,
                  builder: (context, _) => CustomPaint(
                    painter: _SkyBackdropPainter(t: _floatCtrl.value),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: Column(
                      children: [
                        // Star progress trail across the top.
                        _StarProgressBar(
                          completed:
                              _roundIdx + (_poppedCorrect != null ? 1 : 0),
                          total: _rounds.length,
                        ),
                        const SizedBox(height: 12),
                        // Qalloum speaker button: tap Qalloum or button to hear!
                        _SpeakerHero(
                          pulse: _pulseCtrl,
                          celebrating: _poppedCorrect != null,
                          label: l.t('Tap to hear', 'اضغط لتسمع'),
                          onTap: _speakCurrent,
                        ),
                        const SizedBox(height: 8),
                        // Floating balloons playfield.
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final size = constraints.biggest;
                              final isWide = size.width >= 680;
                              // Organic staggered balloon centers in the sky.
                              final anchors = isWide
                                  ? const [
                                      Offset(0.16, 0.44),
                                      Offset(0.39, 0.30),
                                      Offset(0.62, 0.46),
                                      Offset(0.84, 0.32),
                                    ]
                                  : const [
                                      Offset(0.27, 0.27),
                                      Offset(0.73, 0.23),
                                      Offset(0.28, 0.68),
                                      Offset(0.72, 0.64),
                                    ];
                              final balloonW = isWide
                                  ? (size.width * 0.19).clamp(120.0, 175.0)
                                  : (size.width * 0.38).clamp(115.0, 165.0);
                              final balloonH = balloonW * 1.28;

                              return AnimatedBuilder(
                                animation: Listenable.merge([
                                  _floatCtrl,
                                  _popCtrl,
                                  _shakeCtrl,
                                ]),
                                builder: (context, _) {
                                  final choices = _current.choices;
                                  return Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      for (var i = 0; i < choices.length; i++)
                                        _PositionedBalloon(
                                          key: Key('listen-choice-$i'),
                                          center: Offset(
                                            anchors[i].dx * size.width,
                                            anchors[i].dy * size.height,
                                          ),
                                          width: balloonW,
                                          height: balloonH,
                                          label: choices[i],
                                          palette: _balloonPalettes[i % 4],
                                          floatPhase:
                                              _floatCtrl.value * 2 * math.pi +
                                              i * 1.55,
                                          popProgress:
                                              _poppedCorrect == choices[i]
                                              ? _popCtrl.value
                                              : 0,
                                          popped: _poppedCorrect == choices[i],
                                          dismissed: _wrongTapped.contains(
                                            choices[i],
                                          ),
                                          shakeOffset:
                                              _shakingChoice == choices[i]
                                              ? math.sin(
                                                      _shakeCtrl.value *
                                                          math.pi *
                                                          4,
                                                    ) *
                                                    10 *
                                                    (1 - _shakeCtrl.value)
                                              : 0,
                                          onTap: () => _onTapChoice(choices[i]),
                                        ),
                                    ],
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _StarProgressBar extends StatelessWidget {
  const _StarProgressBar({required this.completed, required this.total});

  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < total; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: AnimatedScale(
                scale: i < completed ? 1.15 : 0.9,
                duration: const Duration(milliseconds: 220),
                child: Icon(
                  i < completed
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 22,
                  color: i < completed
                      ? KhattyColors.star
                      : KhattyColors.textMuted.withValues(alpha: 0.35),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SpeakerHero extends StatelessWidget {
  const _SpeakerHero({
    required this.pulse,
    required this.celebrating,
    required this.label,
    required this.onTap,
  });

  final Animation<double> pulse;
  final bool celebrating;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const Key('listen-repeat'),
      onTap: onTap,
      child: AnimatedBuilder(
        animation: pulse,
        builder: (context, child) {
          final ringScale = 1.0 + pulse.value * 0.25;
          final ringAlpha = (1.0 - pulse.value).clamp(0.0, 1.0) * 0.45;
          return Stack(
            alignment: Alignment.center,
            children: [
              if (pulse.isAnimating)
                Transform.scale(
                  scale: ringScale,
                  child: Container(
                    width: 220,
                    height: 76,
                    decoration: BoxDecoration(
                      color: KhattyColors.primary.withValues(alpha: ringAlpha),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              child!,
            ],
          );
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 6, 18, 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [
              BoxShadow(
                color: KhattyColors.cardShadow,
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              QalloumMascot(
                pose: celebrating ? QalloumPose.celebrate : QalloumPose.wave,
                height: 58,
              ),
              const SizedBox(width: 10),
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: KhattyColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.volume_up_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: KhattyColors.childInk,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PositionedBalloon extends StatelessWidget {
  const _PositionedBalloon({
    super.key,
    required this.center,
    required this.width,
    required this.height,
    required this.label,
    required this.palette,
    required this.floatPhase,
    required this.popProgress,
    required this.popped,
    required this.dismissed,
    required this.shakeOffset,
    required this.onTap,
  });

  final Offset center;
  final double width;
  final double height;
  final String label;
  final (Color body, Color rim, Color text) palette;
  final double floatPhase;
  final double popProgress;
  final bool popped;
  final bool dismissed;
  final double shakeOffset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bobY = popped || dismissed ? 0.0 : math.sin(floatPhase) * 10;
    final swayAngle = popped || dismissed ? 0.0 : math.cos(floatPhase) * 0.045;
    final left = center.dx - width / 2 + shakeOffset;
    final top = center.dy - height / 2 + bobY;

    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: popped
          ? CustomPaint(
              painter: _PopBurstPainter(
                progress: popProgress,
                color: palette.$1,
              ),
            )
          : Transform.rotate(
              angle: swayAngle,
              child: AnimatedOpacity(
                opacity: dismissed ? 0.32 : 1.0,
                duration: const Duration(milliseconds: 220),
                child: AnimatedScale(
                  scale: dismissed ? 0.85 : 1.0,
                  duration: const Duration(milliseconds: 220),
                  child: GestureDetector(
                    onTap: dismissed ? null : onTap,
                    child: Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _BalloonPainter(
                              body: palette.$1,
                              rim: palette.$2,
                              sway: swayAngle,
                            ),
                          ),
                        ),
                        // Big crisp letter / word centered inside balloon oval.
                        Positioned(
                          top: height * 0.08,
                          bottom: height * 0.28,
                          left: width * 0.12,
                          right: width * 0.12,
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                label,
                                style: Theme.of(context).textTheme.displayMedium
                                    ?.copyWith(
                                      color: palette.$3,
                                      fontWeight: FontWeight.w900,
                                      shadows: [
                                        Shadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.14,
                                          ),
                                          offset: const Offset(0, 2),
                                          blurRadius: 4,
                                        ),
                                      ],
                                    ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _BalloonPainter extends CustomPainter {
  _BalloonPainter({required this.body, required this.rim, required this.sway});

  final Color body;
  final Color rim;
  final double sway;

  @override
  void paint(Canvas canvas, Size size) {
    final ovalRect = Rect.fromLTWH(
      size.width * 0.06,
      size.height * 0.03,
      size.width * 0.88,
      size.height * 0.72,
    );

    // Wavy string hanging down from the knot.
    final knotX = size.width * 0.5;
    final knotY = ovalRect.bottom + 5;
    final stringPath = Path()
      ..moveTo(knotX, knotY)
      ..quadraticBezierTo(
        knotX + 10 + sway * 60,
        knotY + size.height * 0.12,
        knotX - 4,
        size.height * 0.98,
      );
    canvas.drawPath(
      stringPath,
      Paint()
        ..color = KhattyColors.childInk.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );

    // Little triangle knot at bottom of balloon.
    final knot = Path()
      ..moveTo(knotX, ovalRect.bottom - 2)
      ..lineTo(knotX - 7, ovalRect.bottom + 8)
      ..lineTo(knotX + 7, ovalRect.bottom + 8)
      ..close();
    canvas.drawPath(knot, Paint()..color = rim);

    // Soft drop shadow.
    canvas.drawOval(
      ovalRect.shift(const Offset(0, 6)),
      Paint()..color = Colors.black.withValues(alpha: 0.1),
    );

    // Main glossy balloon body with radial shading.
    final gradient = RadialGradient(
      center: const Alignment(-0.35, -0.4),
      radius: 0.95,
      colors: [Color.lerp(body, Colors.white, 0.35)!, body, rim],
      stops: const [0.0, 0.65, 1.0],
    );
    canvas.drawOval(
      ovalRect,
      Paint()..shader = gradient.createShader(ovalRect),
    );

    // Crisp rim outline.
    canvas.drawOval(
      ovalRect,
      Paint()
        ..color = rim.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Glossy specular shine on top-left.
    canvas.save();
    canvas.translate(
      ovalRect.left + ovalRect.width * 0.27,
      ovalRect.top + ovalRect.height * 0.24,
    );
    canvas.rotate(-0.45);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: ovalRect.width * 0.16,
        height: ovalRect.height * 0.24,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.42),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BalloonPainter old) =>
      old.body != body || old.rim != rim || old.sway != sway;
}

class _PopBurstPainter extends CustomPainter {
  _PopBurstPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.4);
    final alpha = (1.0 - progress).clamp(0.0, 1.0);
    final maxR = size.width * 0.62;

    // Expanding pop ring.
    canvas.drawCircle(
      c,
      maxR * (0.3 + progress * 0.7),
      Paint()
        ..color = color.withValues(alpha: alpha * 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6 * (1 - progress),
    );

    // 10 confetti bursts flying outward.
    const colors = [
      KhattyColors.star,
      Color(0xFFFF6B8B),
      Color(0xFF38BDF8),
      Color(0xFF2FB67C),
      Color(0xFFA78BFA),
    ];
    for (var i = 0; i < 10; i++) {
      final a = i * (2 * math.pi / 10) + 0.2;
      final dist = maxR * (0.2 + progress * 0.95);
      final p = c + Offset(math.cos(a) * dist, math.sin(a) * dist);
      final r = (8.0 - progress * 4.0).clamp(2.0, 8.0);
      canvas.drawCircle(
        p,
        r,
        Paint()..color = colors[i % colors.length].withValues(alpha: alpha),
      );
    }

    // Center golden star popping up.
    final starR = 28 * math.sin(math.min(1.0, progress * 1.4) * math.pi * 0.65);
    final starC = c - Offset(0, progress * 18);
    final starPath = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? starR : starR * 0.45;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = starC + Offset(math.cos(a) * rad, math.sin(a) * rad);
      if (i == 0) {
        starPath.moveTo(pt.dx, pt.dy);
      } else {
        starPath.lineTo(pt.dx, pt.dy);
      }
    }
    starPath.close();
    canvas.drawPath(
      starPath,
      Paint()..color = KhattyColors.star.withValues(alpha: alpha),
    );
  }

  @override
  bool shouldRepaint(_PopBurstPainter old) => old.progress != progress;
}

class _SkyBackdropPainter extends CustomPainter {
  _SkyBackdropPainter({required this.t});

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    // Sunny sky gradient.
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF9AD9FF), Color(0xFFD9F2FF), Color(0xFFFFF8EC)],
          stops: [0.0, 0.58, 1.0],
        ).createShader(Offset.zero & size),
    );

    // Warm sun peeking in top-right corner.
    final sunC = Offset(size.width * 0.88, size.height * 0.1);
    canvas.drawCircle(
      sunC,
      54,
      Paint()..color = KhattyColors.star.withValues(alpha: 0.25),
    );
    canvas.drawCircle(sunC, 34, Paint()..color = const Color(0xFFFFD84D));

    // Soft drifting background clouds.
    final drift = math.sin(t * 2 * math.pi) * 16;
    _drawCloud(
      canvas,
      Offset(size.width * 0.16 + drift, size.height * 0.22),
      1.0,
    );
    _drawCloud(
      canvas,
      Offset(size.width * 0.82 - drift, size.height * 0.34),
      0.85,
    );
    _drawCloud(
      canvas,
      Offset(size.width * 0.50 + drift * 0.7, size.height * 0.14),
      0.7,
    );

    // Rolling soft green hills at the bottom.
    final hill1 = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.88)
      ..quadraticBezierTo(
        size.width * 0.28,
        size.height * 0.80,
        size.width * 0.62,
        size.height * 0.90,
      )
      ..quadraticBezierTo(
        size.width * 0.85,
        size.height * 0.96,
        size.width,
        size.height * 0.87,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(hill1, Paint()..color = KhattyColors.childHill);

    final hill2 = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.93)
      ..quadraticBezierTo(
        size.width * 0.55,
        size.height * 0.85,
        size.width,
        size.height * 0.92,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      hill2,
      Paint()..color = KhattyColors.childHillDark.withValues(alpha: 0.75),
    );
  }

  void _drawCloud(Canvas canvas, Offset c, double scale) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.72);
    canvas.drawCircle(c, 22 * scale, p);
    canvas.drawCircle(c + Offset(-20 * scale, 5 * scale), 16 * scale, p);
    canvas.drawCircle(c + Offset(22 * scale, 5 * scale), 17 * scale, p);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: c + Offset(0, 12 * scale),
          width: 62 * scale,
          height: 18 * scale,
        ),
        Radius.circular(9 * scale),
      ),
      p,
    );
  }

  @override
  bool shouldRepaint(_SkyBackdropPainter old) => old.t != t;
}
