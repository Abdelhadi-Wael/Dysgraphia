import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/state/app_data.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_components.dart';
import '../../core/widgets/khatty_mascot.dart';
import '../letters/letters_page.dart';
import '../progress/practice_plan.dart';
import 'word_templates.dart';

/// Child-friendly Word Builder hub: lets the learner continue the next
/// unfinished word or choose any word group and word to practise.
class WordHubPage extends ConsumerWidget {
  const WordHubPage({super.key});

  /// Returns `(wordId, queue)` for the best next word to practise:
  /// first an unattempted word, otherwise the lowest-star word.
  static (String, List<String>) nextWordTarget(Map<String, int> best) {
    for (final group in wordGroups) {
      for (var i = 0; i < group.words.length; i++) {
        final id = 'word-${group.words[i]}';
        if (!best.containsKey(id)) {
          return (id, [for (final w in group.words.skip(i + 1)) 'word-$w']);
        }
      }
    }
    var weakestGroup = wordGroups.first;
    var weakestIndex = 0;
    var lowestStars = 4;
    for (final group in wordGroups) {
      for (var i = 0; i < group.words.length; i++) {
        final stars = best['word-${group.words[i]}'] ?? 0;
        if (stars < lowestStars) {
          lowestStars = stars;
          weakestGroup = group;
          weakestIndex = i;
        }
      }
    }
    final words = weakestGroup.words;
    return (
      'word-${words[weakestIndex]}',
      [for (final w in words.skip(weakestIndex + 1)) 'word-$w'],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider).value;
    if (data == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final history = data.history;
    final wordBest = bestStarsFor(history, practiceWords.keys);
    final wordsDone = wordBest.length;
    final (nextId, nextQueue) = nextWordTarget(wordBest);
    final nextWord = practiceWords[nextId]!.word;
    final text = Theme.of(context).textTheme;

    const groupColors = [
      KhattyColors.pastelLavender,
      KhattyColors.pastelSky,
      KhattyColors.pastelMint,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Word Builder')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                KhattyHeroBanner(
                  title: 'Build short words',
                  subtitle: wordsDone == 0
                      ? 'Watch how each letter connects, then write the word.'
                      : 'You have practised $wordsDone of ${practiceWords.length} words.',
                  pose: QalloumPose.wave,
                  mascotHeight: 80,
                  background: KhattyColors.pastelLavender,
                  footer: Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      key: const Key('word-hub-continue'),
                      onPressed: () =>
                          openWord(context, ref, nextId, queue: nextQueue),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(
                        wordsDone == 0
                            ? 'Start with "$nextWord"'
                            : 'Continue: "$nextWord"',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                for (var gIndex = 0; gIndex < wordGroups.length; gIndex++) ...[
                  if (gIndex > 0) const SizedBox(height: 14),
                  _WordGroupCard(
                    group: wordGroups[gIndex],
                    background: groupColors[gIndex % groupColors.length],
                    best: wordBest,
                    text: text,
                    onDoAll: () {
                      final words = wordGroups[gIndex].words;
                      openWord(
                        context,
                        ref,
                        'word-${words.first}',
                        queue: [for (final w in words.skip(1)) 'word-$w'],
                      );
                    },
                    onOpenWord: (word) => openWord(context, ref, 'word-$word'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WordGroupCard extends StatelessWidget {
  const _WordGroupCard({
    required this.group,
    required this.background,
    required this.best,
    required this.text,
    required this.onDoAll,
    required this.onOpenWord,
  });

  final WordGroup group;
  final Color background;
  final Map<String, int> best;
  final TextTheme text;
  final VoidCallback onDoAll;
  final ValueChanged<String> onOpenWord;

  @override
  Widget build(BuildContext context) {
    final doneInGroup = group.words
        .where((w) => best.containsKey('word-$w'))
        .length;
    return KhattyPastelCard(
      background: background,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.name,
                      style: text.titleMedium?.copyWith(
                        color: KhattyColors.childInk,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '$doneInGroup of ${group.words.length} done',
                      style: text.bodySmall?.copyWith(
                        color: KhattyColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: onDoAll,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Do all'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final w in group.words)
                _WordTile(
                  word: w,
                  stars: best['word-$w'] ?? 0,
                  onTap: () => onOpenWord(w),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WordTile extends StatelessWidget {
  const _WordTile({
    required this.word,
    required this.stars,
    required this.onTap,
  });

  final String word;
  final int stars;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: KhattyColors.surfaceCard,
      borderRadius: BorderRadius.circular(KhattyRadii.card),
      child: InkWell(
        key: Key('word-hub-tile-$word'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(KhattyRadii.card),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(KhattyRadii.card),
            border: Border.all(
              color: stars > 0 ? KhattyColors.star : KhattyColors.surfaceBorder,
              width: stars > 0 ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                word,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: KhattyColors.childInk,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              KhattyStarRow(stars: stars, size: 15, spacing: 2),
            ],
          ),
        ),
      ),
    );
  }
}
