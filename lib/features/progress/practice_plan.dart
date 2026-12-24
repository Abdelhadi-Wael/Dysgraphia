import '../../core/i18n/app_language.dart';
import '../../core/models/history.dart';
import '../words/word_templates.dart';

/// Order in which new English letters are suggested: by shared movements, as
/// handwriting programmes often group them, so each new letter builds on
/// the last. Round letters that start like "c" first, then straight-line
/// letters, then arches, then diagonals and the rest.
const teachingOrder =
    'cadgoq'
    'lit'
    'nmhrbp'
    'uyvw'
    'ejkfsxz';

/// Order in which new Arabic letters are suggested: grouped by shared stroke
/// families so each letter builds on the last (28 letters).
const arabicTeachingOrder =
    'ابتثني'
    'دذرزوجحخ'
    'سشصضطظ'
    'عغفقكلمه';

String teachingOrderFor(AppLanguage language) =>
    language.isArabic ? arabicTeachingOrder : teachingOrder;

int letterCountFor(AppLanguage language) => teachingOrderFor(language).length;

final _englishLetterIds = teachingOrder.split('').toSet();
final _arabicLetterIds = arabicTeachingOrder.split('').toSet();

Set<String> _letterIdsFor(AppLanguage language) =>
    language.isArabic ? _arabicLetterIds : _englishLetterIds;

/// Best stars per letter from copy attempts (copying is the real test;
/// tracing is guided). Letters never copied are missing. Warm-up shapes and
/// letters from the other language track are left out.
Map<String, int> bestStars(
  History h, {
  AppLanguage language = AppLanguage.en,
}) => bestStarsFor(h, _letterIdsFor(language));

/// Best copy stars for the given template ids only (letters, shapes or
/// words).
Map<String, int> bestStarsFor(History h, Iterable<String> ids) {
  final wanted = ids.toSet();
  final best = <String, int>{};
  for (final a in h.attempts) {
    if (a.kind == PracticeKind.trace || !wanted.contains(a.letter)) continue;
    final old = best[a.letter];
    if (old == null || a.stars > old) best[a.letter] = a.stars;
  }
  return best;
}

/// Sum of the best stars of every letter in [language] (at most 3 × 26 = 78
/// for English, 3 × 28 = 84 for Arabic).
int totalStars(History h, {AppLanguage language = AppLanguage.en}) =>
    bestStars(h, language: language).values.fold(0, (a, b) => a + b);

int maxStarsFor(AppLanguage language) => letterCountFor(language) * 3;

/// Days in a row with any practice, counting back from [today]. Practising
/// yesterday but not yet today keeps the streak alive.
int streakDays(History h, {DateTime? today}) {
  final days = {
    for (final a in h.attempts) _day(a.at.toLocal()),
    for (final c in h.checks) _day(c.at.toLocal()),
    for (final g in h.games) _day(g.at.toLocal()),
  };
  var day = _day((today ?? DateTime.now()).toLocal());
  // Step back by calendar days, not 24 hours (daylight saving changes).
  if (!days.contains(day)) day = DateTime(day.year, day.month, day.day - 1);
  var streak = 0;
  while (days.contains(day)) {
    streak++;
    day = DateTime(day.year, day.month, day.day - 1);
  }
  return streak;
}

DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

/// How many activities (attempts + checks + finger games) the learner
/// completed today.
int todayActivityCount(History h, {DateTime? today}) {
  final target = _day((today ?? DateTime.now()).toLocal());
  var count = 0;
  for (final a in h.attempts) {
    if (_day(a.at.toLocal()) == target) count++;
  }
  for (final c in h.checks) {
    if (_day(c.at.toLocal()) == target) count++;
  }
  for (final g in h.games) {
    if (_day(g.at.toLocal()) == target) count++;
  }
  return count;
}

