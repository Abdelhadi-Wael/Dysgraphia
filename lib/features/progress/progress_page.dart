import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/i18n/l10n.dart';
import '../../core/models/history.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_components.dart';
import '../../core/widgets/khatty_mascot.dart';
import '../letters/letter_stars_grid.dart';
import '../letters/letters_page.dart';
import '../templates/warmup_shapes.dart';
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
    final lang = ref.watch(effectiveLanguageProvider);
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    final best = bestStars(h, language: lang);
    final stars = totalStars(h, language: lang);
    final maxStars = maxStarsFor(lang);
    final totalLetters = letterCountFor(lang);
    final wordsMap = practiceWordsFor(lang);
    final recent = h.attempts.reversed.take(12).toList();

    return Scaffold(
      appBar: AppBar(title: Text(l.t('My progress', 'تقدّمي'))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              KhattyHeroBanner(
                title: stars > 0
                    ? l.t('Great progress!', 'تقدّم رائع!')
                    : l.t('Your stars will shine here', 'نجومك ستتألّق هنا'),
                subtitle: stars > 0
                    ? l.t(
                        'You have collected $stars stars so far. Keep going!',
                        'جمعت $stars نجوم حتى الآن. واصل التقدّم!',
                      )
                    : l.t(
                        'Practise letters and words to earn your first stars.',
                        'تدرّب على الحروف والكلمات لتحصل على أول النجوم.',
                      ),
                pose: stars > 0 ? QalloumPose.celebrate : QalloumPose.wave,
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
                    label: l.t('Stars', 'النجوم'),
                    value: l.t('$stars of $maxStars', '$stars من $maxStars'),
                    tint: KhattyColors.starSoft,
                    iconColor: KhattyColors.amber,
                  ),
                  StatCard(
                    icon: Icons.abc,
                    label: l.t('Letters copied', 'الحروف المنسوخة'),
                    value: l.t(
                      '${best.length} of $totalLetters',
                      '${best.length} من $totalLetters',
                    ),
                    tint: KhattyColors.primarySoft,
                    iconColor: KhattyColors.primary,
                  ),
                  StatCard(
                    icon: Icons.local_fire_department_outlined,
                    label: l.t('Days in a row', 'أيام متواصلة'),
                    value: '${streakDays(h)}',
                    tint: KhattyColors.amberSoft,
                    iconColor: KhattyColors.amber,
                  ),
                  StatCard(
                    icon: Icons.spellcheck_rounded,
                    label: l.t('Words done', 'الكلمات المنجزة'),
                    value: l.t(
                      '${bestStarsFor(h, wordsMap.keys).length} of ${wordsMap.length}',
                      '${bestStarsFor(h, wordsMap.keys).length} من ${wordsMap.length}',
                    ),
                    tint: KhattyColors.successSoft,
                    iconColor: KhattyColors.success,
                  ),
                  StatCard(
                    key: const Key('finger-best'),
                    icon: Icons.back_hand_outlined,
                    label: l.t('Pinch It best', 'أفضل نتيجة اقرصها'),
                    value: h.games.isEmpty
                        ? '–'
                        : '${h.games.map((g) => g.score).reduce((a, b) => a > b ? a : b)}',
                    tint: KhattyColors.pastelLavender,
                    iconColor: KhattyColors.pastelLavenderStrong,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(l.t('Letters', 'الحروف'), style: text.titleLarge),
              const SizedBox(height: 8),
              LetterStarsGrid(
                templates: lettersFor(lang).values.toList(),
                best: best,
                shrinkWrap: true,
                onTap: (letter) => openLetter(context, ref, letter),
              ),
              const SizedBox(height: 24),
              Text(
                l.t('Recent practice', 'آخر التمارين'),
                style: text.titleLarge,
              ),
              const SizedBox(height: 8),
              if (recent.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    l.t(
                      'Your practice will show up here.',
                      'ستظهر تمارينك الأخيرة هنا.',
                    ),
                  ),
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
                            PracticeKind.copy => l.t('Copied', 'نسخ'),
                            PracticeKind.trace => l.t('Traced', 'تتبّع'),
                            PracticeKind.word => l.t(
                              'Wrote a word',
                              'كتب كلمة',
                            ),
                            PracticeKind.game => l.t(
                              'Played a game',
                              'لعب لعبة',
                            ),
                          }),
                          subtitle: Text(l.formatWhen(a.at)),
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
