import 'package:material_ui/material_ui.dart';

import '../../../core/audio/app_audio.dart';
import '../../../core/i18n/l10n.dart';
import '../../../core/models/profile.dart';
import '../../../core/models/stroke.dart';
import '../../../core/theme/khatty_theme.dart';
import '../../../core/widgets/writing_hand_scope.dart';
import '../../canvas/writing_canvas.dart';
import '../../canvas/writing_controller.dart';
import '../../canvas/writing_shortcuts.dart';
import '../../scoring/letter_scorer.dart';
import '../../scoring/score_card.dart';
import '../../templates/letter_template_view.dart';
import '../../templates/letter_templates.dart';

/// Copy a letter from a model, without dotted help, three times. Each
/// attempt is checked on its own, so the tip can help the next one.
class CopyView extends StatefulWidget {
  const CopyView({
    super.key,
    required this.template,
    this.attempts = 3,
    this.onChecked,
    this.nextLabel,
    this.onNext,
  });

  final LetterTemplate template;
  final int attempts;

  /// Called for every checked box with what was written and its score.
  final void Function(Drawing drawing, LetterScore score)? onChecked;

  /// When set, the finished view offers this as the main button (e.g.
  /// "Next letter: d"), next to "Copy again".
  final String? nextLabel;
  final VoidCallback? onNext;

  /// Width / height of the model and of each writing box. They share the
  /// same guide lines and scale, so the model shows the right size too.
  static const aspect = 1.2;

  @override
  State<CopyView> createState() => _CopyViewState();
}

class _CopyViewState extends State<CopyView> {
  static const _scorer = LetterScorer();

  late List<WritingController> _boxes;
  late List<LetterScore?> _scores;
  var _active = 0;

  bool get _finished => _active >= widget.attempts;
  bool get _hasDescender => widget.template.drawing.bounds!.$4 > 0.2;

