import 'package:dysgraphia_app/app.dart';
import 'package:dysgraphia_app/core/models/history.dart';
import 'package:dysgraphia_app/core/models/profile.dart';
import 'package:dysgraphia_app/core/models/stroke.dart';
import 'package:dysgraphia_app/core/state/app_data.dart';
import 'package:dysgraphia_app/features/assessment/assessment_result.dart';
import 'package:dysgraphia_app/features/assessment/assessment_scorer.dart';
import 'package:dysgraphia_app/features/assessment/assessment_task.dart';
import 'package:dysgraphia_app/features/games/river_bridge_page.dart';
import 'package:dysgraphia_app/features/games/star_constellation_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_flow_test.dart' show MemoryStore;

void main() {
  test('AssessmentScorer scores completed tasks and returns 0 for skipped', () {
    final drawing = Drawing([
      Stroke([
        for (var i = 0; i <= 10; i++)
          StrokePoint(i * 0.4, -0.5 + (i % 2) * 0.5, t: i * 30),
      ]),
    ]);
    final result = AssessmentResult(
      tasks: [
        TaskResult(
          task: defaultAssessmentTasks[0],
          startedAt: DateTime.now(),
          duration: const Duration(seconds: 5),
          drawing: drawing,
        ),
        TaskResult(
          task: defaultAssessmentTasks[1],
          startedAt: DateTime.now(),
          duration: const Duration(seconds: 4),
          drawing: drawing,
        ),
        TaskResult(
          task: defaultAssessmentTasks[2],
          startedAt: DateTime.now(),
          duration: const Duration(seconds: 1),
          drawing: Drawing(const []),
        ),
      ],
    );

    final score = const AssessmentScorer().score(result);
    expect(score.completedCount, 2);
    expect(score.totalCount, 3);
    expect(score.taskScores['shapes'], greaterThan(0.5));
    expect(score.taskScores['alphabet_a_m'], greaterThan(0.5));
    expect(score.taskScores['alphabet_n_z'], 0.0);
    expect(score.overall, inInclusiveRange(0.3, 1.0));
  });

  testWidgets(
    'StarConstellationPage plays through all 3 skies and saves game attempt',
    (tester) async {
      final sami = Profile.create(name: 'Sami');
      final store = MemoryStore()..profiles = [sami];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [progressStoreProvider.overrideWithValue(store)],
          child: MaterialApp(
            theme: DysgraphiaApp.theme(Brightness.light),
            home: const StarConstellationPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final board = find.byKey(const Key('constellation-board'));
      final rect = tester.getRect(board);
      Future<void> tapNorm(double nx, double ny) async {
        await tester.tapAt(
          Offset(rect.left + rect.width * nx, rect.top + rect.height * ny),
        );
        await tester.pumpAndSettle();
      }

      // Round 1 (4 stars)
      for (final (x, y) in const [
        (0.22, 0.56),
        (0.40, 0.68),
        (0.60, 0.68),
        (0.78, 0.52),
      ]) {
        await tapNorm(x, y);
      }
      // Round 2 (5 stars)
      for (final (x, y) in const [
        (0.20, 0.64),
        (0.35, 0.36),
        (0.50, 0.56),
        (0.65, 0.36),
        (0.80, 0.64),
      ]) {
        await tapNorm(x, y);
      }
      // Round 3 (5 stars)
      for (final (x, y) in const [
        (0.50, 0.22),
        (0.70, 0.46),
        (0.50, 0.72),
        (0.30, 0.46),
        (0.50, 0.46),
      ]) {
        await tapNorm(x, y);
      }

      expect(find.text('Constellations complete!'), findsOneWidget);
      final h = store.histories[sami.id]!;
      expect(h.attempts.single.kind, PracticeKind.game);
      expect(h.attempts.single.letter, StarConstellationPage.gameId);
      expect(h.attempts.single.stars, 3);
    },
  );

  testWidgets(
    'RiverBridgePage responds to gentle retry when drifting off path',
    (tester) async {
      final store = MemoryStore()..profiles = [Profile.create(name: 'Sami')];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [progressStoreProvider.overrideWithValue(store)],
          child: MaterialApp(
            theme: DysgraphiaApp.theme(Brightness.light),
            home: const RiverBridgePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final board = find.byKey(const Key('river-bridge-board'));
      final rect = tester.getRect(board);
      final start = Offset(
        rect.left + rect.width * 0.1,
        rect.top + rect.height * 0.62,
      );
      final gesture = await tester.startGesture(start);
      // Drift far down into the river -> triggers gentle retry
      await gesture.moveTo(
        Offset(rect.left + rect.width * 0.3, rect.top + rect.height * 0.96),
      );
      await gesture.up();
      await tester.pumpAndSettle();

      expect(
        find.text("No worries! Let's try crossing again."),
        findsOneWidget,
      );
    },
  );
}
