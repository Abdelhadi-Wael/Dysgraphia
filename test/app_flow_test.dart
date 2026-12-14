import 'package:dysgraphia_app/app.dart';
import 'package:dysgraphia_app/core/models/guide_geometry.dart';
import 'package:dysgraphia_app/core/models/history.dart';
import 'package:dysgraphia_app/core/models/profile.dart';
import 'package:dysgraphia_app/core/models/stroke.dart';
import 'package:dysgraphia_app/core/state/app_data.dart';
import 'package:dysgraphia_app/core/storage/progress_store.dart';
import 'package:dysgraphia_app/features/exercises/trace/trace_view.dart';
import 'package:dysgraphia_app/features/templates/warmup_shapes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps everything in memory, so widget tests need no real files.
class MemoryStore extends ProgressStore {
  List<Profile> profiles = [];
  final histories = <String, History>{};
  DevOptions dev = const DevOptions();

  @override
  Future<DevOptions> loadDevOptions() async => dev;
  @override
  Future<void> saveDevOptions(DevOptions o) async => dev = o;

  @override
  Future<List<Profile>> loadProfiles() async => [...profiles];
  @override
  Future<void> saveProfiles(List<Profile> p) async => profiles = [...p];
  @override
  Future<History> loadHistory(String id) async =>
      histories[id] ?? History.empty;
  @override
  Future<void> saveHistory(String id, History h) async => histories[id] = h;
  @override
  Future<void> deleteHistory(String id) async => histories.remove(id);
}

Future<void> _launch(WidgetTester tester, MemoryStore store) async {
  tester.view.physicalSize = const Size(1280, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [progressStoreProvider.overrideWithValue(store)],
      child: const DysgraphiaApp(),
    ),
  );
  await tester.pump(const Duration(milliseconds: 1300));
  await tester.pumpAndSettle();
}

/// Writes [d] on [canvas], shifted right by [dx] line units.
Future<void> _write(
  WidgetTester tester,
  Finder canvas,
  Drawing d, {
  double dx = 0,
}) async {
  final g = GuideGeometry(tester.getSize(canvas));
  final origin = tester.getTopLeft(canvas);
  Offset px(StrokePoint p) => origin + g.toPixels(StrokePoint(p.x + dx, p.y));
  for (final s in d.strokes) {
    final pen = await tester.startGesture(px(s.start));
    for (final p in s.points.skip(1)) {
      await pen.moveTo(px(p));
    }
    await pen.up();
  }
  await tester.pump();
}

Future<void> _trace(WidgetTester tester, String id) => _write(
  tester,
  find.byKey(const Key('trace-canvas')),
  TraceView.shapeFor(templateFor(id)),
);

Future<void> _copy(WidgetTester tester, String id, int boxes) async {
  for (var b = 0; b < boxes; b++) {
    await _write(
      tester,
      find.byKey(Key('copy-canvas-$b')),
      templateFor(id).drawing,
      dx: 0.3,
    );
    await tester.tap(find.text('Check'));
    await tester.pumpAndSettle();
  }
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.pumpAndSettle();
  final finder = find.text(text);
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

/// Solves the Adults-only Parent Gate if it is currently displayed.
Future<void> _passParentGateIfShown(WidgetTester tester) async {
  final promptFinder = find.byKey(const Key('parent-gate-prompt'));
  if (promptFinder.evaluate().isEmpty) return;
  final text = tester.widget<Text>(promptFinder).data!;
  final match = RegExp(r'(\d+)\s*×\s*(\d+)').firstMatch(text)!;
  final answer = int.parse(match.group(1)!) * int.parse(match.group(2)!);
  await tester.enterText(find.byKey(const Key('parent-gate-input')), '$answer');
  await tester.tap(find.byKey(const Key('parent-gate-submit')));
  await tester.pumpAndSettle();
}

/// Switches from Child Mode to Parent Mode (solving the Parent Gate for
/// child profiles).
Future<void> _enterParentMode(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('switch-to-parent')));
  await tester.pumpAndSettle();
  await _passParentGateIfShown(tester);
}

/// Opens Parent Mode's Settings tab from Child Mode.
Future<void> _openParentSettings(WidgetTester tester) async {
  await _enterParentMode(tester);
  await tester.tap(find.text('Settings'));
  await tester.pumpAndSettle();
}

/// Opens the Writing Adventure (Journey) screen from the Games Hub.
Future<void> _openJourney(WidgetTester tester) async {
  final card = find.byKey(const Key('hub-card-writing'));
  await tester.ensureVisible(card);
  await tester.pumpAndSettle();
  await tester.tap(card);
  await tester.pumpAndSettle();
}

