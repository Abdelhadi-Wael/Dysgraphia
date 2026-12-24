import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_litert/flutter_litert.dart' show CoverFitTransform;
import 'package:material_ui/material_ui.dart';

import '../../core/audio/app_audio.dart';
import '../../core/i18n/l10n.dart';
import '../../core/models/history.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/fit_or_scroll.dart';
import '../../core/widgets/khatty_components.dart';
import '../../core/widgets/khatty_mascot.dart';
import '../games/game_levels_page.dart';
import 'finger_game.dart';
import 'hand_frame.dart';
import 'hand_source.dart';
import 'pinch_detector.dart';

Color fingerColor(Finger f) => Color(f.argb);

String _cap(String s) => s[0].toUpperCase() + s.substring(1);

enum _Phase { setup, starting, playing, done, problem }

/// Pinch It: touch the thumb to the finger shown, as fast and as accurately
/// as you can, while the front camera follows the hand on device.
class FingerGamePage extends StatefulWidget {
  const FingerGamePage({
    super.key,
    this.source,
    this.onFinished,
    this.bestScore,
  });

  /// Makes the hand source when a round starts; the camera by default.
  final HandSource Function()? source;

  /// Receives every finished round, e.g. to save it.
  final void Function(FingerGameRecord record)? onFinished;

  /// Best earlier score with the given settings, to show at the end.
  final int? Function(GameSettings settings)? bestScore;

  @override
  State<FingerGamePage> createState() => _FingerGamePageState();
}

