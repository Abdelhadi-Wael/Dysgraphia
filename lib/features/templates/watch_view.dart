import 'package:material_ui/material_ui.dart';

import '../../core/audio/app_audio.dart';
import '../../core/i18n/l10n.dart';
import '../../core/theme/khatty_theme.dart';
import 'letter_template_view.dart';
import 'letter_templates.dart';
import 'stroke_timeline.dart';

/// Plays a template stroke by stroke ("watch how to write it"), with
/// "Watch again" and a button to move on.
class WatchView extends StatefulWidget {
  const WatchView({
    super.key,
    required this.template,
    required this.onNext,
    this.nextLabel,
    this.intro,
  });

  final LetterTemplate template;
  final VoidCallback onNext;
  final String? nextLabel;

  /// Spoken when the view opens; by default it names the letter or shape.
  final String? intro;

  @override
  State<WatchView> createState() => _WatchViewState();
}

class _WatchViewState extends State<WatchView>
    with SingleTickerProviderStateMixin {
  late final _timeline = StrokeTimeline(widget.template.drawing);
  late final _animation = AnimationController(
    vsync: this,
    duration: _timeline.total,
  )..forward();

  String _intro(L10n l) =>
      widget.intro ??
      (widget.template.isShape
          ? l.t(
              'Watch how to draw ${widget.template.label.toLowerCase()}.',
              'شاهد كيف نرسم ${l.warmUpLabel(widget.template.letter, widget.template.label)}.',
            )
          : l.t(
              'Watch how to write the letter ${widget.template.letter}.',
              'شاهد كيف نكتب ${widget.template.label}.',
            ));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppAudioScope.of(context).say(_intro(context.l10n));
    });
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.template.isShape
              ? l.t('Watch how to draw it', 'شاهد كيف نرسمه')
              : l.t('Watch how to write it', 'شاهد كيف نكتبه'),
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(color: KhattyColors.childInk),
        ),
        const SizedBox(height: 12),
        Expanded(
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
            child: AnimatedBuilder(
              animation: _animation,
              builder: (context, _) => LetterTemplateView(
                key: const Key('letter-animation'),
                template: widget.template,
                timeline: _timeline,
                seconds: _animation.value * _timeline.totalSeconds,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Wraps onto two lines on narrow screens instead of overflowing.
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 12,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () {
                _animation.forward(from: 0);
                AppAudioScope.of(context).say(_intro(l));
              },
              icon: const Icon(Icons.replay),
              label: Text(l.t('Watch again', 'شاهد مرة أخرى')),
            ),
            FilledButton.icon(
              onPressed: widget.onNext,
              icon: const Icon(Icons.arrow_forward),
              label: Text(widget.nextLabel ?? l.t('Trace it', 'تتبّعه')),
            ),
          ],
        ),
      ],
    );
  }
}
