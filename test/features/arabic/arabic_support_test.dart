import 'package:dysgraphia_app/app.dart';
import 'package:dysgraphia_app/core/i18n/app_language.dart';
import 'package:dysgraphia_app/core/models/history.dart';
import 'package:dysgraphia_app/core/models/profile.dart';
import 'package:dysgraphia_app/core/models/stroke.dart';
import 'package:dysgraphia_app/core/state/app_data.dart';
import 'package:dysgraphia_app/features/home/main_shell.dart';
import 'package:dysgraphia_app/features/journey/journey.dart';
import 'package:dysgraphia_app/features/journey/journey_page.dart';
import 'package:dysgraphia_app/features/letters/letters_page.dart';
import 'package:dysgraphia_app/features/onboarding/onboarding_flow_page.dart';
import 'package:dysgraphia_app/features/parent/handwriting_summary.dart';
import 'package:dysgraphia_app/features/parent/parent_results_page.dart';
import 'package:dysgraphia_app/features/parent/report_pdf.dart';
import 'package:dysgraphia_app/features/progress/practice_plan.dart';
import 'package:dysgraphia_app/features/scoring/letter_scorer.dart';
import 'package:dysgraphia_app/features/scoring/word_scorer.dart';
import 'package:dysgraphia_app/features/settings/settings_page.dart';
import 'package:dysgraphia_app/features/templates/arabic_letter_templates.dart';
import 'package:dysgraphia_app/features/templates/warmup_shapes.dart';
import 'package:dysgraphia_app/features/words/word_hub_page.dart';
import 'package:dysgraphia_app/features/words/word_templates.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../app_flow_test.dart' show MemoryStore;