class _FingerGamePageState extends State<FingerGamePage>
    with SingleTickerProviderStateMixin {
  var _phase = _Phase.setup;
  var _settings = const GameSettings();
  HandSourceProblem? _problem;

  HandSource? _source;
  StreamSubscription<HandFrame>? _sub;
  FingerGame? _game;
  final _detector = PinchDetector();
  HandFrame? _lastFrame;
  int? _bestBefore;

  /// Shakes the target after a wrong finger.
  late final _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  /// Briefly true after a hit, to flash the target.
  var _flash = false;

  @override
  void dispose() {
    _shake.dispose();
    _end();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _phase = _Phase.starting);
    _bestBefore = widget.bestScore?.call(_settings);
    final source = (widget.source ?? CameraHandSource.new)();
    try {
      await source.start();
    } on HandSourceException catch (e) {
      await source.stop();
      if (!mounted) return;
      setState(() {
        _phase = _Phase.problem;
        _problem = e.problem;
      });
      return;
    }
    if (!mounted) {
      await source.stop();
      return;
    }
    _source = source;
    _detector.reset();
    _game = FingerGame(_settings);
    _sub = source.frames.listen(_onFrame);
    setState(() => _phase = _Phase.playing);
    _sayTarget();
  }

  String _fingerName(Finger f, L10n l) => switch (f) {
    Finger.pointer => l.t('pointer finger', 'السبابة'),
    Finger.middle => l.t('middle finger', 'الوسطى'),
    Finger.ring => l.t('ring finger', 'البنصر'),
    Finger.pinky => l.t('little finger', 'الخنصر'),
  };

  String _patternLabel(PinchPattern p, L10n l) => switch (p) {
    PinchPattern.inOrder => l.t(p.label, 'بالترتيب'),
    PinchPattern.thereAndBack => l.t(p.label, 'ذهاباً وإياباً'),
    PinchPattern.mixed => l.t(p.label, 'عشوائي'),
  };

  String _patternDesc(PinchPattern p, L10n l) => switch (p) {
    PinchPattern.inOrder => l.t(
      p.description,
      'السبابة ← الخنصر، مراراً وتكراراً',
    ),
    PinchPattern.thereAndBack => l.t(
      p.description,
      'السبابة ← الخنصر ← السبابة',
    ),
    PinchPattern.mixed => l.t(
      p.description,
      'أي إصبع، ولا يتكرر مرتين متتاليتين',
    ),
  };

  String _speedLabel(GameSpeed s, L10n l) => switch (s) {
    GameSpeed.slow => l.t(s.label, 'بطيء'),
    GameSpeed.medium => l.t(s.label, 'متوسط'),
    GameSpeed.fast => l.t(s.label, 'سريع'),
  };

  void _sayTarget() {
    final g = _game;
    if (g != null && mounted) {
      AppAudioScope.of(context).say(_fingerName(g.target, context.l10n));
    }
  }

  void _onFrame(HandFrame frame) {
    final game = _game;
    if (game == null || _phase != _Phase.playing) return;
    final audio = AppAudioScope.of(context);
    for (final e in _detector.add(frame)) {
      if (e is PinchStart) {
        switch (game.pinch(e.finger)) {
          case GameEvent.hit:
            audio.play(Sfx.star);
            _flash = true;
            Future.delayed(const Duration(milliseconds: 250), () {
              if (mounted) setState(() => _flash = false);
            });
            _sayTarget();
          case GameEvent.wrong:
            _shake.forward(from: 0);
          default:
        }
      }
    }
    final event = game.tick(frame.time, handSeen: frame.hasHand);
    if (event == GameEvent.missed) _sayTarget();
    if (event == GameEvent.finished) {
      _finish();
      return;
    }
    setState(() => _lastFrame = frame);
  }

  void _finish() {
    final g = _game!;
    final record = FingerGameRecord(
      pattern: _settings.pattern.name,
      speed: _settings.speed.name,
      seconds: _settings.length.inSeconds,
      hits: g.hits,
      wrong: g.wrongs,
      missed: g.misses,
      reactionMs: g.averageReaction?.inMilliseconds,
    );
    widget.onFinished?.call(record);
    _end();
    setState(() => _phase = _Phase.done);
    final audio = AppAudioScope.of(context);
    final l = context.l10n;
    audio.play(Sfx.success);
    final best = _bestBefore;
    audio.say(
      best != null && g.hits > best
          ? l.t(
              'New best! You caught ${g.hits}.',
              'رقم قياسي جديد! أصبت ${g.hits}.',
            )
          : l.t('Well done! You caught ${g.hits}.', 'أحسنت! أصبت ${g.hits}.'),
    );
  }

  /// Stops the camera; frames are never kept.
  void _end() {
    _sub?.cancel();
    _sub = null;
    _source?.stop();
    _source = null;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('Pinch It', 'اقرصها')),
        actions: [
          IconButton(
            key: const Key('game-benefits-button'),
            tooltip: l.t('Benefits of this game', 'فوائد هذه اللعبة'),
            icon: const Icon(Icons.info_outline_rounded),
            onPressed: () => showGameBenefitsSheet(
              context,
              title: l.t('Pinch It', 'اقرصها'),
              accentColor: KhattyColors.amber,
              bannerBackground: KhattyColors.starSoft,
              benefits: const [
                GameBenefit(
                  icon: Icons.back_hand_outlined,
                  titleEn: 'Finger Isolation',
                  titleAr: 'عزل الأصابع',
                  detailEn: 'Trains each finger to move independently for a tripod grip.',
                  detailAr:
                      'يدرّب كل إصبع على الحركة المنفصلة لمسكة القلم الصحيحة.',
                ),
                GameBenefit(
                  icon: Icons.fitness_center_rounded,
                  titleEn: 'Hand Strength',
                  titleAr: 'قوّة اليد',
                  detailEn: 'Pinching warms up hand muscles and reduces writing fatigue.',
                  detailAr: 'يحمّي عضلات اليد ويقلّل التعب أثناء الكتابة.',
                ),
                GameBenefit(
                  icon: Icons.bolt_rounded,
                  titleEn: 'Reaction & Rhythm',
                  titleAr: 'سرعة الاستجابة',
                  detailEn: 'Builds smooth timing between visual cues and finger taps.',
                  detailAr: 'يقوّي التوافق السريع بين الإشارات البصرية وحركة الأصابع.',
                ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(pagePadding(context)),
          child: switch (_phase) {
            _Phase.setup => _setup(),
            _Phase.starting => const Center(child: CircularProgressIndicator()),
            _Phase.playing => _playing(),
            _Phase.done => _done(),
            _Phase.problem => _problemView(),
          },
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- setup

  Widget _setup() {
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    Widget label(String s) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        s,
        style: text.titleSmall?.copyWith(
          color: KhattyColors.childInk,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            KhattyPastelCard(
              background: KhattyColors.starSoft,
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  const SizedBox(width: 92, height: 92, child: HandPicture()),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.t(
                            'Touch your thumb to the finger with the same colour.',
                            'المس إبهامك بالإصبع الذي يحمل نفس اللّون.',
                          ),
                          style: text.titleMedium?.copyWith(
                            color: KhattyColors.childInk,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l.t(
                            'Hold your hand up in front of the screen, palm towards it. '
                                'The camera watches your hand; nothing is recorded.',
                            'ارفع يدك أمام الشاشة وكفّك نحوها. تتابع الكاميرا يدك فقط ولا يتم تسجيل أي شيء.',
                          ),
                          style: text.bodySmall?.copyWith(
                            color: KhattyColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            KhattyPastelCard(
              background: KhattyColors.surfaceCard,
              borderColor: KhattyColors.surfaceBorder,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  label(l.t('Pattern', 'النمط')),
                  SegmentedButton<PinchPattern>(
                    key: const Key('pattern'),
                    showSelectedIcon: false,
                    segments: [
                      for (final p in PinchPattern.values)
                        ButtonSegment(
                          value: p,
                          label: Text(_patternLabel(p, l)),
                        ),
                    ],
                    selected: {_settings.pattern},
                    onSelectionChanged: (s) => setState(
                      () => _settings = _settings.copyWith(pattern: s.single),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      _patternDesc(_settings.pattern, l),
                      style: text.bodySmall?.copyWith(
                        color: KhattyColors.textMuted,
                      ),
                    ),
                  ),
                  label(l.t('Speed', 'السرعة')),
                  SegmentedButton<GameSpeed>(
                    showSelectedIcon: false,
                    segments: [
                      for (final s in GameSpeed.values)
                        ButtonSegment(value: s, label: Text(_speedLabel(s, l))),
                    ],
                    selected: {_settings.speed},
                    onSelectionChanged: (s) => setState(
                      () => _settings = _settings.copyWith(speed: s.single),
                    ),
                  ),
                  label(l.t('Length', 'المدة')),
                  SegmentedButton<Duration>(
                    showSelectedIcon: false,
                    segments: [
                      for (final d in GameSettings.lengths)
                        ButtonSegment(
                          value: d,
                          label: Text(
                            l.t('${d.inSeconds} s', '${d.inSeconds} ث'),
                          ),
                        ),
                    ],
                    selected: {_settings.length},
                    onSelectionChanged: (s) => setState(
                      () => _settings = _settings.copyWith(length: s.single),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _start,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
              ),
              icon: const Icon(Icons.videocam_outlined),
              label: Text(l.start),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------- playing

  Widget _playing() {
    final game = _game!;
    final source = _source!;
    final hasHand = _lastFrame?.hasHand ?? false;
    final camera = ClipRRect(
      borderRadius: BorderRadius.circular(KhattyRadii.childCard),
      child: ColoredBox(
        color: Colors.black,
        child: ValueListenableBuilder<Size?>(
          valueListenable: source.imageSize,
          builder: (context, size, _) => Stack(
            fit: StackFit.expand,
            children: [
              if (source.preview() case final preview? when size != null)
                FittedBox(
                  fit: BoxFit.cover,
                  clipBehavior: Clip.hardEdge,
                  child: SizedBox(
                    width: size.width,
                    height: size.height,
                    child: preview,
                  ),
                ),
              if (size != null)
                CustomPaint(
                  painter: _HandOverlay(
                    frame: _lastFrame,
                    imageSize: size,
                    mirror: source.mirrored,
                    target: game.target,
                    pinched: _detector.pinched,
                  ),
                ),
              if (!hasHand)
                Center(
                  child: Container(
                    key: const Key('show-hand'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: KhattyColors.childInk.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(KhattyRadii.card),
                    ),
                    child: Text(
                      context.l10n.t(
                        'Show your hand',
                        'أظهر يدك أمام الكاميرا',
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    final panel = _targetPanel(game);
    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth > box.maxHeight;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _statusBar(game),
            const SizedBox(height: 10),
            Expanded(
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: camera),
                        const SizedBox(width: 12),
                        SizedBox(width: box.maxWidth * 0.35, child: panel),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: camera),
                        const SizedBox(height: 12),
                        SizedBox(height: box.maxHeight * 0.3, child: panel),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _statusBar(FingerGame game) {
    final text = Theme.of(context).textTheme;
    final left = game.settings.length - game.played;
    return KhattyPastelCard(
      background: KhattyColors.surfaceCard,
      borderColor: KhattyColors.surfaceBorder,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined, color: KhattyColors.primary),
          const SizedBox(width: 6),
          Text(
            context.l10n.t(
              '${(left.inMilliseconds / 1000).ceil()} s',
              '${(left.inMilliseconds / 1000).ceil()} ث',
            ),
            style: text.titleMedium?.copyWith(
              color: KhattyColors.childInk,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: LinearProgressIndicator(
              value:
                  game.played.inMilliseconds /
                  game.settings.length.inMilliseconds,
              minHeight: 8,
              backgroundColor: KhattyColors.primarySoft,
              color: KhattyColors.primary,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 12),
          const Icon(Icons.star_rounded, color: KhattyColors.amber),
          const SizedBox(width: 4),
          Text(
            '${game.hits}',
            key: const Key('score'),
            style: text.titleLarge?.copyWith(
              color: KhattyColors.childInk,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  /// The finger to pinch now: a big circle in its colour, with a ring that
  /// runs down as its time passes.
  Widget _targetPanel(FingerGame game) {
    final color = fingerColor(game.target);
    final text = Theme.of(context).textTheme;
    return KhattyPastelCard(
      background: KhattyColors.surfaceCard,
      borderColor: KhattyColors.surfaceBorder,
      padding: const EdgeInsets.all(12),
      child: LayoutBuilder(
        builder: (context, box) {
          final d = math.max(
            40.0,
            math.min(box.maxWidth * 0.6, box.maxHeight - 56),
          );
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedBuilder(
                animation: _shake,
                builder: (context, child) => Transform.translate(
                  offset: Offset(
                    math.sin(_shake.value * math.pi * 6) *
                        12 *
                        (1 - _shake.value),
                    0,
                  ),
                  child: child,
                ),
                child: SizedBox(
                  key: Key('target-${game.target.name}'),
                  width: d,
                  height: d,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: game.targetTimeLeft.clamp(0.0, 1.0),
                        strokeWidth: 8,
                        color: color,
                        backgroundColor: color.withValues(alpha: 0.2),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _flash ? Colors.white : color,
                            border: Border.all(color: color, width: 4),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _cap(_fingerName(game.target, context.l10n)),
                style: text.titleLarge?.copyWith(
                  color: KhattyColors.childInk,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          );
        },
      ),
    );
  }

  // ----------------------------------------------------------------- done

  Widget _done() {
    final g = _game!;
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    final best = _bestBefore;
    final reaction = g.averageReaction;
    return FitOrScroll(
      minHeight: 380,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: KhattyPastelCard(
            background: KhattyColors.starSoft,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const QalloumMascot(pose: QalloumPose.celebrate, height: 88),
                const SizedBox(height: 10),
                Text(
                  best != null && g.hits > best
                      ? l.t('New best!', 'رقم قياسي جديد!')
                      : l.t('Well done!', 'أحسنت!'),
                  style: text.headlineMedium?.copyWith(
                    color: KhattyColors.childInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: KhattyColors.amber,
                      size: 46,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${g.hits}',
                      key: const Key('final-score'),
                      style: text.displaySmall?.copyWith(
                        color: KhattyColors.childInk,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    KhattyPillBadge(
                      label: l.t(
                        'Wrong finger: ${g.wrongs}',
                        'إصبع خاطئ: ${g.wrongs}',
                      ),
                      background: KhattyColors.surfaceCard,
                      foreground: KhattyColors.childInk,
                    ),
                    KhattyPillBadge(
                      label: l.t('Missed: ${g.misses}', 'فاتت: ${g.misses}'),
                      background: KhattyColors.surfaceCard,
                      foreground: KhattyColors.childInk,
                    ),
                    KhattyPillBadge(
                      label: l.t(
                        'Accuracy: ${(g.accuracy * 100).round()}%',
                        'الدقّة: ${(g.accuracy * 100).round()}%',
                      ),
                      background: KhattyColors.surfaceCard,
                      foreground: KhattyColors.childInk,
                    ),
                    if (reaction != null)
                      KhattyPillBadge(
                        label: l.t(
                          'Average time: '
                              '${(reaction.inMilliseconds / 1000).toStringAsFixed(1)} s',
                          'متوسط الزمن: '
                              '${(reaction.inMilliseconds / 1000).toStringAsFixed(1)} ث',
                        ),
                        background: KhattyColors.surfaceCard,
                        foreground: KhattyColors.childInk,
                      ),
                    if (best != null)
                      KhattyPillBadge(
                        label: l.t(
                          'Best before: $best',
                          'أفضل رقم سابق: $best',
                        ),
                        background: KhattyColors.surfaceCard,
                        foreground: KhattyColors.childInk,
                      ),
                  ],
                ),
                const SizedBox(height: 22),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => setState(() => _phase = _Phase.setup),
                      icon: const Icon(Icons.tune),
                      label: Text(l.settings),
                    ),
                    FilledButton.icon(
                      onPressed: _start,
                      icon: const Icon(Icons.replay),
                      label: Text(l.playAgain),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _problemView() {
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    final (title, detail) = switch (_problem!) {
      HandSourceProblem.unsupported => (
        l.t(
          'This game needs a phone or tablet',
          'تحتاج هذه اللعبة إلى هاتف أو جهاز لوحي',
        ),
        l.t(
          'It uses the front camera to follow your hand. Try it on an '
              'Android or iOS device.',
          'تستخدم الكاميرا الأمامية لمتابعة يدك. جرّبها على جهاز Android أو iOS.',
        ),
      ),
      HandSourceProblem.noCamera => (
        l.t('No camera found', 'لم يتم العثور على كاميرا'),
        l.t(
          'This game uses the front camera to follow your hand.',
          'تستخدم هذه اللعبة الكاميرا الأمامية لمتابعة يدك.',
        ),
      ),
      HandSourceProblem.denied => (
        l.t('The camera is not allowed', 'لم يتم السماح باستخدام الكاميرا'),
        l.t(
          'Allow the camera for this app in the device settings, then try '
              'again. Nothing is recorded or saved.',
          'اسمح للتطبيق باستخدام الكاميرا من إعدادات الجهاز ثم حاول مجدداً. لا يتم تسجيل أو حفظ أي شيء.',
        ),
      ),
      HandSourceProblem.failed => (
        l.t('The camera did not start', 'تعذّر تشغيل الكاميرا'),
        l.t(
          'Close other apps that use the camera and try again.',
          'أغلق التطبيقات الأخرى التي تستخدم الكاميرا وحاول مجدداً.',
        ),
      ),
    };
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: KhattyPastelCard(
          background: KhattyColors.surfaceCard,
          borderColor: KhattyColors.surfaceBorder,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: KhattyColors.pastelPeach,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.no_photography_outlined,
                  size: 38,
                  color: KhattyColors.amber,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                key: const Key('camera-problem'),
                style: text.titleLarge?.copyWith(
                  color: KhattyColors.childInk,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                detail,
                style: text.bodyMedium?.copyWith(color: KhattyColors.textMuted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 22),
              FilledButton(
                onPressed: () => setState(() => _phase = _Phase.setup),
                child: Text(l.back),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The tracked hand drawn over the camera picture: thin bones, the thumb
/// tip, and each fingertip in its colour (the target bigger).
class _HandOverlay extends CustomPainter {
  _HandOverlay({
    required this.frame,
    required this.imageSize,
    required this.mirror,
    required this.target,
    required this.pinched,
  });

  final HandFrame? frame;
  final Size imageSize;
  final bool mirror;
  final Finger target;
  final Finger? pinched;

  static const _bones = [
    [0, 1, 2, 3, 4],
    [0, 5, 6, 7, 8],
    [5, 9, 10, 11, 12],
    [9, 13, 14, 15, 16],
    [13, 17, 18, 19, 20],
    [0, 17],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final points = frame?.points;
    if (points == null) return;
    final t = CoverFitTransform.cover(
      sourceWidth: imageSize.width,
      sourceHeight: imageSize.height,
      viewWidth: size.width,
      viewHeight: size.height,
      mirror: mirror,
    );
    Offset at(int i) => t.map(points[i].x, points[i].y);
    final bone = Paint()
      ..color = Colors.white70
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (final chain in _bones) {
      for (var i = 1; i < chain.length; i++) {
        canvas.drawLine(at(chain[i - 1]), at(chain[i]), bone);
      }
    }
    canvas.drawCircle(
      at(HandLandmarks.thumbTip),
      9,
      Paint()..color = Colors.white,
    );
    for (final f in Finger.values) {
      final r = f == target ? 16.0 : 9.0;
      final c = at(HandLandmarks.tipOf(f));
      canvas.drawCircle(c, r, Paint()..color = fingerColor(f));
      if (f == pinched) {
        canvas.drawCircle(
          c,
          r + 5,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_HandOverlay old) =>
      old.frame != frame || old.target != target || old.pinched != pinched;
}

/// A simple drawn hand with each fingertip in its game colour, to explain
/// the colours before playing and illustrate the Pinch It card.
class HandPicture extends StatelessWidget {
  const HandPicture({super.key});

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _HandPicturePainter(
      skin: const Color(0xFFFFE5CC),
      line: KhattyColors.childInk.withValues(alpha: 0.45),
    ),
  );
}

class _HandPicturePainter extends CustomPainter {
  _HandPicturePainter({required this.skin, required this.line});

  final Color skin, line;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.shortestSide / 10;
    final fill = Paint()..color = skin;
    final edge = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    void finger(double x, double top, double angle, Color? tip) {
      canvas.save();
      canvas.translate(x, 6.2 * u);
      canvas.rotate(angle);
      final r = RRect.fromLTRBR(
        -0.65 * u,
        top - 6.2 * u,
        0.65 * u,
        0,
        Radius.circular(0.65 * u),
      );
      canvas.drawRRect(r, fill);
      canvas.drawRRect(r, edge);
      if (tip != null) {
        canvas.drawCircle(
          Offset(0, top - 6.2 * u + 0.75 * u),
          0.55 * u,
          Paint()..color = tip,
        );
      }
      canvas.restore();
    }

    final cx = size.width / 2;
    // Fingers behind the palm, from pointer to little finger.
    final f = Finger.values;
    finger(cx - 1.9 * u, 1.4 * u, -0.08, fingerColor(f[0]));
    finger(cx - 0.6 * u, 0.6 * u, -0.02, fingerColor(f[1]));
    finger(cx + 0.7 * u, 1.0 * u, 0.04, fingerColor(f[2]));
    finger(cx + 1.95 * u, 2.4 * u, 0.12, fingerColor(f[3]));
    // Thumb, then the palm on top.
    finger(cx - 2.6 * u, 4.6 * u, -0.9, Colors.white);
    final palm = RRect.fromLTRBR(
      cx - 2.6 * u,
      5.0 * u,
      cx + 2.6 * u,
      9.6 * u,
      Radius.circular(1.6 * u),
    );
    canvas.drawRRect(palm, fill);
    canvas.drawRRect(palm, edge);
  }

  @override
  bool shouldRepaint(_HandPicturePainter old) =>
      old.skin != skin || old.line != line;
}