String _textOf(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(Key(key))).data!;

void main() {
  testWidgets('first launch to the first finished challenge', (tester) async {
    final store = MemoryStore();
    await _launch(tester, store);

    // First-run onboarding: OB-01 -> OB-02 -> OB-03 -> Consent -> Setup -> Hand-Over.
    expect(find.text('Welcome to Khatty!'), findsOneWidget);
    await _tapText(tester, 'Next');
    await tester.pumpAndSettle();
    expect(find.text('Write, play, and collect stars'), findsOneWidget);
    await _tapText(tester, 'Next');
    await tester.pumpAndSettle();
    expect(find.text('Calm insights for parents'), findsOneWidget);
    await _tapText(tester, 'Get started');
    await tester.pumpAndSettle();

    expect(find.text('Before we begin'), findsOneWidget);
    await _tapText(tester, 'Agree & continue');
    await tester.pumpAndSettle();

    // Child setup: a name is required + live pen test responds to drawing.
    expect(find.text('Set up your learner'), findsOneWidget);
    await _tapText(tester, 'Save & continue');
    await tester.pump();
    expect(find.text('Enter a name'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('profile-name')), 'Sami');
    await tester.tap(find.byKey(const Key('avatar-2')));
    final penPad = find.byKey(const Key('profile-pen-test'));
    await tester.ensureVisible(penPad);
    await tester.pumpAndSettle();
    final padCenter = tester.getCenter(penPad);
    final gesture = await tester.startGesture(padCenter - const Offset(30, 0));
    await gesture.moveTo(padCenter + const Offset(30, 10));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('Input detected'), findsOneWidget);

    await _tapText(tester, 'Save & continue');
    await tester.pumpAndSettle();

    // Hand-over screen before entering Child Mode.
    expect(find.text('Ready to play?'), findsOneWidget);
    await _tapText(tester, "Ready, let's start!");
    await tester.pumpAndSettle();

    // Child Mode Games Hub opens first, then tap Writing Adventure.
    expect(find.text('Hi, Sami!'), findsOneWidget);
    expect(find.text('What shall we play today?'), findsOneWidget);
    await _openJourney(tester);

    // The journey: challenge 1 (letter c) is open, 2 is locked.
    expect(find.text("Sami's writing journey"), findsOneWidget);
    expect(find.text('Level A · Round letters'), findsOneWidget);
    expect(_textOf(tester, 'level-progress'), '0 of 6');
    expect(find.text('Start!'), findsOneWidget);

    await tester.tap(find.byKey(const Key('challenge-2')));
    await tester.pump();
    expect(find.text('Finish challenge 1 to open this one'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));

    // Play challenge 1: warm-up circle, watch, trace and copy c.
    await tester.tap(find.byKey(const Key('challenge-1')));
    await tester.pumpAndSettle();
    expect(find.text('Challenge 1 · letter c'), findsOneWidget);
    await _trace(tester, 'warmup-circle');
    await tester.tap(find.text('Next: letter c'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trace it'));
    await tester.pumpAndSettle();
    await _trace(tester, 'c');
    await tester.tap(find.text('Copy it'));
    await tester.pumpAndSettle();
    await _copy(tester, 'c', 3);
    await tester.tap(find.text('Finish')); // no review in the first one
    await tester.pumpAndSettle();
    expect(find.text('Challenge 1 complete!'), findsOneWidget);

    await tester.tap(find.text('Back to journey'));
    await tester.pumpAndSettle();

    // Saved, and the journey moved on.
    final h = store.histories[store.profiles.single.id]!;
    expect(h.challenges.single.number, 1);
    expect(h.challenges.single.stars, 3);
    expect(_textOf(tester, 'level-progress'), '1 of 6');
    expect(_textOf(tester, 'journey-stars'), '3');
    expect(find.text('Start!'), findsOneWidget); // now on challenge 2
  });

  testWidgets('child tabs and parent mode switch', (tester) async {
    final store = MemoryStore()..profiles = [Profile.create(name: 'Sami')];
    await _launch(tester, store);

    expect(find.text('What shall we play today?'), findsOneWidget);
    await tester.tap(find.text('My Stars'));
    await tester.pumpAndSettle();
    expect(find.text('Play to earn your first badge!'), findsOneWidget);
    await tester.tap(find.byKey(const Key('rewards-empty-play')));
    await tester.pumpAndSettle();
    expect(find.text('What shall we play today?'), findsOneWidget);

    await tester.tap(find.text('My Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Change your character'), findsOneWidget);

    // Child profile triggers the Parent Gate: wrong answer is rejected,
    // cancel stays in Child Mode, right answer opens Parent Mode.
    await tester.tap(find.byKey(const Key('switch-to-parent')));
    await tester.pumpAndSettle();
    expect(find.text('Adults only'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('parent-gate-input')), '999');
    await tester.tap(find.byKey(const Key('parent-gate-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Not quite — try again'), findsOneWidget);
    await tester.tap(find.byKey(const Key('parent-gate-cancel')));
    await tester.pumpAndSettle();
    expect(find.text('Change your character'), findsOneWidget);

    await _enterParentMode(tester);
    expect(find.text("Sami's Results"), findsOneWidget);
    expect(find.text('Overall picture'), findsOneWidget);

    await tester.tap(find.byKey(const Key('switch-to-child')));
    await tester.pumpAndSettle();
    expect(find.text('My Profile'), findsWidgets);
  });

  testWidgets('Word Builder card opens the word hub and starts a word', (
    tester,
  ) async {
    final store = MemoryStore()..profiles = [Profile.create(name: 'Sami')];
    await _launch(tester, store);

    await tester.scrollUntilVisible(
      find.byKey(const Key('hub-card-words')),
      200,
    );
    await tester.ensureVisible(find.byKey(const Key('hub-card-words')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('hub-card-words')));
    await tester.pumpAndSettle();
    expect(find.text('Build short words'), findsOneWidget);
    expect(find.byKey(const Key('word-hub-tile-go')), findsOneWidget);

    await tester.tap(find.byKey(const Key('word-hub-continue')));
    await tester.pumpAndSettle();
    expect(find.text('Word: go'), findsOneWidget);
  });

  testWidgets('Privacy & data lets a parent reset practice history', (
    tester,
  ) async {
    final sami = Profile.create(name: 'Sami');
    final store = MemoryStore()
      ..profiles = [sami]
      ..histories[sami.id] = History(
        challenges: [ChallengeRecord(number: 1, stars: 3)],
      );
    await _launch(tester, store);

    await _openParentSettings(tester);
    await tester.scrollUntilVisible(find.text('Privacy & data'), 150);
    await tester.tap(find.text('Privacy & data'));
    await tester.pumpAndSettle();
    expect(find.text('Before we begin'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('reset-history-button')),
      150,
    );
    await tester.tap(find.byKey(const Key('reset-history-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();

    expect(store.histories[sami.id], isNull);
  });

  testWidgets('the journey climbs: next challenge above, banner below', (
    tester,
  ) async {
    final store = MemoryStore()..profiles = [Profile.create(name: 'Sami')];
    await _launch(tester, store);
    await _openJourney(tester);
    double y(String key) => tester.getCenter(find.byKey(Key(key))).dy;
    expect(y('challenge-2'), lessThan(y('challenge-1')));
    expect(y('challenge-3'), lessThan(y('challenge-2')));
    final banner = tester.getCenter(find.text('Level A · Round letters · 0/6'));
    expect(banner.dy, greaterThan(y('challenge-1')));
  });

  testWidgets('developer option: unlock every challenge', (tester) async {
    final store = MemoryStore()..profiles = [Profile.create(name: 'Sami')];
    await _launch(tester, store);

    await _openParentSettings(tester);
    await tester.scrollUntilVisible(find.text('Developer tools'), 100);
    await tester.tap(find.text('Developer tools'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('unlock-all')));
    await tester.pumpAndSettle();
    expect(store.dev.unlockAll, isTrue, reason: 'saved for next time');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('switch-to-child')));
    await tester.pumpAndSettle();
    await _openJourney(tester);
    expect(find.byKey(const Key('challenge-1')), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsNothing);

    // A later challenge opens, though nothing is finished. The path climbs
    // upwards: dragging down shows later challenges.
    await tester.dragUntilVisible(
      find.byKey(const Key('challenge-12')),
      find.byKey(const Key('journey-path')),
      const Offset(0, 300),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('challenge-12')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Challenge 12 ·'), findsOneWidget);
  });

  testWidgets('the journey opens on the current challenge', (tester) async {
    final sami = Profile.create(name: 'Sami');
    final store = MemoryStore()
      ..profiles = [sami]
      ..histories[sami.id] = History(
        challenges: [
          for (var n = 1; n <= 4; n++) ChallengeRecord(number: n, stars: 2),
        ],
      );
    await _launch(tester, store);
    await _openJourney(tester);
    final current = find.byKey(const Key('challenge-5'));
    expect(current, findsOneWidget);
    final path = tester.getRect(find.byKey(const Key('journey-path')));
    expect(path.contains(tester.getCenter(current)), isTrue);
    expect(find.text('Start!'), findsOneWidget);

    // The window changes size right after opening (desktop start-up,
    // tablet rotation): the current challenge stays in view.
    tester.view.physicalSize = const Size(1280, 500);
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(1280, 900);
    await tester.pumpAndSettle();
    final path2 = tester.getRect(find.byKey(const Key('journey-path')));
    expect(path2.contains(tester.getCenter(current)), isTrue);
  });

  testWidgets(
    'two people: pick who is practising, switch from Parent Settings',
    (tester) async {
      final store = MemoryStore()
        ..profiles = [
          Profile.create(name: 'Sami'),
          Profile.create(name: 'Nora'),
        ];
      await _launch(tester, store);

      expect(find.text("Who's practising?"), findsOneWidget);
      await tester.tap(find.text('Nora'));
      await tester.pumpAndSettle();
      expect(find.text('Hi, Nora!'), findsOneWidget);

      await _openParentSettings(tester);
      await tester.tap(find.text('Switch person'));
      await tester.pumpAndSettle();
      expect(find.text("Who's practising?"), findsOneWidget);

      // Manage profiles directly from the picker (behind the Parent Gate).
      await tester.tap(find.byKey(const Key('picker-manage-profiles')));
      await tester.pumpAndSettle();
      await _passParentGateIfShown(tester);
      expect(find.text('Manage profiles'), findsOneWidget);

      final noraId = store.profiles.last.id;
      await tester.tap(find.byKey(Key('delete-profile-$noraId')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(store.profiles.map((p) => p.name), ['Sami']);

      await tester.tap(find.byKey(const Key('picker-manage-done')));
      await tester.pumpAndSettle();
      expect(find.text("Who's practising?"), findsOneWidget);
    },
  );

  testWidgets('add someone from Parent Settings, then edit and delete', (
    tester,
  ) async {
    final store = MemoryStore()..profiles = [Profile.create(name: 'Sami')];
    await _launch(tester, store);
    expect(find.text('Hi, Sami!'), findsOneWidget);

    await _openParentSettings(tester);
    await tester.tap(find.text('Add someone'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Khatty!'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding-skip')));
    await tester.pumpAndSettle();
    await _tapText(tester, 'Agree & continue');
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('profile-name')), 'Lina');
    await _tapText(tester, 'Save & continue');
    await tester.pumpAndSettle();
    expect(find.text('Ready to play?'), findsOneWidget);
    await _tapText(tester, "Ready, let's start!");
    await tester.pumpAndSettle();
    expect(store.profiles.map((p) => p.name), ['Sami', 'Lina']);

    // The new person is now current; rename her.
    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('profile-name')), 'Lina M');
    await _tapText(tester, 'Save changes');
    await tester.pumpAndSettle();
    expect(store.profiles.last.name, 'Lina M');

    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();
    await _tapText(tester, 'Delete profile');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(store.profiles.map((p) => p.name), ['Sami']);
    expect(find.text("Who's practising?"), findsOneWidget);
  });

  testWidgets('warm-ups from Practise are saved but are not letters', (
    tester,
  ) async {
    final store = MemoryStore()..profiles = [Profile.create(name: 'Sami')];
    await _launch(tester, store);
    await tester.scrollUntilVisible(
      find.byKey(const Key('hub-card-letters')),
      200,
    );
    await tester.ensureVisible(find.byKey(const Key('hub-card-letters')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('hub-card-letters')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('letter-tile-warmup-circle')), findsOneWidget);
    expect(find.byKey(const Key('letter-tile-a')), findsOneWidget);

    await tester.tap(find.text('Do them all'));
    await tester.pumpAndSettle();
    expect(find.text('Lines down'), findsOneWidget);
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    expect(
      find.text('Look at the shape, then draw it in box 1'),
      findsOneWidget,
    );
    await _copy(tester, 'warmup-down', 3);
    expect(find.text('Next: Lines across'), findsOneWidget);

    final h = store.histories[store.profiles.single.id]!;
    expect(h.attempts.map((a) => a.letter).toSet(), {'warmup-down'});

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _openJourney(tester);
    expect(_textOf(tester, 'journey-stars'), '0');
  });
}
