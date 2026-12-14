import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/i18n/l10n.dart';
import '../../core/models/history.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_components.dart';
import '../../core/widgets/khatty_mascot.dart';
import '../fingers/finger_game_page.dart';
import '../progress/practice_plan.dart';
import '../templates/letter_page.dart';
import '../templates/warmup_shapes.dart';
import '../words/word_page.dart';
import '../words/word_templates.dart';
import 'letter_stars_grid.dart';

/// Opens a letter or warm-up shape for the current profile; results are
/// saved.
void openLetter(
  BuildContext context,
  WidgetRef ref,
  String letter, {
  List<String> queue = const [],
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => LetterPage(
      letter: letter,
      queue: queue,
      onAttempt: ref.read(appDataProvider.notifier).addAttempt,
    ),
  ),
);

/// Opens Pinch It (the camera finger warm-up game) for the current profile;
/// rounds are saved.
void openFingerGame(BuildContext context, WidgetRef ref) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FingerGamePage(
          onFinished: ref.read(appDataProvider.notifier).addFingerGame,
          bestScore: (s) => bestFingerScore(
            ref.read(appDataProvider).value?.history ?? History.empty,
            pattern: s.pattern.name,
            speed: s.speed.name,
            seconds: s.length.inSeconds,
          ),
        ),
      ),
    );

/// Opens a word (id "word-cat") for the current profile; results are saved.
void openWord(
  BuildContext context,
  WidgetRef ref,
  String id, {
  List<String> queue = const [],
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => WordPage(
      word: id,
      queue: queue,
      onAttempt: ref.read(appDataProvider.notifier).addAttempt,
    ),
  ),
);

/// Free practice: warm-up shapes, every letter and short words, with best
/// stars.
class LettersPage extends ConsumerWidget {
  const LettersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider).value;
    if (data == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final lang = ref.watch(effectiveLanguageProvider);
    final l = context.l10n;
    final history = data.history;
    final text = Theme.of(context).textTheme;
    final shapeIds = warmUpShapes.keys.toList();
    final letterTemplates = lettersFor(lang).values.toList();
    final groups = wordGroupsFor(lang);
    final wordBest = bestStarsFor(history, practiceWordsFor(lang).keys);
    return Scaffold(
      appBar: AppBar(title: Text(l.t('Practise', 'التمرين'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          KhattyHeroBanner(
            title: l.t('What shall we practise?', 'على ماذا نتدرّب اليوم؟'),
            subtitle: l.t(
              'Pick warm-ups, letters, or words with Qalloum.',
              'اختر الإحماء أو الحروف أو الكلمات مع قلّوم.',
            ),
            pose: QalloumPose.idle,
            mascotHeight: 68,
            background: KhattyColors.childSky,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(l.t('Warm-up', 'الإحماء'), style: text.titleLarge),
              ),
              TextButton.icon(
                onPressed: () => openLetter(
                  context,
                  ref,
                  shapeIds.first,
                  queue: shapeIds.sublist(1),
                ),
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(l.t('Do them all', 'كلها')),
              ),
            ],
          ),
          const SizedBox(height: 4),
          KhattyPastelCard(
            key: const Key('finger-game-card'),
            background: KhattyColors.starSoft,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            onTap: () => openFingerGame(context, ref),
            child: Row(
              children: [
                const SizedBox(width: 48, height: 48, child: HandPicture()),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.t('Pinch It', 'اقرصها'),
                        style: text.titleMedium?.copyWith(
                          color: KhattyColors.childInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        l.t(
                          'Touch your thumb to each finger. Uses the camera.',
                          'المس إبهامك بكل إصبع. تستخدم الكاميرا.',
                        ),
                        style: text.bodySmall?.copyWith(
                          color: KhattyColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: KhattyColors.childInk,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          LetterStarsGrid(
            templates: warmUpShapes.values.toList(),
            best: bestStarsFor(history, shapeIds),
            shrinkWrap: true,
            onTap: (id) => openLetter(context, ref, id),
          ),
          const SizedBox(height: 16),
          Text(l.t('Letters', 'الحروف'), style: text.titleLarge),
          const SizedBox(height: 4),
          LetterStarsGrid(
            templates: letterTemplates,
            best: bestStars(history, language: lang),
            shrinkWrap: true,
            onTap: (letter) => openLetter(context, ref, letter),
          ),
          const SizedBox(height: 16),
          Text(l.t('Words', 'الكلمات'), style: text.titleLarge),
          for (final g in groups) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: Text(g.name, style: text.titleSmall)),
                TextButton.icon(
                  onPressed: () => openWord(
                    context,
                    ref,
                    'word-${g.words.first}',
                    queue: [for (final w in g.words.skip(1)) 'word-$w'],
                  ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(l.t('Do them all', 'كلها')),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final w in g.words)
                  WordTile(
                    word: w,
                    stars: wordBest['word-$w'],
                    onTap: () => openWord(context, ref, 'word-$w'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// A practice word with its best stars.
class WordTile extends StatelessWidget {
  const WordTile({
    super.key,
    required this.word,
    required this.stars,
    required this.onTap,
  });

  final String word;
  final int? stars;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      key: Key('word-tile-$word'),
      clipBehavior: Clip.antiAlias,
      color: KhattyColors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(KhattyRadii.card),
        side: const BorderSide(color: KhattyColors.surfaceBorder),
      ),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 104,
          height: 84,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                word,
                style: text.headlineSmall?.copyWith(
                  color: KhattyColors.childInk,
                ),
              ),
              const SizedBox(height: 4),
              stars == null
                  ? Text(
                      context.l10n.t('New', 'جديد'),
                      style: text.labelMedium?.copyWith(
                        color: KhattyColors.textMuted,
                      ),
                    )
                  : KhattyStarRow(stars: stars!, size: 18, spacing: 1),
            ],
          ),
        ),
      ),
    );
  }
}
