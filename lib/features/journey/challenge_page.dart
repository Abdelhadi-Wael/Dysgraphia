import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/widgets/fit_or_scroll.dart';

import '../../core/audio/app_audio.dart';
import '../../core/i18n/l10n.dart';
import '../../core/models/history.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_components.dart';
import '../../core/widgets/khatty_mascot.dart';
import '../exercises/copy/copy_view.dart';
import '../exercises/trace/trace_view.dart';
import '../templates/letter_page.dart';
import '../templates/letter_templates.dart';
import '../templates/warmup_shapes.dart';
import '../templates/watch_view.dart';
import 'journey.dart';

enum _Kind { warmUp, watch, trace, copy, review, done }

class _Step {
  const _Step(this.kind, this.template, this.title);

  final _Kind kind;
  final LetterTemplate template;
  final String title;
}

/// One challenge of the writing journey, as a guided session:
/// warm-up shape (trace) → new letter (watch, trace, copy ×3) → review of
/// an earlier letter (copy once) → celebration.
///
/// Saves nothing itself: results go to [onAttempt], and [onComplete] gets
/// the challenge's stars (best copy of the new letter) at the end.
class ChallengePage extends StatefulWidget {
  const ChallengePage({
    super.key,
    required this.challenge,
    this.review,
    this.onAttempt,
    this.onComplete,
    this.hasNext = true,
  });

  final Challenge challenge;

  /// Earlier letter to review, if any.
  final String? review;
  final void Function(Attempt attempt)? onAttempt;
  final void Function(int stars)? onComplete;

  /// Whether another challenge follows (for the "unlocked" message).
  final bool hasNext;

  @override
  State<ChallengePage> createState() => _ChallengePageState();
}

class _ChallengePageState extends State<ChallengePage> {
  late final List<_Step> _steps = [
    _Step(
      _Kind.warmUp,
      templateFor(widget.challenge.warmUp),
      'Warm-up: ${templateFor(widget.challenge.warmUp).label}',
    ),
    _Step(_Kind.watch, _letter, 'Watch'),
    _Step(_Kind.trace, _letter, 'Trace'),
    _Step(_Kind.copy, _letter, 'Copy'),
    if (widget.review != null)
      _Step(_Kind.review, templateFor(widget.review!), 'Review'),
    _Step(_Kind.done, _letter, 'Done'),
  ];

  late final _letter = templateFor(widget.challenge.letter);
  var _index = 0;
  var _bestStars = 0;

  _Step get _step => _steps[_index];

  void _next() {
    setState(() => _index++);
    if (_step.kind == _Kind.done) {
      final stars = math.max(1, _bestStars);
      widget.onComplete?.call(stars);
      final audio = AppAudioScope.of(context);
      final l = context.l10n;
      audio.play(Sfx.success);
      audio.say(
        l.t(
          'Challenge ${widget.challenge.displayNumber} complete! You got $stars '
              '${stars == 1 ? 'star' : 'stars'}.',
          'أكملت التحدّي ${widget.challenge.displayNumber}! حصلت على $stars نجوم.',
        ),
      );
    }
  }

  String _stepTitle(_Step step, L10n l) => switch (step.kind) {
    _Kind.warmUp => l.t(
      'Warm-up: ${l.warmUpLabel(step.template.letter, step.template.label)}',
      'إحماء: ${l.warmUpLabel(step.template.letter, step.template.label)}',
    ),
    _Kind.watch => l.t('Watch', 'شاهد'),
    _Kind.trace => l.t('Trace', 'تتبّع'),
    _Kind.copy => l.t('Copy', 'انسخ'),
    _Kind.review => l.t('Review', 'مراجعة'),
    _Kind.done => l.t('Done', 'تم'),
  };

  String _nextLabel(L10n l) {
    final following = _steps[_index + 1];
    return switch (following.kind) {
      _Kind.watch => l.t(
        'Next: ${_letter.label.toLowerCase()}',
        'التالي: ${_letter.label}',
      ),
      _Kind.trace => l.t('Trace it', 'تتبّعه'),
      _Kind.copy => l.t('Copy it', 'انسخه'),
      _Kind.review => l.t('Next: review', 'التالي: مراجعة'),
      _Kind.done => l.t('Finish', 'إنهاء'),
      _Kind.warmUp => l.next,
    };
  }

  /// Back one step, e.g. to watch the letter again before copying. The
  /// step starts fresh; what was already checked stays saved.
  void _previous() {
    if (_index == 0 || _step.kind == _Kind.done) return;
    setState(() => _index--);
  }

  void _report(Attempt a) => widget.onAttempt?.call(a);

