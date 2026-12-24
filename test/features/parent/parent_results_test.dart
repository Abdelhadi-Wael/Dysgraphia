import 'dart:io';

import 'package:dysgraphia_app/app.dart';
import 'package:dysgraphia_app/core/models/history.dart';
import 'package:dysgraphia_app/core/models/profile.dart';
import 'package:dysgraphia_app/core/models/stroke.dart';
import 'package:dysgraphia_app/core/state/app_data.dart';
import 'package:dysgraphia_app/core/widgets/writing_hand_scope.dart';
import 'package:dysgraphia_app/features/exercises/copy/copy_view.dart';
import 'package:dysgraphia_app/features/export/drawing_exporter.dart';
import 'package:dysgraphia_app/features/parent/handwriting_summary.dart';
import 'package:dysgraphia_app/features/parent/parent_results_page.dart';
import 'package:dysgraphia_app/features/parent/report_pdf.dart';
import 'package:dysgraphia_app/features/settings/settings_page.dart';
import 'package:dysgraphia_app/features/templates/letter_templates.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_flow_test.dart' show MemoryStore;

Attempt _scoredAttempt(
  String letter, {
  required double looks,
  required double size,
  required double position,
  required double movement,
  int stars = 3,
}) => Attempt(
  letter: letter,
  kind: PracticeKind.copy,
  stars: stars,
  overall: (looks + size + position + movement) / 4,
  score: {
    'looks': looks,
    'size': size,
    'position': position,
    'movement': movement,
    'stars': stars,
  },
  drawing: Drawing([
    Stroke(const [StrokePoint(0, 0), StrokePoint(0.5, 0.5, t: 50)]),
  ]),
);

