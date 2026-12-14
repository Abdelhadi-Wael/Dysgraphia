import 'package:material_ui/material_ui.dart';

import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_mascot.dart';
import 'letter_scorer.dart';
import 'word_scorer.dart';

/// Stars, one tip, and a breakdown of the measures behind them.
class ScoreCard extends StatefulWidget {
  /// A letter's score. With [hasDescender] (g, j, p, q, y), tips about
  /// position talk about the bottom line.
  ScoreCard({super.key, required LetterScore score, bool hasDescender = false})
    : stars = score.stars,
      tip = tipText(score.tip, hasDescender: hasDescender),
      measures = [
        ('Looks right', score.looks),
        ('Size', score.size),
        ('On the line', score.position),
        ('Written the right way', score.movement),
      ];

  /// A word's score.
  ScoreCard.word({super.key, required WordScore score})
    : stars = score.stars,
      tip = score.tip.text,
      measures = [
        ('Looks right', score.looks),
        ('Size', score.size),
        ('On the line', score.line),
        ('Spacing', score.spacing),
        ('Written the right way', score.movement),
      ];

  final int stars;
  final String tip;

  /// Label and 0..1 value of each measure, shown in the details.
  final List<(String, double)> measures;

  static String tipText(ScoreTip tip, {bool hasDescender = false}) =>
      switch (tip) {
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

  /// Height of the card's content; with the card's margins the card takes
  /// [height] + 8, always.
  static const height = 56.0;

  @override
  State<ScoreCard> createState() => _ScoreCardState();
}

class _ScoreCardState extends State<ScoreCard> {
  /// The breakdown opens in a panel from the bottom, so the card itself
  /// never changes height and nothing around it moves.
  void _showDetails() {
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
                      widget.tip,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (final (label, value) in widget.measures)
                _bar(context, label, value),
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
          padding: const EdgeInsets.only(left: 12, right: 4),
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
                  widget.tip,
                  key: const Key('score-tip'),
                  style: text.titleSmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(onPressed: _showDetails, child: const Text('Details')),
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
