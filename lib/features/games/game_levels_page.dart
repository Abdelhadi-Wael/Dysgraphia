import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/i18n/l10n.dart';
import '../../core/models/history.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_components.dart';
import '../../core/widgets/khatty_mascot.dart';
import '../profiles/profile_avatar.dart';

/// One short parent/therapist note explaining a skill trained by a game.
class GameBenefit {
  const GameBenefit({
    required this.icon,
    required this.titleEn,
    required this.titleAr,
    required this.detailEn,
    required this.detailAr,
  });

  final IconData icon;
  final String titleEn;
  final String titleAr;
  final String detailEn;
  final String detailAr;

  String title(L10n l) => l.t(titleEn, titleAr);
  String detail(L10n l) => l.t(detailEn, detailAr);
}

/// Metadata for one level inside a level-based Khatty mini-game.
class GameLevelInfo {
  const GameLevelInfo({
    required this.number,
    required this.id,
    required this.titleEn,
    required this.titleAr,
    required this.subtitleEn,
    required this.subtitleAr,
  });

  /// 1-based level number.
  final int number;

  /// Attempt id saved in [History.attempts] (e.g. `game-listen-choose-1`).
  final String id;
  final String titleEn;
  final String titleAr;
  final String subtitleEn;
  final String subtitleAr;

  String title(L10n l) => l.t(titleEn, titleAr);
  String subtitle(L10n l) => l.t(subtitleEn, subtitleAr);
}

/// Best stars earned for a specific game level id (`0` if never completed).
int bestLevelStars(History h, String levelId) {
  var best = 0;
  for (final a in h.attempts) {
    if (a.letter == levelId && a.stars > best) best = a.stars;
  }
  return best;
}

/// Highest unlocked 1-based level number for [levels] (Level 1 is always
/// unlocked; earning >= 1 star on level `N` unlocks level `N + 1`).
int currentUnlockedLevel(History h, List<GameLevelInfo> levels) {
  var unlocked = 1;
  for (var i = 0; i < levels.length - 1; i++) {
    if (bestLevelStars(h, levels[i].id) > 0) {
      unlocked = levels[i + 1].number;
    } else {
      break;
    }
  }
  return unlocked;
}

