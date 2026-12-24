import 'package:dysgraphia_app/app.dart';
import 'package:dysgraphia_app/core/models/history.dart';
import 'package:dysgraphia_app/core/models/profile.dart';
import 'package:dysgraphia_app/core/state/app_data.dart';
import 'package:dysgraphia_app/features/games/river_bridge_page.dart';
import 'package:dysgraphia_app/features/games/star_constellation_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_flow_test.dart' show MemoryStore;

void main() {
  testWidgets(
    'StarConstellationPage completes level 1 and saves game attempt',
    (tester) async {
      final sami = Profile.create(name: 'Sami');
      final store = MemoryStore()..profiles = [sami];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [progressStoreProvider.overrideWithValue(store)],
          child: MaterialApp(
            theme: DysgraphiaApp.theme(Brightness.light),
            home: const StarConstellationPage(level: 1),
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

      // Level 1 (4 stars)
      for (final (x, y) in const [
        (0.22, 0.56),
        (0.40, 0.68),
        (0.60, 0.68),
        (0.78, 0.52),
      ]) {
        await tapNorm(x, y);
      }

      expect(find.text('Level 1 Complete!'), findsOneWidget);
      final h = store.histories[sami.id]!;
      expect(h.attempts.single.kind, PracticeKind.game);
      expect(
        h.attempts.single.letter,
        StarConstellationLevelsPage.levels.first.id,
      );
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
