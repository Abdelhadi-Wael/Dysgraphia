import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/i18n/app_language.dart';
import '../../core/i18n/l10n.dart';
import '../../core/models/history.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_components.dart';
import '../../core/widgets/khatty_mascot.dart';
import '../games/game_levels_page.dart';
import '../profiles/profile_avatar.dart';
import '../progress/practice_plan.dart';
import 'challenge_page.dart';
import 'journey.dart';

/// Opens challenge [c] for the current profile; results are saved.
void openChallenge(BuildContext context, WidgetRef ref, Challenge c) {
  final data = ref.read(appDataProvider.notifier);
  final h = ref.read(appDataProvider).value?.history ?? History.empty;
  // A "locked" message from the journey would otherwise stay on screen and
  // cover the challenge's buttons.
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  final all = journeyFor(c.language);
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ChallengePage(
        challenge: c,
        review: reviewLetter(h, c),
        hasNext: c.displayNumber < all.length,
        onAttempt: data.addAttempt,
        onComplete: (stars) =>
            data.addChallenge(ChallengeRecord(number: c.number, stars: stars)),
      ),
    ),
  );
}

/// The home tab: a path of challenges, level by level.
class JourneyPage extends ConsumerStatefulWidget {
  const JourneyPage({super.key});

  static const rowHeight = 150.0;
  static const levelHeaderHeight = 72.0;

  /// Horizontal position of each node (0 = left, 1 = right): a gentle zigzag.
  static double nodeX(int i) => const [0.5, 0.64, 0.5, 0.36][i % 4];

  @override
  ConsumerState<JourneyPage> createState() => _JourneyPageState();
}

class _JourneyPageState extends ConsumerState<JourneyPage> {
  final _scroll = ScrollController();

  /// Keeps the current challenge centred until the user scrolls by hand:
  /// re-centres when the visible area changes size (windows and tablets
  /// can resize right after opening) or the current challenge changes.
  var _userScrolled = false;
  double? _centredForHeight;
  int? _centredForChallenge;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Distance from the bottom of the (reversed) list to the middle of
  /// challenge at 1-based [displayNumber]: padding, level banners so far,
  /// and the rows below it.
  static double _centreOf(int displayNumber, AppLanguage language) {
    final c = challengeNumber(displayNumber, language: language);
    final levels = journeyLevelsFor(language).indexOf(c.level) + 1;
    return 32 +
        levels * JourneyPage.levelHeaderHeight +
        (displayNumber - 1) * JourneyPage.rowHeight +
        JourneyPage.rowHeight / 2;
  }

