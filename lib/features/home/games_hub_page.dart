import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/history.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_chrome.dart';
import '../../core/widgets/khatty_components.dart';
import '../../core/widgets/khatty_mascot.dart';
import '../assessment/assessment_page.dart';
import '../assessment/assessment_scorer.dart';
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
    final current = currentChallenge(h);
    final level = current?.level ?? journeyLevels.last;
    final copiedCount = bestStars(h).length;
    final wordsDone = bestStarsFor(h, practiceWords.keys).length;
    final bridgePlays = h.attempts
        .where((a) => a.letter == RiverBridgePage.gameId)
        .length;
    final starPlays = h.attempts
        .where((a) => a.letter == StarConstellationPage.gameId)
        .length;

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
                const KhattyHeroBanner(
                  title: 'What shall we play today?',
                  subtitle:
                      'Pick an activity and start the adventure with Qalloum.',
                  pose: QalloumPose.wave,
                  mascotHeight: 102,
                  background: KhattyColors.pastelPeach,
                ),
                const SizedBox(height: 16),
                _ActivityCard(
                  key: const Key('hub-card-writing'),
                  background: KhattyColors.pastelMint,
                  playColor: KhattyColors.pastelSkyStrong,
                  title: 'Writing Adventure',
                  subtitle: 'Write with Qalloum and climb levels',
                  badge: 'Level ${level.id}',
                  illustration: const _WritingIllustration(),
                  onTap: () => push(const JourneyPage()),
                ),
                const SizedBox(height: 14),
                _ActivityCard(
                  key: const Key('hub-card-river-bridge'),
                  background: KhattyColors.pastelSky,
                  playColor: KhattyColors.pastelSkyStrong,
                  title: 'River Bridge',
                  subtitle: 'Follow the glowing dot with steady hands',
                  badge: bridgePlays == 0
                      ? '3 bridges'
                      : '$bridgePlays ${bridgePlays == 1 ? 'play' : 'plays'}',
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
                  title: 'Star Constellation',
                  subtitle: 'Place glowing dots right on the stars',
                  badge: starPlays == 0
                      ? '3 skies'
                      : '$starPlays ${starPlays == 1 ? 'play' : 'plays'}',
                  illustration: SvgPicture.asset(
                    'assets/illustrations/game_star_constellation.svg',
                    fit: BoxFit.contain,
                  ),
                  onTap: () => push(const StarConstellationPage()),
                ),
                const SizedBox(height: 14),
                _ActivityCard(
                  key: const Key('hub-card-letters'),
                  background: KhattyColors.pastelMint,
                  playColor: KhattyColors.pastelMintStrong,
                  title: 'Letters & Warm-ups',
                  subtitle: 'Trace shapes and letters step by step',
                  badge: '$copiedCount of 26 letters',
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
                  title: 'Word Builder',
                  subtitle: 'Write short words and earn stars',
                  badge: wordsDone == 0 ? 'Level 1' : '$wordsDone words done',
                  illustration: SvgPicture.asset(
                    'assets/illustrations/game_new_adventure.svg',
                    fit: BoxFit.contain,
                  ),
                  onTap: () => push(const WordHubPage()),
                ),
                const SizedBox(height: 14),
                _ActivityCard(
                  key: const Key('hub-card-check'),
                  background: KhattyColors.pastelPeach,
                  playColor: KhattyColors.amber,
                  title: 'Writing Check',
                  subtitle: 'A quick 5-minute handwriting check',
                  badge: h.checks.isEmpty
                      ? 'New check'
                      : '${h.checks.length} completed',
                  illustration: SvgPicture.asset(
                    'assets/illustrations/game_new_adventure.svg',
                    fit: BoxFit.contain,
                  ),
                  onTap: () => push(
                    AssessmentPage(
                      participant: p.researchCode,
                      onSaved: (result, file) {
                        final scored = const AssessmentScorer().score(result);
                        ref
                            .read(appDataProvider.notifier)
                            .addCheck(
                              CheckRecord(
                                tasks: result.tasks.length,
                                skipped: result.tasks
                                    .where((t) => t.skipped)
                                    .length,
                                file: file?.path,
                                overallScore: scored.overall,
                                taskScores: scored.taskScores,
                              ),
                            );
                      },
                    ),
                  ),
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
  const _WritingIllustration();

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
            child: const Text(
              'a',
              style: TextStyle(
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