  @override
  void initState() {
    super.initState();
    _reset();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppAudioScope.of(context).say(_message(context.l10n));
    });
  }

  void _reset() {
    _boxes = [for (var i = 0; i < widget.attempts; i++) WritingController()];
    _scores = List.filled(widget.attempts, null);
    _active = 0;
  }

  @override
  void dispose() {
    for (final b in _boxes) {
      b.dispose();
    }
    super.dispose();
  }

  void _check() {
    final drawing = _boxes[_active].drawing;
    if (drawing.isEmpty) return;
    final score = _scorer.score(drawing, widget.template.drawing);
    setState(() {
      _scores[_active] = score;
      _active++;
    });
    widget.onChecked?.call(drawing, score);
    final audio = AppAudioScope.of(context);
    final l = context.l10n;
    final tip = ScoreCard.tipText(
      score.tip,
      hasDescender: _hasDescender,
      language: l.language,
    );
    if (_finished) {
      audio.play(Sfx.success);
      audio.say('$tip ${l.t('All done!', 'أحسنت! انتهيت!')}');
    } else {
      audio.play(Sfx.star);
      audio.say('$tip ${_message(l)}.');
    }
  }

  void _again() {
    final old = _boxes;
    setState(_reset);
    AppAudioScope.of(context).say(_message(context.l10n));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final b in old) {
        b.dispose();
      }
    });
  }

  LetterScore? get _latest => _active == 0 ? null : _scores[_active - 1];

  String _message(L10n l) {
    if (_finished) {
      final best = _scores.map((s) => s!.stars).reduce((a, b) => a > b ? a : b);
      return l.t(
        'All done! Best: ${'★' * best}',
        'أحسنت! الأفضل: ${'★' * best}',
      );
    }
    if (_active == 0) {
      final t = widget.template;
      return t.isShape
          ? l.t(
              'Look at the shape, then draw it in box 1',
              'انظر إلى الشكل ثم ارسمه في المربع ١',
            )
          : l.t(
              'Look at the letter, then write it in box 1',
              'انظر إلى الحرف ثم اكتبه في المربع ١',
            );
    }
    return widget.template.isShape
        ? l.t(
            'Now draw it again in box ${_active + 1}',
            'والآن ارسمه مرة أخرى في المربع ${_active + 1}',
          )
        : l.t(
            'Now write it again in box ${_active + 1}',
            'والآن اكتبه مرة أخرى في المربع ${_active + 1}',
          );
  }

  @override
  Widget build(BuildContext context) {
    // One box at a time, as big as the screen allows, next to (or under) a
    // model of the same size. The header keeps a fixed slot for the score,
    // so nothing moves when the first score appears.
    final shown = _finished ? widget.attempts - 1 : _active;
    final body = LayoutBuilder(
      builder: (context, outer) {
        final wide = outer.maxWidth > outer.maxHeight;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(wide),
            const SizedBox(height: 8),
            // Landscape: buttons beside the boxes, so the boxes get the
            // full height. Portrait: strip and buttons below.
            if (wide)
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _pair(shown)),
                    const SizedBox(width: 12),
                    _buttons(vertical: true),
                  ],
                ),
              )
            else ...[
              Expanded(child: _pair(shown)),
              const SizedBox(height: 8),
              _strip(),
              const SizedBox(height: 8),
              _buttons(vertical: false),
            ],
          ],
        );
      },
    );

    return _finished
        ? body
        : WritingShortcuts(controller: _boxes[_active], child: body);
  }

  /// Message and score. Portrait: stacked. Landscape: side by side with the
  /// attempts strip, to leave the height to the boxes.
  Widget _header(bool wide) {
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    final message = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _finished ? KhattyColors.successSoft : KhattyColors.primarySoft,
        borderRadius: BorderRadius.circular(KhattyRadii.card),
      ),
      child: Row(
        children: [
          Icon(
            _finished ? Icons.celebration_outlined : Icons.edit_outlined,
            color: _finished ? KhattyColors.success : KhattyColors.childInk,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _message(l),
              key: const Key('copy-message'),
              style: text.titleMedium?.copyWith(
                color: _finished ? KhattyColors.success : KhattyColors.childInk,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [message, const SizedBox(height: 8), _scoreSlot()],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: message),
        const SizedBox(width: 12),
        _strip(),
        const SizedBox(width: 12),
        SizedBox(width: 340, child: _scoreSlot()),
      ],
    );
  }

  /// Always the same height: a hint until the first check, then the score
  /// of the latest box (which can grow when its details are opened).
  Widget _scoreSlot() {
    final latest = _latest;
    return SizedBox(
      height: _scoreSlotHeight,
      child: latest != null
          ? ScoreCard(
              key: ValueKey('score-${_active - 1}'),
              score: latest,
              hasDescender: _hasDescender,
            )
          : Card(
              key: const Key('score-placeholder'),
              child: SizedBox(
                height: ScoreCard.height,
                child: Row(
                  children: [
                    const SizedBox(width: 16),
                    Icon(
                      Icons.star_border_rounded,
                      color: KhattyColors.star.withValues(alpha: 0.75),
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        context.l10n.t(
                          'Check your writing to earn stars',
                          'تحقّق من كتابتك لتحصل على النجوم',
                        ),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: KhattyColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  static const _scoreSlotHeight = ScoreCard.height + 8;
  static const _labelH = 28.0;

  /// The model and box [i], the same size, as big as fits: side by side or
  /// one above the other, whichever gives bigger boxes.
  Widget _pair(int i) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 12.0, a = CopyView.aspect;
        // Box width when side by side, and when stacked.
        final sideW = [
          (box.maxWidth - gap) / 2,
          (box.maxHeight - _labelH) * a,
        ].reduce((x, y) => x < y ? x : y);
        final stackW = [
          box.maxWidth,
          (box.maxHeight - 2 * _labelH - gap) / 2 * a,
        ].reduce((x, y) => x < y ? x : y);
        final side = sideW >= stackW;
        final w = (side ? sideW : stackW).clamp(0.0, double.infinity);

        final l = context.l10n;
        final model = _panel(
          width: w,
          label: l.t('Look', 'النموذج'),
          child: Card(
            color: KhattyColors.canvasPaper,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(KhattyRadii.canvas),
              side: const BorderSide(
                color: KhattyColors.surfaceBorder,
                width: 1.5,
              ),
            ),
            child: LetterTemplateView(
              key: const Key('copy-model'),
              template: widget.template,
              showHints: false,
            ),
          ),
        );
        final writing = _panel(
          width: w,
          accent: !_finished,
          label: _finished
              ? l.t(
                  'Box ${i + 1} of ${widget.attempts}',
                  'المربع ${i + 1} من ${widget.attempts}',
                )
              : l.t(
                  'Box ${i + 1} of ${widget.attempts}: write here',
                  'المربع ${i + 1} من ${widget.attempts}: اكتب هنا',
                ),
          child: Card(
            color: KhattyColors.canvasPaper,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(KhattyRadii.canvas),
              side: BorderSide(
                color: _finished ? KhattyColors.surfaceBorder : scheme.primary,
                width: 2,
              ),
            ),
            child: IgnorePointer(
              ignoring: _finished,
              child: WritingCanvas(
                key: Key('copy-canvas-$i'),
                controller: _boxes[i],
              ),
            ),
          ),
        );
        final leftHanded = WritingHandScope.of(context) == Hand.left;
        final sideChildren = leftHanded
            ? [writing, const SizedBox(width: gap), model]
            : [model, const SizedBox(width: gap), writing];
        return Center(
          child: side
              ? Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: sideChildren,
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    model,
                    const SizedBox(height: gap),
                    writing,
                  ],
                ),
        );
      },
    );
  }

  Widget _panel({
    required double width,
    required String label,
    required Widget child,
    bool accent = false,
  }) => SizedBox(
    width: width,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: _labelH,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: accent
                      ? Theme.of(context).colorScheme.primary
                      : KhattyColors.textMuted,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
        SizedBox(width: width, height: width / CopyView.aspect, child: child),
      ],
    ),
  );

  /// Stars for every attempt so far; the current box is outlined.
  Widget _strip() {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < widget.attempts; i++)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: i == _active
                  ? KhattyColors.primarySoft
                  : KhattyColors.surfaceCard,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: i == _active
                    ? scheme.primary
                    : KhattyColors.surfaceBorder,
                width: i == _active ? 2 : 1,
              ),
            ),
            child: Row(
              key: _scores[i] == null
                  ? Key('box-$i-empty')
                  : Key('box-$i-stars-${_scores[i]!.stars}'),
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${i + 1} ',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: i == _active
                        ? scheme.primary
                        : KhattyColors.childInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                for (var k = 1; k <= 3; k++)
                  Icon(
                    _scores[i] != null && k <= _scores[i]!.stars
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: _scores[i] == null
                        ? KhattyColors.textMuted.withValues(alpha: 0.45)
                        : KhattyColors.star,
                    size: 18,
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buttons({required bool vertical}) {
    final l = context.l10n;
    if (_finished) {
      // Wraps onto two lines on narrow screens; a column in landscape.
      return Wrap(
        direction: vertical ? Axis.vertical : Axis.horizontal,
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 12,
        runSpacing: 8,
        children: [
          if (widget.onNext == null)
            FilledButton.icon(
              onPressed: _again,
              icon: const Icon(Icons.replay),
              label: Text(l.t('Copy again', 'انسخ مرة أخرى')),
            )
          else ...[
            OutlinedButton.icon(
              onPressed: _again,
              icon: const Icon(Icons.replay),
              label: Text(l.t('Copy again', 'انسخ مرة أخرى')),
            ),
            FilledButton.icon(
              onPressed: widget.onNext,
              icon: const Icon(Icons.arrow_forward),
              label: Text(widget.nextLabel ?? l.next),
            ),
          ],
        ],
      );
    }
    final c = _boxes[_active];
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final undo = IconButton(
          tooltip: l.t('Undo (Ctrl+Z)', 'تراجع'),
          icon: const Icon(Icons.undo),
          onPressed: c.canUndo ? c.undo : null,
        );
        final clear = IconButton(
          tooltip: l.clear,
          icon: const Icon(Icons.delete_outline),
          onPressed: c.isEmpty ? null : c.clear,
        );
        final check = FilledButton.icon(
          onPressed: c.drawing.isEmpty ? null : _check,
          icon: const Icon(Icons.check),
          label: Text(l.check),
        );
        return vertical
            ? Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(mainAxisSize: MainAxisSize.min, children: [undo, clear]),
                  const SizedBox(height: 8),
                  check,
                ],
              )
            : Row(children: [undo, clear, const Spacer(), check]);
      },
    );
  }
}
