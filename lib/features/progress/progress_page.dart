import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/history.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_components.dart';
import '../../core/widgets/khatty_mascot.dart';
import '../letters/letter_stars_grid.dart';
import '../letters/letters_page.dart';
import '../words/word_templates.dart';
import 'practice_plan.dart';

/// Summary, best stars per letter and recent practice. Charts come later.
class ProgressPage extends ConsumerWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider).value;
    if (data == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final h = data.history;
    final text = Theme.of(context).textTheme;
    final best = bestStars(h);
    final recent = h.attempts.reversed.take(12).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('My progress')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              KhattyHeroBanner(
                title: totalStars(h) > 0
                    ? 'Great progress!'
                    : 'Your stars will shine here',
                subtitle: totalStars(h) > 0
                    ? 'You have collected ${totalStars(h)} stars so far. Keep going!'
                    : 'Practise letters and words to earn your first stars.',
                pose: totalStars(h) > 0
                    ? QalloumPose.celebrate
                    : QalloumPose.wave,
                mascotHeight: 72,
                background: KhattyColors.starSoft,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  StatCard(
                    icon: Icons.star_rounded,
                    label: 'Stars',
                    value: '${totalStars(h)} of 78',
                    tint: KhattyColors.starSoft,
                    iconColor: KhattyColors.amber,
                  ),
                  StatCard(
                    icon: Icons.abc,
                    label: 'Letters copied',
                    value: '${best.length} of 26',
                    tint: KhattyColors.primarySoft,
                    iconColor: KhattyColors.primary,
                  ),
                  StatCard(
                    icon: Icons.local_fire_department_outlined,
                    label: 'Days in a row',
                    value: '${streakDays(h)}',
                    tint: KhattyColors.amberSoft,
                    iconColor: KhattyColors.amber,
                  ),
                  StatCard(
                    icon: Icons.spellcheck_rounded,
                    label: 'Words done',
                    value:
                        '${bestStarsFor(h, practiceWords.keys).length} of ${practiceWords.length}',
                    tint: KhattyColors.successSoft,
                    iconColor: KhattyColors.success,
                  ),
                  StatCard(
                    key: const Key('finger-best'),
                    icon: Icons.back_hand_outlined,
                    label: 'Pinch It best',
                    value: h.games.isEmpty
                        ? '–'
                        : '${h.games.map((g) => g.score).reduce((a, b) => a > b ? a : b)}',
                    tint: KhattyColors.pastelLavender,
                    iconColor: KhattyColors.pastelLavenderStrong,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text('Letters', style: text.titleLarge),
              const SizedBox(height: 8),
              LetterStarsGrid(
                best: best,
                shrinkWrap: true,
                onTap: (l) => openLetter(context, ref, l),
              ),
              const SizedBox(height: 24),
              Text('Recent practice', style: text.titleLarge),
              const SizedBox(height: 8),
              if (recent.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('Your practice will show up here.'),
                )
              else
                Card(
                  child: Column(
                    children: [
                      for (final a in recent)
                        ListTile(
                          leading: CircleAvatar(
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: FittedBox(
                                child: Text(
                                  a.letter
                                      .replaceFirst('word-', '')
                                      .replaceFirst('game-', ''),
                                ),
                              ),
                            ),
                          ),
                          title: Text(switch (a.kind) {
                            PracticeKind.copy => 'Copied',
                            PracticeKind.trace => 'Traced',
                            PracticeKind.word => 'Wrote a word',
                            PracticeKind.game => 'Played a game',
                          }),
                          subtitle: Text(formatWhen(a.at)),
                          trailing: KhattyStarRow(
                            stars: a.stars,
                            size: 20,
                            spacing: 2,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small labelled number, e.g. "Stars: 12 of 78".
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.tint = KhattyColors.primarySoft,
    this.iconColor = KhattyColors.primary,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color tint;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SizedBox(
      width: 190,
      child: KhattyPastelCard(
        background: tint,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: KhattyColors.surfaceCard,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: text.labelMedium?.copyWith(
                      color: KhattyColors.textMuted,
                    ),
                  ),
                  Text(
                    value,
                    style: text.titleLarge?.copyWith(
                      color: KhattyColors.childInk,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "17 Nov, 14:05" in local time.
String formatWhen(DateTime t) {
  final l = t.toLocal();
  final hh = l.hour.toString().padLeft(2, '0');
  final mm = l.minute.toString().padLeft(2, '0');
  return '${l.day} ${_months[l.month - 1]}, $hh:$mm';
}
