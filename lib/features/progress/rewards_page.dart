import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/i18n/l10n.dart';
import '../../core/models/history.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_chrome.dart';
import '../../core/widgets/khatty_components.dart';
import '../../core/widgets/khatty_mascot.dart';
import 'practice_plan.dart';
import 'progress_page.dart';

/// Child Mode "My Stars" tab matching Figma `S-19_ChildRewards_Mobile` and
/// `S-19b_ChildRewards_Empty`:
/// - Empty state: Qalloum card with 3 locked badge hexagons and "Let's play" CTA.
/// - Active state: yellow trophy banner, lavender 7-day streak card, and 3x2
///   hexagonal badges.
class RewardsPage extends ConsumerWidget {
  const RewardsPage({
    super.key,
    required this.onSwitchToParent,
    this.onGoToGames,
  });

  final VoidCallback onSwitchToParent;
  final VoidCallback? onGoToGames;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider).value;
    final p = data?.current;
    if (data == null || p == null) return const SizedBox.shrink();
    final h = data.history;
    final lang = p.language;
    final l = context.l10n;
    final stars = totalStars(h, language: lang);
    final streak = streakDays(h);
    final lettersDone = bestStars(h, language: lang).length;
    final hasWords = h.attempts.any((a) => a.kind == PracticeKind.word);
    final text = Theme.of(context).textTheme;

    final badges = <_BadgeSpec>[
      _BadgeSpec(
        label: l.t('First Star', 'أول نجمة'),
        icon: Icons.star_rounded,
        topColor: const Color(0xFFFFD85A),
        bottomColor: const Color(0xFFF0A21A),
        unlocked: stars >= 1,
      ),
      _BadgeSpec(
        label: l.t('5 Days', '٥ أيام'),
        icon: Icons.local_fire_department_rounded,
        topColor: const Color(0xFFFFA552),
        bottomColor: const Color(0xFFE96A2C),
        unlocked: streak >= 5,
      ),
      _BadgeSpec(
        label: l.t('Level Hero', 'بطل المستوى'),
        icon: Icons.terrain_rounded,
        topColor: const Color(0xFF7AD0FA),
        bottomColor: const Color(0xFF2B8FE0),
        unlocked: h.challenges.isNotEmpty,
      ),
      _BadgeSpec(
        label: l.t('Golden Pen', 'القلم الذهبي'),
        icon: Icons.edit_rounded,
        topColor: const Color(0xFF6CD9A6),
        bottomColor: const Color(0xFF289C68),
        unlocked: lettersDone >= 10,
      ),
      _BadgeSpec(
        label: l.t('Word Star', 'نجم الكلمات'),
        icon: Icons.auto_awesome_rounded,
        topColor: const Color(0xFFB394FA),
        bottomColor: const Color(0xFF7B4FE0),
        unlocked: hasWords,
      ),
      _BadgeSpec(
        label: l.t('Master', 'المتميّز'),
        icon: Icons.emoji_events_rounded,
        topColor: const Color(0xFF6FA8F8),
        bottomColor: const Color(0xFF2865CE),
        unlocked: stars >= 30,
      ),
    ];

    final isEmpty =
        stars == 0 &&
        h.challenges.isEmpty &&
        h.attempts.isEmpty &&
        h.games.isEmpty;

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
                  titleOverride: isEmpty ? l.navMyStars : null,
                  onSwitchToParent: onSwitchToParent,
                ),
                const SizedBox(height: 14),
                if (isEmpty) ...[
                  KhattyPastelCard(
                    key: const Key('rewards-empty-card'),
                    background: KhattyColors.surfaceCard,
                    borderColor: KhattyColors.surfaceBorder,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 28,
                    ),
                    child: Column(
                      children: [
                        const QalloumMascot(
                          pose: QalloumPose.wave,
                          height: 112,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          l.t(
                            'Play to earn your first badge!',
                            'العب لتحصل على أول وسام!',
                          ),
                          textAlign: TextAlign.center,
                          style: text.headlineSmall?.copyWith(
                            color: KhattyColors.childInk,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l.t(
                            'Every game brings you closer to a new badge.',
                            'كل لعبة تقرّبك من وسام جديد.',
                          ),
                          textAlign: TextAlign.center,
                          style: text.bodyMedium?.copyWith(
                            color: KhattyColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < 3; i++) ...[
                              if (i > 0) const SizedBox(width: 14),
                              SizedBox(
                                width: 64,
                                height: 68,
                                child: CustomPaint(
                                  painter: const _HexPainter(
                                    topColor: Color(0xFFD0D9E4),
                                    bottomColor: Color(0xFF9AA8B8),
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.lock_outline_rounded,
                                      size: 26,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            key: const Key('rewards-empty-play'),
                            onPressed: onGoToGames,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(56),
                            ),
                            child: Text(l.t("Let's play", 'هيا نلعب')),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  KhattyPastelCard(
                    background: KhattyColors.starSoft,
                    padding: const EdgeInsets.all(20),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ProgressPage(),
                      ),
                    ),
                    child: Row(
                      children: [
                        const _TrophyIllustration(),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                stars > 0
                                    ? l.t(
                                        "You're a superstar!",
                                        'أنت نجم رائع!',
                                      )
                                    : l.t(
                                        'Ready for your first star?',
                                        'هل أنت مستعد لأول نجمة؟',
                                      ),
                                style: text.headlineSmall?.copyWith(
                                  color: KhattyColors.childInk,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l.t(
                                  'You collected $stars ${stars == 1 ? 'star' : 'stars'} so far.',
                                  'جمعت $stars نجوم حتى الآن.',
                                ),
                                style: text.bodyMedium?.copyWith(
                                  color: KhattyColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _StreakWeekCard(streak: streak, history: h),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l.t('My Badges', 'أوسمتي'),
                          style: text.headlineSmall?.copyWith(
                            color: KhattyColors.childInk,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ProgressPage(),
                          ),
                        ),
                        child: Text(l.t('All letters', 'كل الحروف')),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  KhattyPastelCard(
                    background: KhattyColors.surfaceCard,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 20,
                    ),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 8,
                            childAspectRatio: 0.92,
                          ),
                      itemCount: badges.length,
                      itemBuilder: (_, i) => _HexBadgeTile(badge: badges[i]),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TrophyIllustration extends StatelessWidget {
  const _TrophyIllustration();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 74,
      height: 74,
      decoration: BoxDecoration(
        color: KhattyColors.surfaceCard.withValues(alpha: 0.65),
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.emoji_events_rounded,
        size: 48,
        color: Color(0xFFF3A712),
      ),
    );
  }
}

class _StreakWeekCard extends StatelessWidget {
  const _StreakWeekCard({required this.streak, required this.history});

  final int streak;
  final History history;

  static const _dayLabelsEn = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _dayLabelsAr = ['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح'];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    final dayLabels = l.isAr ? _dayLabelsAr : _dayLabelsEn;
    final now = DateTime.now();
    // Monday of the current week (weekday: 1=Mon .. 7=Sun).
    final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    final activeDays = <DateTime>{
      for (final a in history.attempts)
        DateTime(a.at.toLocal().year, a.at.toLocal().month, a.at.toLocal().day),
      for (final c in history.checks)
        DateTime(c.at.toLocal().year, c.at.toLocal().month, c.at.toLocal().day),
      for (final g in history.games)
        DateTime(g.at.toLocal().year, g.at.toLocal().month, g.at.toLocal().day),
    };
    final today = DateTime(now.year, now.month, now.day);

    return KhattyPastelCard(
      background: KhattyColors.pastelLavender,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_fire_department_rounded,
                color: Color(0xFFF06A24),
                size: 24,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  streak > 0
                      ? l.t(
                          "You're on a $streak-day streak!",
                          'لديك سلسلة من $streak أيام متواصلة!',
                        )
                      : l.t(
                          'Start your practice streak today!',
                          'ابدأ سلسلة تمرينك اليوم!',
                        ),
                  style: text.titleMedium?.copyWith(
                    color: KhattyColors.childInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 7; i++)
                Builder(
                  builder: (_) {
                    final day = DateTime(
                      monday.year,
                      monday.month,
                      monday.day + i,
                    );
                    final done = activeDays.contains(day);
                    final isToday = day == today;
                    return Column(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: done
                                ? KhattyColors.primary
                                : KhattyColors.surfaceCard,
                            border: isToday && !done
                                ? Border.all(
                                    color: KhattyColors.primary,
                                    width: 2.5,
                                  )
                                : null,
                          ),
                          child: done
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 20,
                                )
                              : null,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          dayLabels[i],
                          style: text.bodySmall?.copyWith(
                            color: isToday
                                ? KhattyColors.primaryDark
                                : KhattyColors.textMuted,
                            fontWeight: isToday
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BadgeSpec {
  const _BadgeSpec({
    required this.label,
    required this.icon,
    required this.topColor,
    required this.bottomColor,
    required this.unlocked,
  });

  final String label;
  final IconData icon;
  final Color topColor;
  final Color bottomColor;
  final bool unlocked;
}

class _HexBadgeTile extends StatelessWidget {
  const _HexBadgeTile({required this.badge});

  final _BadgeSpec badge;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 68,
          height: 74,
          child: CustomPaint(
            painter: _HexPainter(
              topColor: badge.unlocked
                  ? badge.topColor
                  : const Color(0xFFD0D9E4),
              bottomColor: badge.unlocked
                  ? badge.bottomColor
                  : const Color(0xFF9AA8B8),
            ),
            child: Center(
              child: Icon(
                badge.unlocked ? badge.icon : Icons.lock_outline_rounded,
                color: Colors.white,
                size: 30,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          badge.label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: KhattyTheme.fontFamily,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: badge.unlocked
                ? KhattyColors.childInk
                : KhattyColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class _HexPainter extends CustomPainter {
  const _HexPainter({required this.topColor, required this.bottomColor});

  final Color topColor;
  final Color bottomColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = math.min(cx, cy) - 2;
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final angle = (math.pi / 3) * i - math.pi / 2;
      final x = cx + r * math.cos(angle);
      final y = cy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();

    final rect = Offset.zero & size;
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [topColor, bottomColor],
        ).createShader(rect),
    );

    // Subtle top sheen
    canvas.save();
    canvas.clipPath(path);
    canvas.drawCircle(
      Offset(cx, cy - r * 0.65),
      r * 0.9,
      Paint()..color = Colors.white.withValues(alpha: 0.16),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HexPainter old) =>
      old.topColor != topColor || old.bottomColor != bottomColor;
}