/// Up to [count] letters to practise today: first letters already copied
/// that still need work (fewest stars first, least recently practised
/// first), then new letters in [teachingOrderFor]. At most two "needs work"
/// letters, so every day also brings something new while letters remain.
List<String> suggestLetters(
  History h, {
  int count = 3,
  AppLanguage language = AppLanguage.en,
}) {
  final order = teachingOrderFor(language);
  final best = bestStars(h, language: language);
  final lastPractised = <String, DateTime>{};
  for (final a in h.attempts) {
    lastPractised[a.letter] = a.at;
  }

  final weak =
      [
        for (final e in best.entries)
          if (e.value < 3) e.key,
      ]..sort((a, b) {
        final byStars = best[a]!.compareTo(best[b]!);
        return byStars != 0
            ? byStars
            : lastPractised[a]!.compareTo(lastPractised[b]!);
      });
  final fresh = [
    for (final c in order.split(''))
      if (!best.containsKey(c)) c,
  ];

  final pick = <String>[...weak.take(fresh.isEmpty ? count : 2)];
  for (final c in [...fresh, ...weak]) {
    if (pick.length >= count) break;
    if (!pick.contains(c)) pick.add(c);
  }
  return pick;
}

/// Best Pinch It score with these settings, if played before.
int? bestFingerScore(
  History h, {
  required String pattern,
  required String speed,
  required int seconds,
}) {
  int? best;
  for (final g in h.games) {
    if (g.pattern != pattern || g.speed != speed || g.seconds != seconds) {
      continue;
    }
    if (best == null || g.score > best) best = g.score;
  }
  return best;
}

/// Which Games Hub card Qalloum highlights as the recommended pick.
enum ExerciseTarget {
  riverBridge,
  starConstellation,
  pinchIt,
  writingAdventure,
}

/// Plain-language skill area the child is working to improve.
enum SkillFocus {
  steadyHands,
  baseline,
  letterShape,
  letterSize,
  wordSpacing,
  newPractice,
}

class ExerciseRecommendation {
  const ExerciseRecommendation({
    required this.target,
    required this.focus,
    this.itemId,
  });

  final ExerciseTarget target;
  final SkillFocus focus;

  /// Specific weak letter (e.g. "d") or word id (e.g. "word-dog") when
  /// applicable, so Qalloum can mention it by name.
  final String? itemId;
}

const _riverBridgeId = 'game-river-bridge';
const _starConstellationId = 'game-star-constellation';

