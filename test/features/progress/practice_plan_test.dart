import 'package:dysgraphia_app/core/models/history.dart';
import 'package:dysgraphia_app/core/models/stroke.dart';
import 'package:dysgraphia_app/features/progress/practice_plan.dart';
import 'package:flutter_test/flutter_test.dart';

Attempt a(
  String letter,
  int stars, {
  PracticeKind kind = PracticeKind.copy,
  DateTime? at,
}) => Attempt(
  letter: letter,
  kind: kind,
  stars: stars,
  overall: stars / 3,
  score: const {},
  drawing: Drawing([
    Stroke(const [StrokePoint(0, 0)]),
  ]),
  at: at,
);

History h(List<Attempt> attempts, {List<CheckRecord> checks = const []}) =>
    History(attempts: attempts, checks: checks);

void main() {
  test('teaching order has every letter exactly once', () {
    expect(teachingOrder.split('').toSet(), hasLength(26));
    expect(teachingOrder.length, 26);
  });

  group('stars', () {
    test('best copy stars per letter; tracing does not count', () {
      final hist = h([
        a('a', 1),
        a('a', 3),
        a('a', 2),
        a('b', 3, kind: PracticeKind.trace),
      ]);
      expect(bestStars(hist), {'a': 3});
      expect(totalStars(hist), 3);
    });

    test('warm-up shapes are counted separately, not as letters', () {
      final hist = h([a('a', 2), a('warmup-circle', 3), a('warmup-down', 1)]);
      expect(bestStars(hist), {'a': 2});
      expect(totalStars(hist), 2);
      expect(suggestLetters(hist), isNot(contains('warmup-down')));
      expect(bestStarsFor(hist, ['warmup-circle', 'warmup-down']), {
        'warmup-circle': 3,
        'warmup-down': 1,
      });
    });
  });

  group('streak', () {
    final today = DateTime(2026, 11, 17, 15);
    DateTime daysAgo(int n) => DateTime(2026, 11, 17 - n, 10);

    test('counts consecutive days up to today', () {
      final hist = h([
        a('a', 1, at: daysAgo(0)),
        a('a', 1, at: daysAgo(1)),
        a('a', 1, at: daysAgo(2)),
        a('a', 1, at: daysAgo(4)),
      ]);
      expect(streakDays(hist, today: today), 3);
    });

    test('yesterday still counts if today is not done yet', () {
      final hist = h([a('a', 1, at: daysAgo(1)), a('a', 1, at: daysAgo(2))]);
      expect(streakDays(hist, today: today), 2);
    });

    test('a gap of two days resets it; checks count as practice', () {
      expect(streakDays(h([a('a', 1, at: daysAgo(2))]), today: today), 0);
      final check = CheckRecord(tasks: 4, skipped: 0, at: daysAgo(0));
      expect(streakDays(h([], checks: [check]), today: today), 1);
    });

    test('nothing done: 0', () {
      expect(streakDays(History.empty, today: today), 0);
    });
  });

  group('suggestions', () {
    test('a new learner starts with the first letters of the order', () {
      expect(suggestLetters(History.empty), ['c', 'a', 'd']);
    });

    test('weak letters first, fewest stars first, then new ones', () {
      final t0 = DateTime(2026, 11, 1);
      final hist = h([
        a('c', 3, at: t0),
        a('a', 2, at: t0),
        a('d', 1, at: t0.add(const Duration(hours: 1))),
        a('g', 1, at: t0),
      ]);
      // d and g both have 1 star; g was practised longer ago.
      expect(suggestLetters(hist), ['g', 'd', 'o']);
    });

    test('mastered letters are not suggested while others remain', () {
      final hist = h([for (final c in 'cadgoq'.split('')) a(c, 3)]);
      expect(suggestLetters(hist), ['l', 'i', 't']);
    });

    test('when every letter is copied, only those below 3 stars', () {
      final allThree = h([for (final c in teachingOrder.split('')) a(c, 3)]);
      expect(suggestLetters(allThree), isEmpty);

      final someWeak = h([
        for (final c in teachingOrder.split(''))
          a(c, switch (c) {
            'k' => 2,
            's' => 1,
            _ => 3,
          }),
      ]);
      expect(suggestLetters(someWeak), ['s', 'k']);
    });
  });

  test('best finger score only compares the same settings', () {
    FingerGameRecord g(int hits, String speed) => FingerGameRecord(
      pattern: 'inOrder',
      speed: speed,
      seconds: 60,
      hits: hits,
      wrong: 0,
      missed: 0,
    );
    final h = History(games: [g(10, 'slow'), g(25, 'fast'), g(14, 'slow')]);
    int? best(String speed) =>
        bestFingerScore(h, pattern: 'inOrder', speed: speed, seconds: 60);
    expect(best('slow'), 14);
    expect(best('fast'), 25);
    expect(best('medium'), isNull);
  });

  test('a finger game keeps the streak going and counts toward today', () {
    final h = History(
      games: [
        FingerGameRecord(
          pattern: 'inOrder',
          speed: 'slow',
          seconds: 30,
          hits: 1,
          wrong: 0,
          missed: 0,
          at: DateTime(2026, 11, 18, 9),
        ),
      ],
    );
    expect(streakDays(h, today: DateTime(2026, 11, 18, 20)), 1);
    expect(todayActivityCount(h, today: DateTime(2026, 11, 18, 20)), 1);
  });

  group('recommendExercise', () {
    Attempt scored(String id, Map<String, Object?> score, {int stars = 2}) =>
        Attempt(
          letter: id,
          kind: id.startsWith('word-') ? PracticeKind.word : PracticeKind.copy,
          stars: stars,
          overall: stars / 3,
          score: score,
          drawing: Drawing([
            Stroke(const [StrokePoint(0, 0)]),
          ]),
        );

    test('highlights Writing Adventure when there is no history', () {
      final rec = recommendExercise(History.empty);
      expect(rec.target, ExerciseTarget.writingAdventure);
      expect(rec.focus, SkillFocus.newPractice);
    });

    test('highlights River Bridge when movement is weakest', () {
      final rec = recommendExercise(
        h([
          scored('d', {
            'looks': 0.9,
            'size': 0.85,
            'position': 0.8,
            'movement': 0.35,
          }, stars: 1),
        ]),
      );
      expect(rec.target, ExerciseTarget.riverBridge);
      expect(rec.focus, SkillFocus.steadyHands);
    });

    test('highlights Star Constellation when baseline is weakest', () {
      final rec = recommendExercise(
        h([
          scored('g', {
            'looks': 0.9,
            'size': 0.85,
            'position': 0.3,
            'movement': 0.9,
          }, stars: 1),
        ]),
      );
      expect(rec.target, ExerciseTarget.starConstellation);
      expect(rec.focus, SkillFocus.baseline);
    });

    test('highlights Writing Adventure when shape or size is weakest', () {
      final shapeRec = recommendExercise(
        h([
          scored('d', {
            'looks': 0.3,
            'size': 0.8,
            'position': 0.8,
            'movement': 0.9,
          }, stars: 1),
        ]),
      );
      expect(shapeRec.target, ExerciseTarget.writingAdventure);
      expect(shapeRec.focus, SkillFocus.letterShape);
      expect(shapeRec.itemId, 'd');

      final sizeRec = recommendExercise(
        h([
          scored('g', {
            'looks': 0.85,
            'size': 0.35,
            'position': 0.8,
            'movement': 0.9,
          }, stars: 1),
        ]),
      );
      expect(sizeRec.target, ExerciseTarget.writingAdventure);
      expect(sizeRec.focus, SkillFocus.letterSize);
      expect(sizeRec.itemId, 'g');
    });

    test('highlights Writing Adventure when spacing is weakest', () {
      final rec = recommendExercise(
        h([
          scored('word-dog', {
            'looks': 0.85,
            'size': 0.85,
            'baseline': 0.85,
            'spacing': 0.3,
          }, stars: 1),
        ]),
      );
      expect(rec.target, ExerciseTarget.writingAdventure);
      expect(rec.focus, SkillFocus.wordSpacing);
      expect(rec.itemId, 'word-dog');
    });

    test('highlights Writing Adventure when all skills are already strong', () {
      final rec = recommendExercise(
        h([
          scored('a', {
            'looks': 0.95,
            'size': 0.9,
            'position': 0.92,
            'movement': 0.9,
          }, stars: 3),
        ]),
      );
      expect(rec.target, ExerciseTarget.writingAdventure);
      expect(rec.focus, SkillFocus.newPractice);
    });

    test('rotates from motor game to Writing Adventure after playing the picked game', () {
      final afterRiver = recommendExercise(
        h([
          scored('d', {
            'looks': 0.9,
            'size': 0.85,
            'position': 0.8,
            'movement': 0.35,
          }, stars: 1),
          a('game-river-bridge', 3),
        ]),
      );
      expect(afterRiver.target, ExerciseTarget.writingAdventure);
      expect(afterRiver.focus, SkillFocus.steadyHands);
      expect(afterRiver.itemId, 'd');

      final afterStars = recommendExercise(
        h([
          scored('g', {
            'looks': 0.9,
            'size': 0.85,
            'position': 0.3,
            'movement': 0.9,
          }, stars: 1),
          a('game-star-constellation', 3),
        ]),
      );
      expect(afterStars.target, ExerciseTarget.writingAdventure);
      expect(afterStars.focus, SkillFocus.baseline);
      expect(afterStars.itemId, 'g');
    });
  });
}
