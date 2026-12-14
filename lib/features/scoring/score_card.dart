import 'package:material_ui/material_ui.dart';

import '../../core/i18n/app_language.dart';
import '../../core/i18n/l10n.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_mascot.dart';
import 'letter_scorer.dart';
import 'word_scorer.dart';

/// Stars, one tip, and a breakdown of the measures behind them.
class ScoreCard extends StatefulWidget {
  /// A letter's score. With [hasDescender] (g, j, p, q, y), tips about
  /// position talk about the bottom line.
  ScoreCard({super.key, required LetterScore score, this.hasDescender = false})
    : stars = score.stars,
      _letterTip = score.tip,
      _wordTip = null,
      _measures = [
        (_MeasureKind.looks, score.looks),
        (_MeasureKind.size, score.size),
        (_MeasureKind.line, score.position),
        (_MeasureKind.movement, score.movement),
      ];

  /// A word's score.
  ScoreCard.word({super.key, required WordScore score})
    : stars = score.stars,
      _letterTip = null,
      _wordTip = score.tip,
      hasDescender = false,
      _measures = [
        (_MeasureKind.looks, score.looks),
        (_MeasureKind.size, score.size),
        (_MeasureKind.line, score.line),
        (_MeasureKind.spacing, score.spacing),
        (_MeasureKind.movement, score.movement),
      ];

  final int stars;
  final ScoreTip? _letterTip;
  final WordTip? _wordTip;
  final bool hasDescender;
  final List<(_MeasureKind, double)> _measures;

  static String tipText(
    ScoreTip tip, {
    bool hasDescender = false,
    AppLanguage language = AppLanguage.en,
  }) {
    if (language.isArabic) {
      return switch (tip) {
        ScoreTip.none => 'عمل رائع!',
        ScoreTip.looks => 'انظر جيداً إلى النموذج وحاول مطابقة شكله',
        ScoreTip.tooBig => 'اجعله أصغر قليلاً',
        ScoreTip.tooSmall => 'اجعله أكبر قليلاً',
        ScoreTip.tooHigh =>
          hasDescender
              ? 'أنزل ذيل الحرف إلى السطر السفلي'
              : 'ضع الحرف على السطر الأساسي',
        ScoreTip.tooLow =>
          hasDescender
              ? 'حافظ على ذيل الحرف عند السطر السفلي'
              : 'اجعل الحرف على السطر وليس تحته',
        ScoreTip.strokeCount => 'ارفع القلم مثل الحركة في العرض',
        ScoreTip.order => 'اكتب الأجزاء بنفس الترتيب في العرض',
        ScoreTip.dotLast => 'ضع النقطة في النهاية',
        ScoreTip.direction => 'اتجه للجهة الأخرى كما في العرض',
        ScoreTip.roundDirection => 'ارسم الدائرة بالاتجاه الآخر كما في العرض',
        ScoreTip.start => 'ابدأ من نفس النقطة التي يبدأ منها العرض',
      };
    }
    return switch (tip) {
      ScoreTip.none => 'Great job!',
      ScoreTip.looks => 'Look closely at the model and match its shape',
      ScoreTip.tooBig => 'Make it a little smaller',
      ScoreTip.tooSmall => 'Make it a little bigger',
      ScoreTip.tooHigh =>
        hasDescender
            ? 'Bring the tail down to the bottom line'
            : 'Sit the letter on the baseline',
      ScoreTip.tooLow =>
        hasDescender
            ? 'Keep the tail on the bottom line'
            : 'Keep the letter on the baseline, not below it',
      ScoreTip.strokeCount => 'Lift your pen like in the animation',
      ScoreTip.order => 'Write the parts in the order of the animation',
      ScoreTip.dotLast => 'Do the dot last',
      ScoreTip.direction => 'Go the other way, like in the animation',
      ScoreTip.roundDirection =>
        'Go round the other way, like in the animation',
      ScoreTip.start => 'Start where the animation starts',
    };
  }