  @override
  Widget build(BuildContext context) {
    final step = _step;
    final l = context.l10n;
    // Steps that do something (not the final celebration), for progress.
    final total = _steps.length - 1;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          l.t(
            'Challenge ${widget.challenge.displayNumber} · ${_letter.label.toLowerCase()}',
            'التحدّي ${widget.challenge.displayNumber} · ${_letter.label}',
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(44),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 16, 4),
            // On narrow screens the text shortens with "…" and the bar
            // keeps at least 2/5 of the width.
            child: Row(
              children: [
                // Always there (greyed out on the first step), so the text
                // never jumps sideways.
                IconButton(
                  key: const Key('previous-step'),
                  tooltip: l.t('Previous step', 'الخطوة السابقة'),
                  icon: const Icon(Icons.chevron_left),
                  onPressed: _index > 0 && step.kind != _Kind.done
                      ? _previous
                      : null,
                ),
                Flexible(
                  flex: 3,
                  child: Text(
                    step.kind == _Kind.done
                        ? l.t('Finished', 'اكتمل')
                        : l.t(
                            'Step ${_index + 1} of $total · ${_stepTitle(step, l)}',
                            'الخطوة ${_index + 1} من $total · ${_stepTitle(step, l)}',
                          ),
                    key: const Key('challenge-step'),
                    style: Theme.of(context).textTheme.labelLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: _index / total,
                      minHeight: 8,
                      backgroundColor: KhattyColors.primarySoft,
                      color: KhattyColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.all(pagePadding(context)),
        // Keyed by step, so two steps of the same kind never share state.
        // Scrolls on short screens (phone in landscape).
        child: FitOrScroll(
          minHeight: switch (step.kind) {
            _Kind.watch || _Kind.done => ExerciseHeights.watch,
            _Kind.warmUp || _Kind.trace => ExerciseHeights.trace,
            _Kind.copy || _Kind.review => ExerciseHeights.copy,
          },
          child: KeyedSubtree(key: ValueKey(_index), child: _body(step, l)),
        ),
      ),
    );
  }

  Widget _body(_Step step, L10n l) => switch (step.kind) {
    _Kind.warmUp || _Kind.trace => TraceView(
      template: step.template,
      onNext: _next,
      nextLabel: _nextLabel(l),
      onFinished: (d, s, retries) => _report(
        makeAttempt(
          step.template.letter,
          PracticeKind.trace,
          d,
          s,
          retries: retries,
        ),
      ),
    ),
    _Kind.watch => WatchView(
      template: step.template,
      onNext: _next,
      nextLabel: _nextLabel(l),
    ),
    _Kind.copy || _Kind.review => CopyView(
      template: step.template,
      attempts: step.kind == _Kind.copy ? 3 : 1,
      onChecked: (d, s) {
        if (step.kind == _Kind.copy) {
          _bestStars = math.max(_bestStars, s.stars);
        }
        _report(makeAttempt(step.template.letter, PracticeKind.copy, d, s));
      },
      onNext: _next,
      nextLabel: _nextLabel(l),
    ),
    _Kind.done => _Celebration(
      challenge: widget.challenge,
      stars: math.max(1, _bestStars),
      hasNext: widget.hasNext,
    ),
  };
}

class _Celebration extends StatelessWidget {
  const _Celebration({
    required this.challenge,
    required this.stars,
    required this.hasNext,
  });

  final Challenge challenge;
  final int stars;
  final bool hasNext;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: KhattyPastelCard(
          background: KhattyColors.starSoft,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const QalloumMascot(pose: QalloumPose.celebrate, height: 84),
              const SizedBox(height: 10),
              Text(
                l.t(
                  'Challenge ${challenge.displayNumber} complete!',
                  'أكملت التحدّي ${challenge.displayNumber}!',
                ),
                style: text.headlineMedium?.copyWith(
                  color: KhattyColors.childInk,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Row(
                key: Key('celebration-stars-$stars'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 1; i <= 3; i++)
                    // Stars pop in one after another.
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: Duration(milliseconds: 300 + i * 250),
                      curve: Curves.elasticOut,
                      builder: (context, v, child) =>
                          Transform.scale(scale: v, child: child),
                      child: Icon(
                        i <= stars
                            ? Icons.star_rounded
                            : Icons.star_border_rounded,
                        size: 72,
                        color: i <= stars
                            ? KhattyColors.star
                            : KhattyColors.surfaceBorder,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                hasNext
                    ? l.t(
                        'Challenge ${challenge.displayNumber + 1} is now open.',
                        'التحدّي ${challenge.displayNumber + 1} مفتوح الآن.',
                      )
                    : l.t(
                        'You finished the whole journey!',
                        'أنهيت الرحلة بالكامل!',
                      ),
                style: text.titleMedium?.copyWith(
                  color: KhattyColors.primaryDark,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(minimumSize: const Size(220, 54)),
                icon: const Icon(Icons.route),
                label: Text(l.t('Back to journey', 'العودة للرحلة')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
