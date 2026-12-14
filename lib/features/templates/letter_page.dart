import 'package:material_ui/material_ui.dart';

import '../../core/widgets/fit_or_scroll.dart';

import '../../core/i18n/l10n.dart';
import '../../core/models/history.dart';
import '../../core/models/stroke.dart';
import '../exercises/copy/copy_view.dart';
import '../exercises/trace/trace_view.dart';
import '../scoring/letter_scorer.dart';
import 'warmup_shapes.dart';
import 'watch_view.dart';

enum LetterStep { watch, trace, copy }

/// One letter, in three steps: watch it being written, trace it over the
/// dotted letter, then copy it from a model without help.
class LetterPage extends StatefulWidget {
  const LetterPage({
    super.key,
    required this.letter,
    this.initialStep = LetterStep.watch,
    this.onAttempt,
    this.queue = const [],
  });

  final String letter;
  final LetterStep initialStep;

  /// Receives every finished trace and checked copy, e.g. to save it. The
  /// page itself saves nothing.
  final void Function(Attempt attempt)? onAttempt;

  /// Letters to practise after this one (today's practice). When not
  /// empty, finishing the copy step offers "Next letter".
  final List<String> queue;

  @override
  State<LetterPage> createState() => _LetterPageState();
}

class _LetterPageState extends State<LetterPage> {
  late final _template = templateFor(widget.letter);
  late var _step = widget.initialStep;

  void _go(LetterStep step) => setState(() => _step = step);

  String _nextLabel(L10n l) {
    final next = templateFor(widget.queue.first);
    return next.isShape
        ? l.t(
            'Next: ${l.warmUpLabel(next.letter, next.label)}',
            'التالي: ${l.warmUpLabel(next.letter, next.label)}',
          )
        : l.t('Next letter: ${next.letter}', 'الحرف التالي: ${next.letter}');
  }

  void _report(
    PracticeKind kind,
    Drawing drawing,
    LetterScore score, {
    int retries = 0,
  }) => widget.onAttempt?.call(
    makeAttempt(widget.letter, kind, drawing, score, retries: retries),
  );

  void _nextLetter() => Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(
      builder: (_) => LetterPage(
        letter: widget.queue.first,
        queue: widget.queue.sublist(1),
        onAttempt: widget.onAttempt,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final l = context.l10n;
    final title = _template.isShape
        ? l.warmUpLabel(_template.letter, _template.label)
        : _template.label;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: SegmentedButton<LetterStep>(
              key: const Key('letter-steps'),
              showSelectedIcon: false,
              // Phones: words only, so the buttons fit next to the title.
              segments: [
                ButtonSegment(
                  value: LetterStep.watch,
                  icon: narrow ? null : const Icon(Icons.play_circle_outline),
                  label: Text(l.t('Watch', 'شاهد')),
                ),
                ButtonSegment(
                  value: LetterStep.trace,
                  icon: narrow ? null : const Icon(Icons.gesture),
                  label: Text(l.t('Trace', 'تتبّع')),
                ),
                ButtonSegment(
                  value: LetterStep.copy,
                  icon: narrow ? null : const Icon(Icons.edit),
                  label: Text(l.t('Copy', 'انسخ')),
                ),
              ],
              selected: {_step},
              onSelectionChanged: (s) => _go(s.single),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(pagePadding(context)),
        // Scrolls on short screens (phone in landscape).
        child: FitOrScroll(
          minHeight: switch (_step) {
            LetterStep.watch => ExerciseHeights.watch,
            LetterStep.trace => ExerciseHeights.trace,
            LetterStep.copy => ExerciseHeights.copy,
          },
          child: switch (_step) {
            LetterStep.watch => WatchView(
              template: _template,
              onNext: () => _go(LetterStep.trace),
            ),
            LetterStep.trace => TraceView(
              template: _template,
              onNext: () => _go(LetterStep.copy),
              onFinished: (drawing, score, retries) =>
                  _report(PracticeKind.trace, drawing, score, retries: retries),
            ),
            LetterStep.copy => CopyView(
              template: _template,
              onChecked: (drawing, score) =>
                  _report(PracticeKind.copy, drawing, score),
              nextLabel: widget.queue.isEmpty ? null : _nextLabel(l),
              onNext: widget.queue.isEmpty ? null : _nextLetter,
            ),
          },
        ),
      ),
    );
  }
}

/// A history entry for a finished trace or checked copy of [id].
Attempt makeAttempt(
  String id,
  PracticeKind kind,
  Drawing drawing,
  LetterScore score, {
  int retries = 0,
}) => Attempt(
  letter: id,
  kind: kind,
  stars: score.stars,
  overall: score.overall,
  score: score.toJson(),
  retries: retries,
  drawing: drawing,
);