  static String wordTipText(
    WordTip tip, {
    AppLanguage language = AppLanguage.en,
  }) {
    if (!language.isArabic) return tip.text;
    final l = tip.letter == null ? 'الحرف' : 'حرف "${tip.letter}"';
    return switch (tip.kind) {
      WordTipKind.none => 'عمل رائع!',
      WordTipKind.looks => 'انظر جيداً إلى $l في النموذج',
      WordTipKind.movement => 'اكتب $l بنفس طريقة العرض',
      WordTipKind.tooBig => 'اجعل الكلمة أصغر قليلاً',
      WordTipKind.tooSmall => 'اجعل الكلمة أكبر قليلاً',
      WordTipKind.unevenSize => 'اجعل حجم $l متناسقاً مع باقي الحروف',
      WordTipKind.offLine =>
        tip.below
            ? 'اجعل $l على السطر وليس تحته'
            : 'اجعل $l مستقرّاً على السطر',
      WordTipKind.tooClose => 'اترك مسافة صغيرة بين الحروف',
      WordTipKind.tooFar => 'قرّب الحروف من بعضها قليلاً',
      WordTipKind.unevenSpacing => 'اجعل المسافات بين الحروف متساوية',
    };
  }

  /// Height of the card's content; with the card's margins the card takes
  /// [height] + 8, always.
  static const height = 56.0;

  @override
  State<ScoreCard> createState() => _ScoreCardState();
}

enum _MeasureKind { looks, size, line, spacing, movement }

class _ScoreCardState extends State<ScoreCard> {
  String _tip(L10n l) {
    if (widget._letterTip != null) {
      return ScoreCard.tipText(
        widget._letterTip!,
        hasDescender: widget.hasDescender,
        language: l.language,
      );
    }
    return ScoreCard.wordTipText(widget._wordTip!, language: l.language);
  }

  String _measureLabel(_MeasureKind kind, L10n l) => switch (kind) {
    _MeasureKind.looks => l.t('Looks right', 'الشكل صحيح'),
    _MeasureKind.size => l.t('Size', 'الحجم'),
    _MeasureKind.line => l.t('On the line', 'على السطر'),
    _MeasureKind.spacing => l.t('Spacing', 'المسافات'),
    _MeasureKind.movement => l.t('Written the right way', 'طريقة الكتابة'),
  };

  /// The breakdown opens in a panel from the bottom, so the card itself
  /// never changes height and nothing around it moves.
  void _showDetails() {
    final l = context.l10n;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: KhattyColors.surfaceCard,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  QalloumMascot(
                    pose: widget.stars == 3
                        ? QalloumPose.celebrate
                        : QalloumPose.wave,
                    height: 56,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _tip(l),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (final (kind, value) in widget._measures)
                _bar(context, _measureLabel(kind, l), value),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stars = widget.stars;
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    return Card(
      color: stars == 3 ? KhattyColors.starSoft : KhattyColors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KhattyRadii.card),
        side: BorderSide(
          color: stars == 3 ? KhattyColors.star : KhattyColors.surfaceBorder,
        ),
      ),
      child: SizedBox(
        height: ScoreCard.height,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
          child: Row(
            children: [
              for (var i = 1; i <= 3; i++)
                Icon(
                  i <= stars ? Icons.star_rounded : Icons.star_border_rounded,
                  key: Key('star-$i-${i <= stars ? 'on' : 'off'}'),
                  color: i <= stars
                      ? KhattyColors.star
                      : KhattyColors.surfaceBorder,
                  size: 30,
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _tip(l),
                  key: const Key('score-tip'),
                  style: text.titleSmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(onPressed: _showDetails, child: Text(l.details)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bar(BuildContext context, String label, double value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        SizedBox(width: 160, child: Text(label)),
        Expanded(
          child: LinearProgressIndicator(
            value: value,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        SizedBox(
          width: 48,
          child: Text('${(value * 100).round()}%', textAlign: TextAlign.end),
        ),
      ],
    ),
  );
}
