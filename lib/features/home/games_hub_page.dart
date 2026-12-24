import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/i18n/l10n.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_chrome.dart';
import '../../core/widgets/khatty_components.dart';
import '../../core/widgets/khatty_mascot.dart';
import '../fingers/finger_game_page.dart';
import '../games/game_levels_page.dart';
import '../games/listen_choose_page.dart';
import '../games/maze_runner_page.dart';
import '../games/river_bridge_page.dart';
import '../games/star_constellation_page.dart';
import '../journey/journey.dart';
import '../journey/journey_page.dart';
import '../letters/letters_page.dart';
import '../progress/practice_plan.dart';
import '../words/word_templates.dart';

/// Child Mode home tab matching Figma `S-13_GamesHub_Mobile`:
/// greeting header + Qalloum peach banner + 4 pastel activity cards with
/// Figma illustrations, white level pills, and circular play buttons.
class GamesHubPage extends ConsumerWidget {
  const GamesHubPage({super.key, required this.onSwitchToParent});

  final VoidCallback onSwitchToParent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider).value;
    final p = data?.current;
    if (data == null || p == null) return const SizedBox.shrink();
    final h = data.history;
    final lang = p.language;
    final l = context.l10n;
    final current = currentChallenge(h, language: lang);
    final level = current?.level ?? journeyLevelsFor(lang).last;
    final bridgeLevel = currentUnlockedLevel(h, RiverBridgeLevelsPage.levels);
    final starLevel = currentUnlockedLevel(
      h,
      StarConstellationLevelsPage.levels,
    );
    final mazeLevel = currentUnlockedLevel(h, MazeRunnerLevelsPage.levels);
    final listenLevel = currentUnlockedLevel(h, ListenChooseLevelsPage.levels);
    final bestPinch = h.games.isEmpty
        ? null
        : h.games.map((g) => g.score).reduce((a, b) => a > b ? a : b);

    void push(Widget page) =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => page));

    final rec = recommendExercise(h, language: lang);
    final banner = _bannerCopy(rec, l);

    final cards = <Widget>[
      _ActivityCard(
        key: const Key('hub-card-writing'),
        background: KhattyColors.pastelMint,
        playColor: KhattyColors.pastelMintStrong,
        recommended: rec.target == ExerciseTarget.writingAdventure,
        title: l.t('Writing Adventure', 'مغامرة الكتابة'),
        subtitle: l.t(
          'Write with Qalloum and climb levels',
          'اكتب مع قلّوم وتقدّم في المستويات',
        ),
        badge: l.t('Level ${level.id}', 'المستوى ${level.id}'),
        illustration: _WritingIllustration(
          sampleLetter: lang.isArabic ? 'أ' : 'a',
        ),
        onTap: () => push(const JourneyPage()),
      ),
      _ActivityCard(
        key: const Key('hub-card-river-bridge'),
        background: KhattyColors.pastelSky,
        playColor: KhattyColors.pastelSkyStrong,
        recommended: rec.target == ExerciseTarget.riverBridge,
        title: l.t('River Bridge', 'جسر النهر'),
        subtitle: l.t(
          'Follow the glowing dot with steady hands',
          'اتبع النقطة المضيئة بيد ثابتة',
        ),
        badge: l.t(
          'Level $bridgeLevel / ${RiverBridgeLevelsPage.levels.length}',
          'المستوى $bridgeLevel / ${RiverBridgeLevelsPage.levels.length}',
        ),
        illustration: SvgPicture.asset(
          'assets/illustrations/game_river_bridge.svg',
          fit: BoxFit.contain,
        ),
        onTap: () => push(const RiverBridgeLevelsPage()),
      ),
      _ActivityCard(
        key: const Key('hub-card-star-constellation'),
        background: KhattyColors.pastelLavender,
        playColor: KhattyColors.pastelLavenderStrong,
        recommended: rec.target == ExerciseTarget.starConstellation,
        title: l.t('Star Constellation', 'نجوم السماء'),
        subtitle: l.t(
          'Place glowing dots right on the stars',
          'ضع النقاط المضيئة على النجوم',
        ),
        badge: l.t(
          'Level $starLevel / ${StarConstellationLevelsPage.levels.length}',
          'المستوى $starLevel / ${StarConstellationLevelsPage.levels.length}',
        ),
        illustration: SvgPicture.asset(
          'assets/illustrations/game_star_constellation.svg',
          fit: BoxFit.contain,
        ),
        onTap: () => push(const StarConstellationLevelsPage()),
      ),
      _ActivityCard(
        key: const Key('hub-card-listen-choose'),
        background: const Color(0xFFFFEDF5),
        playColor: const Color(0xFFE04F8A),
        title: l.t('Listen & Pop', 'استمع وافقع'),
        subtitle: l.t(
          'Hear a sound and pop the matching balloon',
          'اسمع الصوت وافقع البالون الصحيح',
        ),
        badge: l.t(
          'Level $listenLevel / ${ListenChooseLevelsPage.levels.length}',
          'المستوى $listenLevel / ${ListenChooseLevelsPage.levels.length}',
        ),
        illustration: const _ListenIllustration(),
        onTap: () => push(const ListenChooseLevelsPage()),
      ),
      _ActivityCard(
        key: const Key('hub-card-maze-runner'),
        background: const Color(0xFFE6F6EC),
        playColor: KhattyColors.success,
        title: l.t("Qalloum's Maze", 'متاهة قلّوم'),
        subtitle: l.t(
          'Steer through winding paths to the star',
          'قد قلّوم عبر المتاهة حتى النجمة الذهبية',
        ),
        badge: l.t(
          'Level $mazeLevel / ${MazeRunnerLevelsPage.levels.length}',
          'المستوى $mazeLevel / ${MazeRunnerLevelsPage.levels.length}',
        ),
        illustration: const _MazeIllustration(),
        onTap: () => push(const MazeRunnerLevelsPage()),
      ),
      _ActivityCard(
        key: const Key('hub-card-pinch-it'),
        background: KhattyColors.starSoft,
        playColor: KhattyColors.amber,
        title: l.t('Pinch It', 'اقرصها'),
        subtitle: l.t(
          'Touch your thumb to the matching finger',
          'المس إبهامك بالإصبع المطابق للّون',
        ),
        badge: bestPinch == null
            ? l.t('Hand warm-up', 'إحماء الأصابع')
            : l.t('Best: $bestPinch', 'الأفضل: $bestPinch'),
        illustration: const Padding(
          padding: EdgeInsets.all(4),
          child: HandPicture(),
        ),
        onTap: () => openFingerGame(context, ref),
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                KhattyChildHeader(
                  name: p.name,
                  avatar: p.avatar,
                  onSwitchToParent: onSwitchToParent,
                ),
                const SizedBox(height: 14),
                KhattyHeroBanner(
                  key: const Key('hub-recommendation-banner'),
                  title: banner.title,
                  subtitle: banner.subtitle,
                  pose: QalloumPose.wave,
                  mascotHeight: 102,
                  background: KhattyColors.pastelPeach,
                  footer: banner.focus == null
                      ? null
                      : Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: KhattyColors.surfaceCard,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  banner.icon,
                                  size: 15,
                                  color: KhattyColors.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  banner.focus!,
                                  style: Theme.of(context).textTheme.labelMedium
                                      ?.copyWith(
                                        color: KhattyColors.childInk,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                ),
                const SizedBox(height: 16),
                for (var i = 0; i < cards.length; i++) ...[
                  if (i > 0) const SizedBox(height: 14),
                  cards[i],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    super.key,
    required this.background,
    required this.playColor,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.illustration,
    required this.onTap,
    this.recommended = false,
  });

  final Color background;
  final Color playColor;
  final String title;
  final String subtitle;
  final String badge;
  final Widget illustration;
  final VoidCallback onTap;
  final bool recommended;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    return KhattyPastelCard(
      background: background,
      borderColor: recommended ? playColor : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      onTap: onTap,
      child: Row(
        children: [
          SizedBox(width: 82, height: 74, child: illustration),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: text.titleMedium?.copyWith(
                    color: KhattyColors.childInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: text.bodyMedium?.copyWith(
                    color: KhattyColors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (recommended)
                      Container(
                        key: const Key('hub-recommended-badge'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: playColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                l.t("Qalloum's Pick", 'اختيار قلّوم'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.labelSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    KhattyPillBadge(
                      label: badge,
                      background: KhattyColors.surfaceCard,
                      foreground: KhattyColors.childInk,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: playColor,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(
                  color: KhattyColors.navShadow,
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.play_arrow_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
        ],
      ),
    );
  }
}

/// White letter card + Figma pencil SVG matching the first card of S-13.
class _WritingIllustration extends StatelessWidget {
  const _WritingIllustration({this.sampleLetter = 'a'});

  final String sampleLetter;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 8,
          top: 4,
          child: Container(
            width: 60,
            height: 64,
            decoration: BoxDecoration(
              color: KhattyColors.surfaceCard,
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: KhattyColors.navShadow,
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              sampleLetter,
              style: const TextStyle(
                fontFamily: KhattyTheme.fontFamily,
                fontSize: 38,
                fontWeight: FontWeight.w700,
                color: KhattyColors.pastelMintStrong,
                height: 1.0,
              ),
            ),
          ),
        ),
        Positioned(
          right: 2,
          bottom: 0,
          width: 38,
          height: 38,
          child: Transform.rotate(
            angle: 0.6,
            child: SvgPicture.asset(
              'assets/illustrations/game_writing.svg',
              fit: BoxFit.contain,
            ),
          ),
        ),
      ],
    );
  }
}

({String title, String subtitle, String? focus, IconData icon}) _bannerCopy(
  ExerciseRecommendation rec,
  L10n l,
) => switch (rec.focus) {
  SkillFocus.steadyHands => (
    title: rec.target == ExerciseTarget.writingAdventure
        ? l.t('Nice warm-up! Ready to write?', 'إحماء رائع! جاهز للكتابة؟')
        : l.t("Let's work on steady hands!", "هيّا ندرّب يدنا على الثبات!"),
    subtitle: rec.target == ExerciseTarget.writingAdventure
        ? l.t(
            "Use those steady hands in Writing Adventure below.",
            "استخدم ثبات يدك الآن في مغامرة الكتابة بالأسفل.",
          )
        : l.t(
            "Try River Bridge below to practice smooth, controlled strokes.",
            "جرّب جسر النهر بالأسفل لتدريب حركة يدك بسلاسة.",
          ),
    focus: l.t("Working on: Steady hands", "نعمل على: ثبات اليد"),
    icon: Icons.waves_rounded,
  ),
  SkillFocus.baseline => (
    title: rec.target == ExerciseTarget.writingAdventure
        ? l.t('Great aiming! Ready to write?', 'دقّة رائعة! جاهز للكتابة؟')
        : l.t("Let's land right on the line!", "هيّا نجعل الحروف على السطر!"),
    subtitle: rec.target == ExerciseTarget.writingAdventure
        ? l.t(
            "Now practice sitting your letters right on the line in Writing Adventure.",
            "تدرّب الآن على إجلاس الحروف على السطر في مغامرة الكتابة.",
          )
        : l.t(
            "Try Star Constellation below to build spot-on line control.",
            "جرّب نجوم السماء بالأسفل لضبط موضع الحروف على السطر.",
          ),
    focus: l.t(
      "Working on: Sitting on the line",
      "نعمل على: الكتابة على السطر",
    ),
    icon: Icons.my_location_rounded,
  ),
  SkillFocus.letterShape => (
    title: l.t("Let's sharpen your letter shapes!", "هيّا نتقن أشكال الحروف!"),
    subtitle: l.t(
      "Open Writing Adventure below to trace and copy step by step.",
      "افتح مغامرة الكتابة بالأسفل لتتبّع الحروف وكتابتها خطوة بخطوة.",
    ),
    focus: l.t("Working on: Letter shapes", "نعمل على: شكل الحروف"),
    icon: Icons.draw_outlined,
  ),
  SkillFocus.letterSize => (
    title: l.t("Let's practice letter size!", "هيّا نضبط حجم الحروف!"),
    subtitle: l.t(
      "Open Writing Adventure below to keep every letter just the right height.",
      "افتح مغامرة الكتابة بالأسفل لضبط ارتفاع الحروف بين السطور.",
    ),
    focus: l.t("Working on: Letter size", "نعمل على: حجم الحروف"),
    icon: Icons.straighten_rounded,
  ),
  SkillFocus.wordSpacing => (
    title: l.t(
      "Let's practice neat spaces!",
      "هيّا نرتّب المسافات بين الحروف!",
    ),
    subtitle: l.t(
      "Try \"${wordTemplateFor(rec.itemId!).word}\" and more in Writing Adventure below.",
      "تدرّب على المسافات المتناسقة في مغامرة الكتابة بالأسفل.",
    ),
    focus: l.t("Working on: Word spacing", "نعمل على: المسافات في الكلمات"),
    icon: Icons.space_bar_rounded,
  ),
  SkillFocus.newPractice => (
    title: l.t("What shall we play today?", "ماذا نلعب اليوم؟"),
    subtitle: l.t(
      "Pick Writing Adventure below or any game to start with Qalloum.",
      "اختر مغامرة الكتابة بالأسفل أو أي لعبة لتبدأ مع قلّوم.",
    ),
    focus: null,
    icon: Icons.auto_awesome_rounded,
  ),
};

class _MazeIllustration extends StatelessWidget {
  const _MazeIllustration();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: KhattyColors.surfaceCard,
        borderRadius: BorderRadius.circular(18),
      ),
      child: CustomPaint(painter: _MiniMazeIconPainter()),
    );
  }
}