  void _centre(int displayNumber, AppLanguage language, double viewport) {
    if (_userScrolled) return;
    if (_centredForHeight == viewport &&
        _centredForChallenge == displayNumber) {
      return;
    }
    _centredForHeight = viewport;
    _centredForChallenge = displayNumber;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients || _userScrolled) return;
      final max = _scroll.position.maxScrollExtent;
      _scroll.jumpTo(
        (_centreOf(displayNumber, language) - viewport / 2).clamp(0.0, max),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider).value;
    final p = data?.current;
    if (data == null || p == null) return const SizedBox.shrink();
    final h = data.history;
    final lang = p.language;
    final l = context.l10n;
    final levels = journeyLevelsFor(lang);
    final allChallenges = journeyFor(lang);
    final current = currentChallenge(h, language: lang);
    final level = current?.level ?? levels.last;
    final (done, total) = levelProgress(h, level, language: lang);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: Navigator.of(context).canPop()
          ? AppBar(
              title: Text(l.t('Writing Adventure', 'مغامرة الكتابة')),
              actions: [
                IconButton(
                  key: const Key('game-benefits-button'),
                  tooltip: l.t('Benefits of this game', 'فوائد هذه اللعبة'),
                  icon: const Icon(Icons.info_outline_rounded),
                  onPressed: () => showGameBenefitsSheet(
                    context,
                    title: l.t('Writing Adventure', 'مغامرة الكتابة'),
                    accentColor: KhattyColors.pastelMintStrong,
                    bannerBackground: KhattyColors.pastelMint,
                    benefits: const [
                      GameBenefit(
                        icon: Icons.draw_rounded,
                        titleEn: 'Letter Formation',
                        titleAr: 'تشكيل الحروف',
                        detailEn: 'Teaches consistent start points, direction, and stroke order.',
                        detailAr:
                            'يعلّم نقطة البداية واتّجاه الحرف وترتيب الخطوات.',
                      ),
                      GameBenefit(
                        icon: Icons.memory_rounded,
                        titleEn: 'Muscle Memory',
                        titleAr: 'الذاكرة الحركية',
                        detailEn: 'Watch, trace, and copy steps make writing automatic over time.',
                        detailAr: 'المشاهدة والتتبّع والنسخ تجعل الكتابة تلقائية بمرور الوقت.',
                      ),
                      GameBenefit(
                        icon: Icons.space_bar_rounded,
                        titleEn: 'Word Spacing & Size',
                        titleAr: 'الحجم والمسافات',
                        detailEn: 'Guided lines build neat spacing and even letter heights.',
                        detailAr: 'السطور الإرشادية تضبط ارتفاع الحروف وتناسق المسافات.',
                      ),
                    ],
                  ),
                ),
              ],
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: KhattyPastelCard(
                background: KhattyColors.amberSoft,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const QalloumMascot(pose: QalloumPose.wave, height: 52),
                        const SizedBox(width: 10),
                        ProfileAvatar(avatar: p.avatar, size: 40),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l.t(
                              "${p.name}'s writing journey",
                              'رحلة كتابة ${p.name}',
                            ),
                            style: text.titleLarge?.copyWith(
                              color: KhattyColors.childInk,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: KhattyColors.surfaceCard,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                color: KhattyColors.star,
                                size: 22,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${totalStars(h, language: lang)}',
                                key: const Key('journey-stars'),
                                style: text.titleMedium?.copyWith(
                                  color: KhattyColors.childInk,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            current == null
                                ? l.t('Journey complete!', 'أكملت الرحلة!')
                                : l.t(
                                    'Level ${level.id} · ${level.name}',
                                    'المستوى ${level.id} · ${level.name}',
                                  ),
                            style: text.titleSmall?.copyWith(
                              color: KhattyColors.childInk,
                            ),
                          ),
                        ),
                        KhattyPillBadge(
                          textKey: const Key('level-progress'),
                          label: l.t('$done of $total', '$done من $total'),
                          background: KhattyColors.surfaceCard,
                          foreground: KhattyColors.primaryDark,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: done / total,
                      minHeight: 10,
                      borderRadius: BorderRadius.circular(999),
                      color: KhattyColors.primary,
                      backgroundColor: KhattyColors.surfaceCard,
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  _centre(
                    current?.displayNumber ?? allChallenges.length,
                    lang,
                    box.maxHeight,
                  );
                  return NotificationListener<UserScrollNotification>(
                    onNotification: (_) {
                      _userScrolled = true;
                      return false;
                    },
                    // Reversed: the journey starts at the bottom and climbs
                    // up, so the next challenge is always above the current.
                    child: ListView(
                      key: const Key('journey-path'),
                      reverse: true,
                      controller: _scroll,
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      children: [
                        for (final lv in levels) ...[
                          _LevelHeader(level: lv, history: h, language: lang),
                          for (final c in allChallenges.where(
                            (c) => c.level == lv,
                          ))
                            _PathRow(
                              challenge: c,
                              history: h,
                              isCurrent: c.number == current?.number,
                              avatar: p.avatar,
                            ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelHeader extends StatelessWidget {
  const _LevelHeader({
    required this.level,
    required this.history,
    required this.language,
  });

  final JourneyLevel level;
  final History history;
  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final l = context.l10n;
    final (done, total) = levelProgress(history, level, language: language);
    return SizedBox(
      height: JourneyPage.levelHeaderHeight,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            color: scheme.secondaryContainer,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Text(
            l.t(
              'Level ${level.id} · ${level.name} · $done/$total',
              'المستوى ${level.id} · ${level.name} · $done/$total',
            ),
            style: text.titleSmall?.copyWith(
              color: scheme.onSecondaryContainer,
            ),
          ),
        ),
      ),
    );
  }
}

/// One challenge on the path, with the connecting line from the previous.
class _PathRow extends ConsumerWidget {
  const _PathRow({
    required this.challenge,
    required this.history,
    required this.isCurrent,
    required this.avatar,
  });

  final Challenge challenge;
  final History history;
  final bool isCurrent;
  final int avatar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    final all = journeyFor(challenge.language);
    final i = challenge.displayNumber - 1;
    final x = JourneyPage.nodeX(i);
    final firstInLevel = all.firstWhere((c) => c.level == challenge.level);
    final stars = challengeStars(history, challenge.number);
    final unlocked = isUnlocked(
      history,
      challenge,
      all: ref.watch(appDataProvider).value?.dev.unlockAll ?? false,
    );
    final size = isCurrent ? 84.0 : 68.0;
    final nodeTop = (JourneyPage.rowHeight - size) / 2 - 8;
    // The node below is bigger when it is the current challenge.
    final current = currentChallenge(history, language: challenge.language);
    final previousIsCurrent =
        current?.displayNumber == challenge.displayNumber - 1;
    final previousSize = previousIsCurrent ? 84.0 : 68.0;

    final (bg, fg, border) = stars != null
        ? (
            KhattyColors.successSoft,
            KhattyColors.childInk,
            KhattyColors.success,
          )
        : isCurrent
        ? (KhattyColors.primary, KhattyColors.textOnPrimary, KhattyColors.star)
        : (
            KhattyColors.surfaceCard,
            KhattyColors.textMuted,
            KhattyColors.surfaceBorder,
          );

    final node = GestureDetector(
      key: Key('challenge-${challenge.number}'),
      onTap: () {
        if (unlocked) {
          openChallenge(context, ref, challenge);
        } else if (current != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  l.t(
                    'Finish challenge ${current.displayNumber} to open this one',
                    'أكمل التحدّي ${current.displayNumber} لفتح هذا التحدّي',
                  ),
                ),
              ),
            );
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: bg,
              border: Border.all(color: border, width: isCurrent ? 5 : 3),
            ),
            child: Center(
              child: unlocked
                  ? Text(
                      challenge.letter,
                      style:
                          (isCurrent ? text.displaySmall : text.headlineMedium)
                              ?.copyWith(color: fg),
                    )
                  : Icon(Icons.lock_outline, color: fg),
            ),
          ),
          const SizedBox(height: 2),
          if (stars != null)
            KhattyStarRow(stars: stars, size: 17, spacing: 1)
          else
            Text(
              isCurrent ? l.t('Start!', 'ابدأ!') : '${challenge.displayNumber}',
              style: text.labelMedium?.copyWith(
                color: isCurrent
                    ? KhattyColors.primaryDark
                    : KhattyColors.textMuted,
                fontWeight: isCurrent ? FontWeight.w700 : null,
              ),
            ),
        ],
      ),
    );

    return SizedBox(
      height: JourneyPage.rowHeight,
      child: LayoutBuilder(
        builder: (context, box) {
          final cx = box.maxWidth * x;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              if (challenge != firstInLevel)
                Positioned.fill(
                  child: CustomPaint(
                    // The previous challenge is in the row below: from
                    // just above it to just below this node's label.
                    painter: _ConnectorPainter(
                      fromX: box.maxWidth * JourneyPage.nodeX(i - 1),
                      fromY:
                          JourneyPage.rowHeight +
                          (JourneyPage.rowHeight - previousSize) / 2 -
                          14,
                      toX: cx,
                      toY: nodeTop + size + 26,
                      color: stars != null || isCurrent
                          ? scheme.primary
                          : scheme.outlineVariant,
                    ),
                  ),
                ),
              Positioned(left: cx - 60, width: 120, top: nodeTop, child: node),
              if (isCurrent)
                Positioned(
                  left: cx + size / 2 + 4,
                  top: JourneyPage.rowHeight / 2 - 30,
                  child: ProfileAvatar(avatar: avatar, size: 40),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Dotted curve from the previous node (below) up to this one.
class _ConnectorPainter extends CustomPainter {
  _ConnectorPainter({
    required this.fromX,
    required this.fromY,
    required this.toX,
    required this.toY,
    required this.color,
  });

  final double fromX, fromY, toX, toY;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(fromX, fromY)
      ..cubicTo(fromX, (fromY + toY) / 2, toX, (fromY + toY) / 2, toX, toY);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 18) {
        canvas.drawPath(m.extractPath(d, d + 8), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_ConnectorPainter old) =>
      old.fromX != fromX ||
      old.fromY != fromY ||
      old.toX != toX ||
      old.toY != toY ||
      old.color != color;
}