void main() {
  group('Arabic templates and scoring', () {
    test('all 28 Arabic letters exist and match arabicTeachingOrder', () {
      expect(arabicLetters, hasLength(28));
      expect(arabicTeachingOrder.length, 28);
      expect(arabicTeachingOrder.split('').toSet(), arabicLetters.keys.toSet());
    });

    test('every Arabic letter scores 3 stars against its own model', () {
      const scorer = LetterScorer();
      for (final entry in arabicLetters.entries) {
        final t = entry.value;
        expect(t.drawing.bounds, isNotNull, reason: entry.key);
        final score = scorer.score(t.drawing, t.drawing);
        expect(score.stars, 3, reason: 'letter ${entry.key} scored $score');
        expect(templateFor(entry.key), same(t));
      }
    });

    test('Arabic words lay out right-to-left and score 3 stars', () {
      const scorer = WordScorer();
      for (final entry in arabicPracticeWords.entries) {
        final w = entry.value;
        expect(w.rtl, isTrue);
        expect(w.letters.length, w.word.length);
        // Right-to-left: first character sits to the right of the last.
        expect(
          w.letters.first.dx,
          greaterThan(w.letters.last.dx),
          reason: '${w.word} should lay out RTL',
        );
        final score = scorer.score(w.drawing, w);
        expect(score.stars, 3, reason: '${w.word} scored ${score.overall}');
        expect(score.letters, hasLength(w.word.length));
        expect(wordTemplateFor(entry.key), same(w));
      }
    });
  });

  group('English and Arabic tracks stay separate', () {
    test('Arabic journey has 28 challenges with distinct ids 101..128', () {
      expect(arabicJourney, hasLength(28));
      expect(arabicJourney.first.number, 101);
      expect(arabicJourney.last.number, 128);
      expect(arabicJourney.first.displayNumber, 1);
      expect(arabicJourney.last.displayNumber, 28);
      expect(
        journey
            .map((c) => c.number)
            .toSet()
            .intersection(arabicJourney.map((c) => c.number).toSet()),
        isEmpty,
      );
    });

    test('bestStars, totalStars, and suggestions separate EN and AR', () {
      final h = History(
        attempts: [
          Attempt(
            letter: 'a',
            kind: PracticeKind.copy,
            stars: 3,
            overall: 0.95,
            score: const {'looks': 0.95},
            drawing: templateFor('a').drawing,
          ),
          Attempt(
            letter: 'ب',
            kind: PracticeKind.copy,
            stars: 2,
            overall: 0.75,
            score: const {'looks': 0.75},
            drawing: templateFor('ب').drawing,
          ),
        ],
      );
      expect(bestStars(h, language: AppLanguage.en), {'a': 3});
      expect(totalStars(h, language: AppLanguage.en), 3);
      expect(bestStars(h, language: AppLanguage.ar), {'ب': 2});
      expect(totalStars(h, language: AppLanguage.ar), 2);
      expect(suggestLetters(h, language: AppLanguage.ar), ['ب', 'ا', 'ت']);
      expect(suggestLetters(h, language: AppLanguage.en), ['c', 'd', 'g']);
    });

    test(
      'Profile JSON round-trips language and defaults older files to en',
      () {
        final ar = Profile.create(name: 'سلمى', language: AppLanguage.ar);
        final restored = Profile.fromJson(ar.toJson());
        expect(restored.language, AppLanguage.ar);

        final legacy = Map<String, dynamic>.from(ar.toJson())
          ..remove('language');
        expect(Profile.fromJson(legacy).language, AppLanguage.en);
      },
    );

    test('Arabic summary text and PDF report generate cleanly', () async {
      final p = Profile.create(name: 'سلمى', language: AppLanguage.ar);
      final h = History().withAttempt(
        Attempt(
          letter: 'ب',
          kind: PracticeKind.copy,
          stars: 3,
          overall: 0.9,
          score: const {
            'looks': 0.9,
            'size': 0.85,
            'position': 0.9,
            'movement': 0.95,
          },
          drawing: Drawing([
            Stroke(const [StrokePoint(0, 0), StrokePoint(1, 0)]),
          ]),
        ),
      );
      final summary = HandwritingSummary.fromHistory(
        h,
        language: AppLanguage.ar,
      );
      expect(summary.totalLetters, 28);
      expect(summary.lettersPractised, 1);
      final text = summary.toTextReport(p);
      expect(text, contains('خطي'));
      expect(text, contains('1 / 28'));
      final pdf = await buildParentReportPdf(p, summary);
      expect(String.fromCharCodes(pdf.take(5)), '%PDF-');
    });
  });

  group('Bilingual UI & RTL widget flows', () {
    testWidgets('language toggle switches Onboarding to Arabic RTL', (
      tester,
    ) async {
      final store = MemoryStore();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [progressStoreProvider.overrideWithValue(store)],
          child: const DysgraphiaApp(),
        ),
      );
      // Let splash timer settle into onboarding.
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Welcome to Khatty!'), findsOneWidget);

      await tester.tap(find.byKey(const Key('language-toggle')));
      await tester.pumpAndSettle();

      expect(find.text('أهلاً بك في خطي!'), findsOneWidget);
      final dir = Directionality.of(
        tester.element(find.byType(OnboardingFlowPage)),
      );
      expect(dir, TextDirection.rtl);
    });

    testWidgets(
      'Arabic profile renders Games Hub, Letters, Words, Journey, and Settings cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(411, 891);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        final p = Profile.create(name: 'سلمى', language: AppLanguage.ar);
        final store = MemoryStore()..profiles = [p];

        Future<void> pumpAr(Widget home) async {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [progressStoreProvider.overrideWithValue(store)],
              child: MaterialApp(
                locale: const Locale('ar'),
                supportedLocales: const [Locale('en'), Locale('ar')],
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                theme: DysgraphiaApp.theme(Brightness.light),
                home: home,
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        await pumpAr(const MainShell());
        expect(find.text('ماذا نلعب اليوم؟'), findsOneWidget);
        expect(find.text('مغامرة الكتابة'), findsOneWidget);
        await tester.scrollUntilVisible(find.text('متاهة قلّوم'), 200);
        expect(find.text('متاهة قلّوم'), findsOneWidget);

        await pumpAr(const LettersPage());
        await tester.scrollUntilVisible(
          find.byKey(const Key('letter-tile-ب')),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byKey(const Key('letter-tile-ب')), findsOneWidget);
        expect(find.byKey(const Key('letter-tile-a')), findsNothing);

        await pumpAr(const WordHubPage());
        await tester.scrollUntilVisible(
          find.byKey(const Key('word-hub-tile-دار')),
          300,
        );
        expect(find.byKey(const Key('word-hub-tile-دار')), findsOneWidget);
        expect(find.byKey(const Key('word-hub-tile-cat')), findsNothing);

        await pumpAr(const JourneyPage());
        expect(find.byKey(const Key('challenge-101')), findsOneWidget);

        await pumpAr(ParentResultsPage(onSwitchToChild: () {}));
        expect(find.text('نتائج سلمى'), findsOneWidget);

        await pumpAr(SettingsPage(onSwitchToChild: () {}));
        expect(find.byKey(const Key('settings-language')), findsOneWidget);
      },
    );
  });
}
