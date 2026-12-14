import '../../core/i18n/app_language.dart';
import '../../core/models/history.dart';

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