/// Picks which Games Hub activity to highlight based on the learner's weakest
/// recent handwriting sub-score (`movement`, `baseline`, `looks`, `size`,
/// `spacing`). Newer attempts carry more weight so the pick adapts quickly.
///
/// If the pick is a motor game (`riverBridge` or `starConstellation`) and the
/// child just played that game since their last handwriting attempt, it
/// rotates to `letters` so they apply the warm-up directly to writing.
ExerciseRecommendation recommendExercise(
  History h, {
  AppLanguage language = AppLanguage.en,
}) {
  final letterIds = _letterIdsFor(language);
  final wordIds = practiceWordsFor(language).keys.toSet();

  // Up to the last 20 scored handwriting attempts in this language, plus
  // track whether a motor warm-up game was played after the last writing try.
  final recent = <Attempt>[];
  var lastHandwritingIdx = -1;
  var lastRiverBridgeIdx = -1;
  var lastStarConstellationIdx = -1;
  for (var i = h.attempts.length - 1; i >= 0; i--) {
    final a = h.attempts[i];
    if (lastRiverBridgeIdx == -1 && a.letter.startsWith(_riverBridgeId)) {
      lastRiverBridgeIdx = i;
    } else if (lastStarConstellationIdx == -1 &&
        a.letter.startsWith(_starConstellationId)) {
      lastStarConstellationIdx = i;
    }
    if (!letterIds.contains(a.letter) && !wordIds.contains(a.letter)) continue;
    if (lastHandwritingIdx == -1) lastHandwritingIdx = i;
    if (a.score.isEmpty || recent.length >= 20) continue;
    recent.add(a);
  }

  if (recent.isEmpty) {
    return const ExerciseRecommendation(
      target: ExerciseTarget.writingAdventure,
      focus: SkillFocus.newPractice,
    );
  }

  double? weightedMean(double? Function(Attempt) pick) {
    var sum = 0.0;
    var weights = 0.0;
    for (var i = 0; i < recent.length; i++) {
      final v = pick(recent[i]);
      if (v == null) continue;
      final w = 1.0 - (i / 20) * 0.5;
      sum += v * w;
      weights += w;
    }
    return weights == 0 ? null : sum / weights;
  }

  final movement = weightedMean(
    (a) => (a.score['movement'] as num?)?.toDouble(),
  );
  final baseline = weightedMean(
    (a) =>
        (a.score['position'] as num?)?.toDouble() ??
        (a.score['baseline'] as num?)?.toDouble(),
  );
  final looks = weightedMean((a) => (a.score['looks'] as num?)?.toDouble());
  final size = weightedMean((a) => (a.score['size'] as num?)?.toDouble());
  final spacing = weightedMean((a) => (a.score['spacing'] as num?)?.toDouble());

  final scores = <SkillFocus, double>{
    SkillFocus.steadyHands: ?movement,
    SkillFocus.baseline: ?baseline,
    SkillFocus.letterShape: ?looks,
    SkillFocus.letterSize: ?size,
    SkillFocus.wordSpacing: ?spacing,
  };

  if (scores.isEmpty) {
    return const ExerciseRecommendation(
      target: ExerciseTarget.writingAdventure,
      focus: SkillFocus.newPractice,
    );
  }

  final weakest = scores.entries.reduce((a, b) => a.value <= b.value ? a : b);
  if (weakest.value >= 0.85) {
    return const ExerciseRecommendation(
      target: ExerciseTarget.writingAdventure,
      focus: SkillFocus.newPractice,
    );
  }

  final nextLetters = suggestLetters(h, count: 1, language: language);
  final weakLetter = nextLetters.isNotEmpty
      ? nextLetters.first
      : teachingOrderFor(language)[0];

  switch (weakest.key) {
    case SkillFocus.steadyHands:
      if (lastRiverBridgeIdx > lastHandwritingIdx) {
        return ExerciseRecommendation(
          target: ExerciseTarget.writingAdventure,
          focus: SkillFocus.steadyHands,
          itemId: weakLetter,
        );
      }
      return const ExerciseRecommendation(
        target: ExerciseTarget.riverBridge,
        focus: SkillFocus.steadyHands,
      );
    case SkillFocus.baseline:
      if (lastStarConstellationIdx > lastHandwritingIdx) {
        return ExerciseRecommendation(
          target: ExerciseTarget.writingAdventure,
          focus: SkillFocus.baseline,
          itemId: weakLetter,
        );
      }
      return const ExerciseRecommendation(
        target: ExerciseTarget.starConstellation,
        focus: SkillFocus.baseline,
      );
    case SkillFocus.letterShape:
      return ExerciseRecommendation(
        target: ExerciseTarget.writingAdventure,
        focus: SkillFocus.letterShape,
        itemId: weakLetter,
      );
    case SkillFocus.letterSize:
      return ExerciseRecommendation(
        target: ExerciseTarget.writingAdventure,
        focus: SkillFocus.letterSize,
        itemId: weakLetter,
      );
    case SkillFocus.wordSpacing:
      final wordStars = bestStarsFor(h, wordIds);
      String? weakWord;
      var minStars = 4;
      for (final e in wordStars.entries) {
        if (e.value < minStars) {
          minStars = e.value;
          weakWord = e.key;
        }
      }
      weakWord ??= wordIds.first;
      return ExerciseRecommendation(
        target: ExerciseTarget.writingAdventure,
        focus: SkillFocus.wordSpacing,
        itemId: weakWord,
      );
    case SkillFocus.newPractice:
      return const ExerciseRecommendation(
        target: ExerciseTarget.writingAdventure,
        focus: SkillFocus.newPractice,
      );
  }
}
