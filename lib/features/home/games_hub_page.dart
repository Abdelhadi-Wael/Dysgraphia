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
import '../games/river_bridge_page.dart';
import '../games/star_constellation_page.dart';
import '../journey/journey.dart';
import '../journey/journey_page.dart';
import '../letters/letters_page.dart';
import '../progress/practice_plan.dart';
import '../words/word_hub_page.dart';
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
    final copiedCount = bestStars(h, language: lang).length;
    final totalLetters = letterCountFor(lang);
    final wordsDone = bestStarsFor(h, practiceWordsFor(lang).keys).length;
    final bridgePlays = h.attempts
        .where((a) => a.letter == RiverBridgePage.gameId)
        .length;
    final starPlays = h.attempts
        .where((a) => a.letter == StarConstellationPage.gameId)
        .length;
    final bestPinch = h.games.isEmpty
        ? null
        : h.games.map((g) => g.score).reduce((a, b) => a > b ? a : b);

    void push(Widget page) =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => page));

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
                  title: l.t('What shall we play today?', 'ماذا نلعب اليوم؟'),
                  subtitle: l.t(
                    'Pick an activity and start the adventure with Qalloum.',
                    'اختر لعبة وابدأ المغامرة مع قلّوم.',
                  ),
                  pose: QalloumPose.wave,
                  mascotHeight: 102,
                  background: KhattyColors.pastelPeach,
                ),
                const SizedBox(height: 16),
                _ActivityCard(
                  key: const Key('hub-card-river-bridge'),
                  background: KhattyColors.pastelSky,
                  playColor: KhattyColors.pastelSkyStrong,
                  title: l.t('River Bridge', 'جسر النهر'),
                  subtitle: l.t(
                    'Follow the glowing dot with steady hands',
                    'اتبع النقطة المضيئة بيد ثابتة',
                  ),
                  badge: bridgePlays == 0
                      ? l.t('3 bridges', '٣ جسور')
                      : l.t(
                          '$bridgePlays ${bridgePlays == 1 ? 'play' : 'plays'}',
                          '$bridgePlays محاولات',
                        ),
                  illustration: SvgPicture.asset(
                    'assets/illustrations/game_river_bridge.svg',
                    fit: BoxFit.contain,
                  ),
                  onTap: () => push(const RiverBridgePage()),
                ),
                const SizedBox(height: 14),
                _ActivityCard(
                  key: const Key('hub-card-star-constellation'),
                  background: KhattyColors.pastelLavender,
                  playColor: KhattyColors.pastelLavenderStrong,
                  title: l.t('Star Constellation', 'نجوم السماء'),
                  subtitle: l.t(
                    'Place glowing dots right on the stars',
                    'ضع النقاط المضيئة على النجوم',
                  ),
                  badge: starPlays == 0
                      ? l.t('3 skies', '٣ لوحات')
                      : l.t(
                          '$starPlays ${starPlays == 1 ? 'play' : 'plays'}',
                          '$starPlays محاولات',
                        ),
                  illustration: SvgPicture.asset(
                    'assets/illustrations/game_star_constellation.svg',
                    fit: BoxFit.contain,
                  ),
                  onTap: () => push(const StarConstellationPage()),
                ),
                const SizedBox(height: 14),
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
                const SizedBox(height: 14),
                _ActivityCard(
                  key: const Key('hub-card-writing'),
                  background: KhattyColors.pastelMint,
                  playColor: KhattyColors.pastelMintStrong,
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
                const SizedBox(height: 14),
                _ActivityCard(
                  key: const Key('hub-card-letters'),
                  background: KhattyColors.pastelPeach,
                  playColor: KhattyColors.amber,
                  title: l.t('Letters & Warm-ups', 'الحروف والإحماء'),
                  subtitle: l.t(
                    'Trace shapes and letters step by step',
                    'تتبّع الأشكال والحروف خطوة بخطوة',
                  ),
                  badge: l.t(
                    '$copiedCount of $totalLetters letters',
                    '$copiedCount من $totalLetters حرفاً',
                  ),
                  illustration: SvgPicture.asset(
                    'assets/illustrations/game_writing.svg',
                    fit: BoxFit.contain,
                  ),
                  onTap: () => push(const LettersPage()),
                ),
                const SizedBox(height: 14),
                _ActivityCard(
                  key: const Key('hub-card-words'),
                  background: KhattyColors.childSky,
                  playColor: KhattyColors.primary,
                  title: l.t('Word Builder', 'بناء الكلمات'),
                  subtitle: l.t(
                    'Write short words and earn stars',
                    'اكتب كلمات قصيرة واجمع النجوم',
                  ),
                  badge: wordsDone == 0
                      ? l.t('Level 1', 'المستوى ١')
                      : l.t('$wordsDone words done', '$wordsDone كلمات'),
                  illustration: SvgPicture.asset(
                    'assets/illustrations/game_new_adventure.svg',
                    fit: BoxFit.contain,
                  ),
                  onTap: () => push(const WordHubPage()),
                ),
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
  });

  final Color background;
  final Color playColor;
  final String title;
  final String subtitle;
  final String badge;
  final Widget illustration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return KhattyPastelCard(
      background: background,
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
                KhattyPillBadge(
                  label: badge,
                  background: KhattyColors.surfaceCard,
                  foreground: KhattyColors.childInk,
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
