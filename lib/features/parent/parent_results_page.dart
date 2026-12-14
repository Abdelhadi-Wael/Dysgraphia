import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/profile.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_chrome.dart';
import '../../core/widgets/khatty_components.dart';
import '../profiles/profile_avatar.dart';
import '../progress/practice_plan.dart';
import '../progress/progress_page.dart';
import '../words/word_templates.dart';

/// Parent Mode "Results" tab matching Figma `P-01_ParentResults_Tab`:
/// summary card with indicator pill, 3 metric rows, and 5-axis radar chart.
class ParentResultsPage extends ConsumerWidget {
  const ParentResultsPage({super.key, required this.onSwitchToChild});

  final VoidCallback onSwitchToChild;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider).requireValue;
    final p = data.current;
    if (p == null) return const SizedBox.shrink();
    final h = data.history;
    final best = bestStars(h);
    final stars = totalStars(h);
    final streak = streakDays(h);
    final wordsDone = bestStarsFor(h, practiceWords.keys).length;
    final avgStars = best.isEmpty
        ? 0.0
        : best.values.reduce((a, b) => a + b) / best.length;
    final onTrack = avgStars >= 2.2 && best.length >= 3;
    final text = Theme.of(context).textTheme;

    final lastDate = h.checks.isNotEmpty
        ? 'Last check: ${formatWhen(h.checks.last.at)}'
        : h.attempts.isNotEmpty
        ? 'Last practice: ${formatWhen(h.attempts.last.at)}'
        : 'No sessions yet';

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                KhattyParentHeader(
                  title: "${p.name}'s Results",
                  onSwitchToChild: onSwitchToChild,
                ),
                const SizedBox(height: 16),
                // Summary card
                KhattyPastelCard(
                  background: KhattyColors.surfaceCard,
                  borderColor: KhattyColors.surfaceBorder,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ProfileAvatar(avatar: p.avatar, size: 52),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${p.name} · ${p.mode == ProfileMode.kid ? 'Child' : 'Adult'}',
                                  style: text.titleMedium?.copyWith(
                                    color: KhattyColors.childInk,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  lastDate,
                                  style: text.bodySmall?.copyWith(
                                    color: KhattyColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          KhattyPillBadge(
                            label: onTrack ? 'On track' : 'Building',
                            icon: onTrack
                                ? Icons.check_circle_outline_rounded
                                : Icons.warning_amber_rounded,
                            background: onTrack
                                ? KhattyColors.riskMildSoft
                                : KhattyColors.riskModerateSoft,
                            foreground: onTrack
                                ? KhattyColors.riskMild
                                : KhattyColors.riskModerate,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        best.isEmpty
                            ? 'Complete a few letter exercises or a writing check to see personalized progress insights here.'
                            : onTrack
                            ? '${p.name} is making steady progress across ${best.length} letters with an average of ${avgStars.toStringAsFixed(1)} stars.'
                            : 'We noticed a few letters that could use extra practice. Short daily sessions with Qalloum will help build confidence.',
                        style: text.bodyLarge?.copyWith(
                          color: KhattyColors.childInk,
                        ),
                      ),
                      const SizedBox(height: 12),
                      KhattyPillBadge(
                        label: 'Practice indicator, not a medical diagnosis',
                        icon: Icons.info_outline_rounded,
                        background: KhattyColors.riskModerateSoft,
                        foreground: KhattyColors.riskModerate,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                // Metric rows card
                KhattyPastelCard(
                  background: KhattyColors.surfaceCard,
                  borderColor: KhattyColors.surfaceBorder,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Column(
                    children: [
                      _MetricRow(
                        icon: Icons.auto_graph_rounded,
                        title: 'Letter accuracy',
                        subtitle: best.isEmpty
                            ? 'No letters copied yet'
                            : '${best.length} of 26 letters · ${avgStars.toStringAsFixed(1)} avg stars',
                        good: avgStars >= 2.2,
                      ),
                      const SizedBox(height: 14),
                      _MetricRow(
                        icon: Icons.timeline_rounded,
                        title: 'Practice consistency',
                        subtitle: streak > 0
                            ? '$streak-day active streak'
                            : 'Try 5 minutes a day',
                        good: streak >= 3,
                      ),
                      const SizedBox(height: 14),
                      _MetricRow(
                        icon: Icons.more_vert_rounded,
                        title: 'Writing checks',
                        subtitle: h.checks.isEmpty
                            ? 'Not taken yet'
                            : '${h.checks.length} completed',
                        good: h.checks.isNotEmpty,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                // Radar chart card
                KhattyPastelCard(
                  background: KhattyColors.surfaceCard,
                  borderColor: KhattyColors.surfaceBorder,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Overall picture',
                              style: text.titleLarge?.copyWith(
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
                            child: const Text('Full breakdown'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 230,
                        child: CustomPaint(
                          size: Size.infinite,
                          painter: _RadarChartPainter(
                            labels: const [
                              'Letters',
                              'Stars',
                              'Words',
                              'Streak',
                              'Checks',
                            ],
                            values: [
                              (best.length / 26).clamp(0.15, 1.0),
                              (stars / 78).clamp(0.15, 1.0),
                              (wordsDone / practiceWords.length).clamp(
                                0.15,
                                1.0,
                              ),
                              (streak / 7).clamp(0.15, 1.0),
                              (h.checks.length / 3).clamp(0.15, 1.0),
                            ],
                          ),
                        ),
                      ),
                    ],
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

class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.good,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool good;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: KhattyColors.primarySoft,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: KhattyColors.primary, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: text.titleSmall?.copyWith(
                  color: KhattyColors.childInk,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                style: text.bodySmall?.copyWith(color: KhattyColors.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        KhattyPillBadge(
          label: good ? 'Good' : 'Needs practice',
          background: good
              ? KhattyColors.riskMildSoft
              : KhattyColors.riskModerateSoft,
          foreground: good ? KhattyColors.riskMild : KhattyColors.riskModerate,
        ),
      ],
    );
  }
}

/// 5-axis radar chart matching Figma `P-01_ParentResults_Tab`.
class _RadarChartPainter extends CustomPainter {
  const _RadarChartPainter({required this.labels, required this.values});

  final List<String> labels;
  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 + 4;
    final radius = math.min(size.width, size.height) * 0.34;
    final n = values.length;

    Offset pointAt(int i, double r) {
      final angle = (2 * math.pi * i / n) - math.pi / 2;
      return Offset(cx + r * math.cos(angle), cy + r * math.sin(angle));
    }

    final gridPaint = Paint()
      ..color = KhattyColors.surfaceBorder
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // 4 concentric pentagons
    for (var ring = 1; ring <= 4; ring++) {
      final r = radius * (ring / 4);
      final path = Path();
      for (var i = 0; i < n; i++) {
        final pt = pointAt(i, r);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    // Radial spokes
    for (var i = 0; i < n; i++) {
      canvas.drawLine(Offset(cx, cy), pointAt(i, radius), gridPaint);
    }

    // Data polygon
    final dataPath = Path();
    final pts = <Offset>[];
    for (var i = 0; i < n; i++) {
      final pt = pointAt(i, radius * values[i]);
      pts.add(pt);
      if (i == 0) {
        dataPath.moveTo(pt.dx, pt.dy);
      } else {
        dataPath.lineTo(pt.dx, pt.dy);
      }
    }
    dataPath.close();

    canvas.drawPath(
      dataPath,
      Paint()
        ..color = KhattyColors.primary.withValues(alpha: 0.22)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = KhattyColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Vertex dots
    for (final pt in pts) {
      canvas.drawCircle(pt, 4.5, Paint()..color = KhattyColors.primary);
    }

    // Axis labels
    for (var i = 0; i < n; i++) {
      final lp = pointAt(i, radius + 24);
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(
            fontFamily: KhattyTheme.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: KhattyColors.textMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(lp.dx - tp.width / 2, lp.dy - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_RadarChartPainter old) => old.values != values;
}