void main() {
  test('HandwritingSummary reports empty state honestly with zero scores', () {
    final summary = HandwritingSummary.fromHistory(History.empty);
    expect(summary.hasData, isFalse);
    expect(summary.radarValues, everyElement(0.0));
    expect(summary.onTrack, isFalse);
  });

  test('HandwritingSummary averages real skill metrics and builds report', () {
    final profile = Profile.create(
      name: 'Sami',
      hand: Hand.left,
      researchCode: 'P02',
    );
    final history = History()
        .withAttempt(
          _scoredAttempt(
            'a',
            looks: 0.8,
            size: 0.6,
            position: 0.7,
            movement: 0.9,
          ),
        )
        .withAttempt(
          _scoredAttempt(
            'b',
            looks: 1.0,
            size: 0.8,
            position: 0.9,
            movement: 0.7,
          ),
        )
        .withCheck(CheckRecord(tasks: 4, skipped: 1));

    final summary = HandwritingSummary.fromHistory(history);
    expect(summary.hasData, isTrue);
    expect(summary.shape, closeTo(0.9, 1e-6));
    expect(summary.size, closeTo(0.7, 1e-6));
    expect(summary.baseline, closeTo(0.8, 1e-6));
    expect(summary.strokes, closeTo(0.8, 1e-6));
    expect(summary.recentCheckCompletionRate, closeTo(0.75, 1e-6));

    final report = summary.toTextReport(profile);
    expect(report, contains('Sami (Code P02)'));
    expect(report, contains('Left-handed'));
    expect(report, contains('Shape clarity: 90%'));
    expect(report, contains('not constitute a medical diagnosis'));
  });

  testWidgets(
    'ParentResultsPage shows empty radar note and exports text report',
    (tester) async {
      final tmp = Directory.systemTemp.createTempSync('khatty_report');
      addTearDown(() => tmp.deleteSync(recursive: true));

      final sami = Profile.create(name: 'Sami');
      final store = MemoryStore()..profiles = [sami];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [progressStoreProvider.overrideWithValue(store)],
          child: MaterialApp(
            theme: DysgraphiaApp.theme(Brightness.light),
            home: ParentResultsPage(
              onSwitchToChild: () {},
              exporter: DrawingExporter(baseDirectory: () async => tmp),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('radar-empty-note')),
        200,
      );
      expect(find.byKey(const Key('radar-empty-note')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('export-parent-report')),
        200,
      );
      await tester.ensureVisible(find.byKey(const Key('export-parent-report')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('export-parent-report')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('parent-report-text')), findsOneWidget);
      await tester.runAsync(() async {
        await tester.tap(find.byKey(const Key('save-report-button')));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();

      final exportedDir = Directory(
        '${tmp.path}/${DrawingExporter.folderName}',
      );
      expect(exportedDir.existsSync(), isTrue);
      final files = exportedDir.listSync().whereType<File>().toList();
      expect(files, hasLength(1));
      expect(files.single.path, endsWith('.txt'));
      expect(files.single.readAsStringSync(), contains('Khatty'));
    },
  );

  testWidgets('SettingsPage hides Developer tools when showDevTools is false', (
    tester,
  ) async {
    final store = MemoryStore()..profiles = [Profile.create(name: 'Sami')];
    await tester.pumpWidget(
      ProviderScope(
        overrides: [progressStoreProvider.overrideWithValue(store)],
        child: MaterialApp(
          theme: DysgraphiaApp.theme(Brightness.light),
          home: const SettingsPage(showDevTools: false),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Developer tools'), findsNothing);
    expect(find.text('About'), findsOneWidget);
  });

  testWidgets(
    'CopyView flips side-by-side model and canvas for left-handed learners',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      Future<(double modelX, double canvasX)> measure(Hand hand) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: DysgraphiaApp.theme(Brightness.light),
            home: WritingHandScope(
              hand: hand,
              child: Scaffold(body: CopyView(template: latinLowercase['c']!)),
            ),
          ),
        );
        await tester.pumpAndSettle();
        return (
          tester.getCenter(find.byKey(const Key('copy-model'))).dx,
          tester.getCenter(find.byKey(const Key('copy-canvas-0'))).dx,
        );
      }

      final (rightModelX, rightCanvasX) = await measure(Hand.right);
      expect(rightModelX, lessThan(rightCanvasX));

      final (leftModelX, leftCanvasX) = await measure(Hand.left);
      expect(leftCanvasX, lessThan(leftModelX));
    },
  );

  test(
    'buildParentReportPdf generates a valid non-empty PDF document',
    () async {
      final profile = Profile.create(name: 'Sami', researchCode: 'P04');
      final day1 = DateTime.utc(2026, 12, 10, 10);
      final day2 = DateTime.utc(2026, 12, 12, 10);
      final history = History(
        attempts: [
          Attempt(
            letter: 'a',
            kind: PracticeKind.copy,
            stars: 2,
            overall: 0.7,
            score: {
              'looks': 0.7,
              'size': 0.7,
              'position': 0.7,
              'movement': 0.7,
            },
            drawing: Drawing([
              Stroke(const [StrokePoint(0, 0), StrokePoint(0.5, 0.5, t: 50)]),
            ]),
            at: day1,
          ),
          Attempt(
            letter: 'b',
            kind: PracticeKind.copy,
            stars: 3,
            overall: 0.9,
            score: {
              'looks': 0.9,
              'size': 0.9,
              'position': 0.9,
              'movement': 0.9,
            },
            drawing: Drawing([
              Stroke(const [StrokePoint(0, 0), StrokePoint(0.5, 0.5, t: 50)]),
            ]),
            at: day2,
          ),
        ],
        checks: [
          CheckRecord(tasks: 4, skipped: 0, overallScore: 0.85, at: day2),
        ],
      );

      final summary = HandwritingSummary.fromHistory(history);
      expect(summary.trend, hasLength(2));
      expect(summary.recentCheckScore, closeTo(0.85, 1e-6));

      final pdfBytes = await buildParentReportPdf(profile, summary);
      expect(pdfBytes.length, greaterThan(500));
      expect(String.fromCharCodes(pdfBytes.take(5)), '%PDF-');
    },
  );
}
