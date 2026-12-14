import '../../core/i18n/app_language.dart';
import '../../core/models/history.dart';
import '../progress/practice_plan.dart';

/// A stage of the writing journey: letters that share movements.
class JourneyLevel {
  const JourneyLevel(this.id, this.name, this.letters);

  final String id;
  final String name;

  /// New letters introduced in this level, in order.
  final String letters;
}

/// The three English levels follow [teachingOrder]: round letters, then
/// straight lines and arches, then slants and the rest.
const journeyLevels = [
  JourneyLevel('A', 'Round letters', 'cadgoq'),
  JourneyLevel('B', 'Lines and arches', 'litnmhrbp'),
  JourneyLevel('C', 'Slants and more', 'uyvwejkfsxz'),
];

/// The four Arabic levels follow [arabicTeachingOrder] (28 letters total).
const arabicJourneyLevels = [
  JourneyLevel('١', 'الخطوط والأطباق', 'ابتثني'),
  JourneyLevel('٢', 'الأقواس والمنحنيات', 'دذرزوجحخ'),
  JourneyLevel('٣', 'الأسنان والحلقات', 'سشصضطظ'),
  JourneyLevel('٤', 'الرؤوس والدوائر', 'عغفقكلمه'),
];

List<JourneyLevel> journeyLevelsFor(AppLanguage language) =>
    language.isArabic ? arabicJourneyLevels : journeyLevels;

/// One stop on the journey: a short session that warms up with a shape,
/// teaches one new letter and reviews an earlier one.
class Challenge {
  const Challenge({
    required this.number,
    required this.displayNumber,
    required this.level,
    required this.letter,
    required this.warmUp,
    this.language = AppLanguage.en,
  });

  /// Persisted challenge id (1..26 for English, 101..128 for Arabic so the
  /// two language tracks never collide in history).
  final int number;

  /// 1-based position within this language's journey (1..26 or 1..28).
  final int displayNumber;
  final JourneyLevel level;
  final String letter;

  /// Id of the warm-up shape that trains this letter's main movement.
  final String warmUp;
  final AppLanguage language;
}

/// Warm-up shape for each letter: the movement it relies on most.
const _warmUpFor = {
  // English
  'c': 'warmup-circle',
  'a': 'warmup-circle',
  'd': 'warmup-down',
  'g': 'warmup-waves',
  'o': 'warmup-circle',
  'q': 'warmup-down',
  'l': 'warmup-down',
  'i': 'warmup-down',
  't': 'warmup-across',
  'n': 'warmup-waves',
  'm': 'warmup-waves',
  'h': 'warmup-down',
  'r': 'warmup-waves',
  'b': 'warmup-circle',
  'p': 'warmup-down',
  'u': 'warmup-waves',
  'y': 'warmup-slants',
  'v': 'warmup-slants',
  'w': 'warmup-zigzag',
  'e': 'warmup-across',
  'j': 'warmup-down',
  'k': 'warmup-slants',
  'f': 'warmup-across',
  's': 'warmup-waves',
  'x': 'warmup-slants',
  'z': 'warmup-zigzag',
  // Arabic
  'ا': 'warmup-down',
  'ب': 'warmup-across',
  'ت': 'warmup-across',
  'ث': 'warmup-across',
  'ن': 'warmup-waves',
  'ي': 'warmup-waves',
  'د': 'warmup-slants',
  'ذ': 'warmup-slants',
  'ر': 'warmup-waves',
  'ز': 'warmup-waves',
  'و': 'warmup-circle',
  'ج': 'warmup-circle',
  'ح': 'warmup-circle',
  'خ': 'warmup-circle',
  'س': 'warmup-waves',
  'ش': 'warmup-waves',
  'ص': 'warmup-circle',
  'ض': 'warmup-circle',
  'ط': 'warmup-down',
  'ظ': 'warmup-down',
  'ع': 'warmup-circle',
  'غ': 'warmup-circle',
  'ف': 'warmup-circle',
  'ق': 'warmup-circle',
  'ك': 'warmup-down',
  'ل': 'warmup-down',
  'م': 'warmup-circle',
  'ه': 'warmup-circle',
};

List<Challenge> _buildJourney(
  List<JourneyLevel> levels, {
  required int idOffset,
  required AppLanguage language,
}) =>
    [
          for (final level in levels)
            for (final l in level.letters.split('')) (level, l),
        ].indexed
        .map((e) {
          final (i, (level, letter)) = e;
          return Challenge(
            number: idOffset + i + 1,
            displayNumber: i + 1,
            level: level,
            letter: letter,
            warmUp: _warmUpFor[letter]!,
            language: language,
          );
        })
        .toList(growable: false);

/// All English challenges in order (ids 1..26).
final List<Challenge> journey = _buildJourney(
  journeyLevels,
  idOffset: 0,
  language: AppLanguage.en,
);

/// All Arabic challenges in order (ids 101..128).
final List<Challenge> arabicJourney = _buildJourney(
  arabicJourneyLevels,
  idOffset: 100,
  language: AppLanguage.ar,
);

List<Challenge> journeyFor(AppLanguage language) =>
    language.isArabic ? arabicJourney : journey;

Challenge challengeNumber(int n, {AppLanguage language = AppLanguage.en}) =>
    journeyFor(language)[n - 1];

Set<int> completedChallenges(History h) => {
  for (final c in h.challenges) c.number,
};

/// The next challenge to do in [language]: the first one not finished yet.
/// Null when the whole journey is done.
Challenge? currentChallenge(
  History h, {
  AppLanguage language = AppLanguage.en,
}) {
  final done = completedChallenges(h);
  for (final c in journeyFor(language)) {
    if (!done.contains(c.number)) return c;
  }
  return null;
}

/// Finishing a challenge unlocks the next one, whatever the stars, so a
/// child who struggles is never stuck; weak letters come back as reviews.
/// With [all] (a developer option) every challenge is open.
bool isUnlocked(History h, Challenge c, {bool all = false}) {
  if (all) return true;
  final current = currentChallenge(h, language: c.language);
  return current == null || c.number <= current.number;
}

/// Best stars ever earned in challenge [n], or null if not finished.
int? challengeStars(History h, int n) {
  int? best;
  for (final c in h.challenges) {
    if (c.number == n && (best == null || c.stars > best)) best = c.stars;
  }
  return best;
}

/// Which earlier letter to review in [c]: the one with the fewest best
/// stars, and among equals the one practised longest ago. Null in the
/// first challenge.
String? reviewLetter(History h, Challenge c) {
  final earlier = [
    for (final e in journeyFor(c.language))
      if (e.number < c.number) e.letter,
  ];
  if (earlier.isEmpty) return null;
  final best = bestStars(h, language: c.language);
  final last = <String, DateTime>{};
  for (final a in h.attempts) {
    last[a.letter] = a.at;
  }
  final never = DateTime.fromMillisecondsSinceEpoch(0);
  earlier.sort((a, b) {
    final byStars = (best[a] ?? 0).compareTo(best[b] ?? 0);
    if (byStars != 0) return byStars;
    return (last[a] ?? never).compareTo(last[b] ?? never);
  });
  return earlier.first;
}

/// Progress through [level]: (finished challenges, total).
(int, int) levelProgress(
  History h,
  JourneyLevel level, {
  AppLanguage language = AppLanguage.en,
}) {
  final inLevel = journeyFor(language).where((c) => c.level == level);
  final done = completedChallenges(h);
  return (inLevel.where((c) => done.contains(c.number)).length, inLevel.length);
}