/// Reusable winding-path level map for Khatty mini-games — mirrors
/// **Writing Adventure** (`JourneyPage`) with a bottom-to-top curved path,
/// circular level nodes, stars, and the child's avatar on the active level.
class GameLevelsPage extends ConsumerWidget {
  const GameLevelsPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.bannerBackground,
    required this.levels,
    required this.levelBuilder,
    this.benefits = const [],
  });

  final String title;
  final String subtitle;
  final Color accentColor;
  final Color bannerBackground;
  final List<GameLevelInfo> levels;

  /// Optional skill-benefit notes shown in an info sheet for parents.
  final List<GameBenefit> benefits;

  /// Builds the playable screen for the chosen 1-based [levelNumber].
  final Widget Function(int levelNumber) levelBuilder;

  static const rowHeight = 148.0;

  /// Horizontal fraction (0..1) of level index [i] along the S-curve.
  static double nodeX(int i) => 0.5 + 0.22 * math.sin(i * 1.45 - 0.5);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider).value;
    final h = data?.history ?? History.empty;
    final avatar = data?.current?.avatar ?? 0;
    final unlockAll = data?.dev.unlockAll ?? false;
    final l = context.l10n;
    final text = Theme.of(context).textTheme;

    final unlocked = unlockAll
        ? levels.length
        : currentUnlockedLevel(h, levels);
    final completed = levels.where((lv) => bestLevelStars(h, lv.id) > 0).length;
    final earnedStars = levels.fold<int>(
      0,
      (sum, lv) => sum + bestLevelStars(h, lv.id),
    );
    final maxStars = levels.length * 3;
    final allCleared = completed == levels.length;

    void openLevel(int number) => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => levelBuilder(number)));

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (benefits.isNotEmpty)
            IconButton(
              key: const Key('game-benefits-button'),
              tooltip: l.t('Benefits of this game', 'فوائد هذه اللعبة'),
              icon: const Icon(Icons.info_outline_rounded),
              onPressed: () => showGameBenefitsSheet(
                context,
                title: title,
                accentColor: accentColor,
                bannerBackground: bannerBackground,
                benefits: benefits,
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: bannerBackground,
                    borderRadius: BorderRadius.circular(KhattyRadii.childCard),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          QalloumMascot(
                            pose: allCleared
                                ? QalloumPose.celebrate
                                : QalloumPose.wave,
                            height: 54,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              allCleared
                                  ? l.t(
                                      'All levels cleared!',
                                      'أنهيت كل المستويات!',
                                    )
                                  : l.t('Level $unlocked', 'المستوى $unlocked'),
                              style: text.titleMedium?.copyWith(
                                color: KhattyColors.childInk,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          KhattyPillBadge(
                            label: '$earnedStars / $maxStars ★',
                            background: KhattyColors.surfaceCard,
                            foreground: KhattyColors.childInk,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: levels.isEmpty ? 0 : completed / levels.length,
                          minHeight: 10,
                          color: accentColor,
                          backgroundColor: KhattyColors.surfaceCard,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  // Reversed: starts at Level 1 at the bottom and climbs up,
                  // just like Writing Adventure.
                  child: ListView(
                    reverse: true,
                    padding: const EdgeInsets.symmetric(
                      vertical: 28,
                      horizontal: 16,
                    ),
                    children: [
                      for (var i = 0; i < levels.length; i++)
                        _LevelPathRow(
                          index: i,
                          level: levels[i],
                          stars: bestLevelStars(h, levels[i].id),
                          locked: levels[i].number > unlocked,
                          isCurrent:
                              levels[i].number == unlocked &&
                              bestLevelStars(h, levels[i].id) == 0,
                          previousIsCurrent:
                              i > 0 &&
                              levels[i - 1].number == unlocked &&
                              bestLevelStars(h, levels[i - 1].id) == 0,
                          unlockedLevel: unlocked,
                          accentColor: accentColor,
                          avatar: avatar,
                          onOpen: () => openLevel(levels[i].number),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows a polished, parent-friendly bottom sheet explaining the skills
/// trained by a Khatty game or adventure.
void showGameBenefitsSheet(
  BuildContext context, {
  required String title,
  required Color accentColor,
  required Color bannerBackground,
  required List<GameBenefit> benefits,
}) {
  final l = context.l10n;
  final text = Theme.of(context).textTheme;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: KhattyColors.creamBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Soft storybook header card with Qalloum.
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: bannerBackground,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  const QalloumMascot(pose: QalloumPose.wave, height: 56),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: text.titleLarge?.copyWith(
                            color: KhattyColors.childInk,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l.t('What this trains', 'المهارات التي تنمّيها'),
                          style: text.bodyMedium?.copyWith(
                            color: accentColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < benefits.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: KhattyColors.surfaceCard,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.22),
                    width: 1.5,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: KhattyColors.cardShadow,
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: bannerBackground,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        benefits[i].icon,
                        color: accentColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            benefits[i].title(l),
                            style: text.titleSmall?.copyWith(
                              color: KhattyColors.childInk,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            benefits[i].detail(l),
                            style: text.bodySmall?.copyWith(
                              color: KhattyColors.textMuted,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              style: FilledButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              child: Text(
                l.t('Got it!', 'فهمت!'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _LevelPathRow extends StatelessWidget {
  const _LevelPathRow({
    required this.index,
    required this.level,
    required this.stars,
    required this.locked,
    required this.isCurrent,
    required this.previousIsCurrent,
    required this.unlockedLevel,
    required this.accentColor,
    required this.avatar,
    required this.onOpen,
  });

  final int index;
  final GameLevelInfo level;
  final int stars;
  final bool locked;
  final bool isCurrent;
  final bool previousIsCurrent;
  final int unlockedLevel;
  final Color accentColor;
  final int avatar;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    final x = GameLevelsPage.nodeX(index);
    final size = isCurrent ? 88.0 : 72.0;
    final previousSize = previousIsCurrent ? 88.0 : 72.0;
    final nodeTop = (GameLevelsPage.rowHeight - size) / 2 - 10;

    final (bg, fg, border) = stars > 0
        ? (
            KhattyColors.successSoft,
            KhattyColors.childInk,
            KhattyColors.success,
          )
        : isCurrent
        ? (accentColor, Colors.white, KhattyColors.star)
        : (
            KhattyColors.surfaceCard,
            KhattyColors.textMuted,
            KhattyColors.surfaceBorder,
          );

    final node = GestureDetector(
      key: Key('game-level-${level.number}'),
      onTap: () {
        if (!locked) {
          onOpen();
        } else {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  l.t(
                    'Finish Level $unlockedLevel to open this one',
                    'أكمل المستوى $unlockedLevel لفتح هذا المستوى',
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
              boxShadow: locked
                  ? null
                  : [
                      BoxShadow(
                        color: (isCurrent ? accentColor : KhattyColors.childInk)
                            .withValues(alpha: 0.16),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: Center(
              child: locked
                  ? Icon(Icons.lock_outline_rounded, color: fg, size: 28)
                  : Text(
                      '${level.number}',
                      style:
                          (isCurrent ? text.displaySmall : text.headlineMedium)
                              ?.copyWith(
                                color: fg,
                                fontWeight: FontWeight.w800,
                              ),
                    ),
            ),
          ),
          const SizedBox(height: 4),
          if (stars > 0)
            KhattyStarRow(stars: stars, size: 18, spacing: 2)
          else
            Text(
              isCurrent ? l.t('Start!', 'ابدأ!') : '${level.number}',
              style: text.labelMedium?.copyWith(
                color: isCurrent ? accentColor : KhattyColors.textMuted,
                fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
        ],
      ),
    );

    return SizedBox(
      height: GameLevelsPage.rowHeight,
      child: LayoutBuilder(
        builder: (context, box) {
          final cx = box.maxWidth * x;
          final avatarOnRight = x <= 0.5;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              if (index > 0)
                Positioned.fill(
                  child: CustomPaint(
                    painter: _PathConnectorPainter(
                      fromX: box.maxWidth * GameLevelsPage.nodeX(index - 1),
                      fromY:
                          GameLevelsPage.rowHeight +
                          (GameLevelsPage.rowHeight - previousSize) / 2 -
                          16,
                      toX: cx,
                      toY: nodeTop + size + 28,
                      color: !locked
                          ? accentColor.withValues(alpha: 0.65)
                          : KhattyColors.surfaceBorder,
                    ),
                  ),
                ),
              // Node circle + stars.
              Positioned(left: cx - size / 2, top: nodeTop, child: node),
              // Child avatar beside the current active node.
              if (isCurrent)
                Positioned(
                  left: avatarOnRight ? cx + size / 2 + 8 : cx - size / 2 - 44,
                  top: nodeTop + size / 2 - 20,
                  child: ProfileAvatar(avatar: avatar, size: 36),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _PathConnectorPainter extends CustomPainter {
  _PathConnectorPainter({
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
    final midY = (fromY + toY) / 2;
    final path = Path()
      ..moveTo(fromX, fromY)
      ..cubicTo(fromX, midY, toX, midY, toX, toY);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    // Draw dashed curved stepping trail.
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      const dash = 10.0;
      const gap = 9.0;
      while (d < metric.length) {
        final end = math.min(d + dash, metric.length);
        canvas.drawPath(metric.extractPath(d, end), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_PathConnectorPainter old) =>
      old.fromX != fromX ||
      old.fromY != fromY ||
      old.toX != toX ||
      old.toY != toY ||
      old.color != color;
}