class _MiniMazeIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final pts = [
      Offset(size.width * 0.22, size.height * 0.72),
      Offset(size.width * 0.22, size.height * 0.30),
      Offset(size.width * 0.56, size.height * 0.30),
      Offset(size.width * 0.56, size.height * 0.70),
      Offset(size.width * 0.80, size.height * 0.70),
    ];
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = KhattyColors.pastelMintStrong
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = KhattyColors.canvasPaper
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(pts.first, 5, Paint()..color = KhattyColors.success);
    canvas.drawCircle(pts.last, 6, Paint()..color = KhattyColors.star);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ListenIllustration extends StatelessWidget {
  const _ListenIllustration();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _MiniBalloonIconPainter());
  }
}

class _MiniBalloonIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Back sky-blue balloon (slightly smaller, right).
    _drawBalloon(
      canvas,
      Rect.fromLTWH(
        size.width * 0.44,
        size.height * 0.14,
        size.width * 0.42,
        size.height * 0.56,
      ),
      const Color(0xFF38BDF8),
      const Color(0xFF0284C7),
      size.height * 0.94,
    );

    // Front coral-pink balloon (bigger, left) with a crisp sound icon feel.
    final front = Rect.fromLTWH(
      size.width * 0.10,
      size.height * 0.06,
      size.width * 0.50,
      size.height * 0.64,
    );
    _drawBalloon(
      canvas,
      front,
      const Color(0xFFFF6B8B),
      const Color(0xFFD93B62),
      size.height * 0.96,
    );

    // Little golden sparkle star beside the balloons.
    canvas.drawCircle(
      Offset(size.width * 0.86, size.height * 0.16),
      4,
      Paint()..color = KhattyColors.star,
    );
    canvas.drawCircle(
      Offset(size.width * 0.10, size.height * 0.78),
      3,
      Paint()..color = KhattyColors.star,
    );
  }

  void _drawBalloon(
    Canvas canvas,
    Rect oval,
    Color body,
    Color rim,
    double stringBottom,
  ) {
    final cx = oval.center.dx;
    final stringPath = Path()
      ..moveTo(cx, oval.bottom + 3)
      ..quadraticBezierTo(
        cx + 5,
        (oval.bottom + stringBottom) / 2,
        cx - 2,
        stringBottom,
      );
    canvas.drawPath(
      stringPath,
      Paint()
        ..color = KhattyColors.childInk.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
    final knot = Path()
      ..moveTo(cx, oval.bottom - 1)
      ..lineTo(cx - 4, oval.bottom + 5)
      ..lineTo(cx + 4, oval.bottom + 5)
      ..close();
    canvas.drawPath(knot, Paint()..color = rim);
    canvas.drawOval(
      oval,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.35),
          radius: 0.95,
          colors: [Color.lerp(body, Colors.white, 0.38)!, body, rim],
          stops: const [0.0, 0.65, 1.0],
        ).createShader(oval),
    );
    canvas.drawOval(
      Rect.fromLTWH(
        oval.left + oval.width * 0.20,
        oval.top + oval.height * 0.16,
        oval.width * 0.18,
        oval.height * 0.22,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
