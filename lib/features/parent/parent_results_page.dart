import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/models/profile.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_chrome.dart';
import '../../core/widgets/khatty_components.dart';
import '../export/drawing_exporter.dart';
import '../profiles/profile_avatar.dart';
import '../progress/progress_page.dart';
import 'handwriting_summary.dart';
import 'report_pdf.dart';

/// Parent Mode "Results" tab matching Figma `P-01_ParentResults_Tab`:
/// summary card with indicator pill, 3 metric rows, and 5-axis radar chart.
class ParentResultsPage extends ConsumerWidget {
  const ParentResultsPage({
    super.key,
    required this.onSwitchToChild,
    this.exporter,
  });

  final VoidCallback onSwitchToChild;
  final DrawingExporter? exporter;

  Future<void> _showReportDialog(
    BuildContext context,
    Profile profile,
    HandwritingSummary summary,
  ) async {
    final report = summary.toTextReport(profile);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Progress report'),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: SelectableText(
              report,
              key: const Key('parent-report-text'),
              style: Theme.of(dialogContext).textTheme.bodyMedium
                  ?.copyWith(fontFamily: 'monospace', fontSize: 12.5),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
          OutlinedButton.icon(
            key: const Key('copy-report-button'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: report));
              if (!dialogContext.mounted) return;
              ScaffoldMessenger.of(dialogContext).showSnackBar(
                const SnackBar(content: Text('Report copied to clipboard')),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copy'),
          ),
          FilledButton.icon(
            key: const Key('save-report-button'),
            onPressed: () async {
              final exp = exporter ?? DrawingExporter();
              final stem = DrawingExporter.fileStem(
                'report_${profile.researchCode ?? profile.name}',
                DateTime.now(),
              );
              try {
                final file = await exp.saveText(stem, report);
                if (!dialogContext.mounted) return;
                Navigator.of(dialogContext).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Report saved to ${file.path}')),
                );
              } catch (e) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(content: Text('Could not save report: $e')),
                );
              }
            },
            icon: const Icon(Icons.description_outlined, size: 18),
            label: const Text('Save TXT'),
          ),
          FilledButton.icon(
            key: const Key('save-pdf-button'),
            onPressed: () async {
              final exp = exporter ?? DrawingExporter();
              final stem = DrawingExporter.fileStem(
                'report_${profile.researchCode ?? profile.name}',
                DateTime.now(),
              );
              try {
                final bytes = await buildParentReportPdf(profile, summary);
                final file = await exp.saveBytes(stem, 'pdf', bytes);
                if (!dialogContext.mounted) return;
                Navigator.of(dialogContext).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('PDF saved to ${file.path}')),
                );
              } catch (e) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(content: Text('Could not save PDF: $e')),
                );
              }
            },
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: const Text('Save PDF'),
          ),
          OutlinedButton.icon(
            key: const Key('share-pdf-button'),
            onPressed: () async {
              final exp = exporter ?? DrawingExporter();
              final stem = DrawingExporter.fileStem(
                'report_${profile.researchCode ?? profile.name}',
                DateTime.now(),
              );
              try {
                final bytes = await buildParentReportPdf(profile, summary);
                final file = await exp.saveBytes(stem, 'pdf', bytes);
                await SharePlus.instance.share(
                  ShareParams(
                    files: [XFile(file.path)],
                    subject: "${profile.name}'s Khatty Progress Report",
                    text: 'Handwriting progress summary from Khatty.',
                  ),
                );
              } catch (e) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(content: Text('Could not open share sheet: $e')),
                );
              }
            },
            icon: const Icon(Icons.share_outlined, size: 18),
            label: const Text('Share'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider).value;
    final p = data?.current;
    if (data == null || p == null) return const SizedBox.shrink();
    final h = data.history;
    final summary = HandwritingSummary.fromHistory(h);
    final onTrack = summary.onTrack;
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
                        summary.lettersPractised == 0
                            ? 'Complete a few letter exercises or a writing check to see personalized progress insights here.'
                            : onTrack
                            ? '${p.name} is making steady progress across ${summary.lettersPractised} letters with an average of ${summary.avgStars.toStringAsFixed(1)} stars.'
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
                        subtitle: summary.lettersPractised == 0
                            ? 'No letters copied yet'
                            : '${summary.lettersPractised} of 26 letters · ${summary.avgStars.toStringAsFixed(1)} avg stars',
                        good: summary.avgStars >= 2.2,
                      ),
                      const SizedBox(height: 14),
                      _MetricRow(
                        icon: Icons.timeline_rounded,
                        title: 'Practice consistency',
                        subtitle: summary.streak > 0
                            ? '${summary.streak}-day active streak'
                            : 'Try 5 minutes a day',
                        good: summary.streak >= 3,
                      ),
                      const SizedBox(height: 14),
                      _MetricRow(
                        icon: Icons.assignment_turned_in_outlined,
                        title: 'Writing checks',
                        subtitle: summary.checksCompleted == 0
                            ? 'Not taken yet'
                            : summary.recentCheckScore != null
                            ? '${summary.checksCompleted} completed · ${(summary.recentCheckScore! * 100).round()}% indicator'
                            : summary.recentCheckCompletionRate != null
                            ? '${summary.checksCompleted} completed · ${(summary.recentCheckCompletionRate! * 100).round()}% tasks done'
                            : '${summary.checksCompleted} completed',
                        good: summary.checksCompleted > 0,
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
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CustomPaint(
                              key: const Key('parent-radar-chart'),
                              size: Size.infinite,
                              painter: _RadarChartPainter(
                                labels: HandwritingSummary.radarLabels,
                                values: summary.radarValues,
                                hasData: summary.hasData,
                              ),
                            ),
                            if (!summary.hasData)
                              Container(
                                key: const Key('radar-empty-note'),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: KhattyColors.surfaceCard.withValues(
                                    alpha: 0.92,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: KhattyColors.surfaceBorder,
                                  ),
                                ),
                                child: Text(
                                  'No practice data yet',
                                  style: text.labelLarge?.copyWith(
                                    color: KhattyColors.textMuted,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                // Multi-session trend line card matching Figma P-01 scrolled
                KhattyPastelCard(
                  background: KhattyColors.surfaceCard,
                  borderColor: KhattyColors.surfaceBorder,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Progress over time',
                        style: text.titleLarge?.copyWith(
                          color: KhattyColors.childInk,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        summary.trend.length >= 2
                            ? 'Average handwriting indicator across recent practice days'
                            : 'Practise on 2 or more days to see a multi-session trend',
                        style: text.bodySmall?.copyWith(
                          color: KhattyColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 150,
                        child: summary.trend.length >= 2
                            ? CustomPaint(
                                key: const Key('parent-trend-chart'),
                                size: Size.infinite,
                                painter: _TrendChartPainter(
                                  points: summary.trend,
                                ),
                              )
                            : Container(
                                key: const Key('trend-empty-note'),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: KhattyColors.surfaceApp,
                                  borderRadius: BorderRadius.circular(
                                    KhattyRadii.card,
                                  ),
                                ),
                                child: Text(
                                  summary.trend.isEmpty
                                      ? 'No sessions recorded yet'
                                      : '1 session day recorded — check back after your next day!',
                                  textAlign: TextAlign.center,
                                  style: text.bodyMedium?.copyWith(
                                    color: KhattyColors.textMuted,
                                  ),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                KhattyPastelCard(
                  background: KhattyColors.primarySoft,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.summarize_outlined,
                        color: KhattyColors.primaryDark,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Share progress report',
                              style: text.titleSmall?.copyWith(
                                color: KhattyColors.childInk,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Export PDF, save text, or share with teachers and therapists.',
                              style: text.bodySmall?.copyWith(
                                color: KhattyColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        key: const Key('export-parent-report'),
                        onPressed: () => _showReportDialog(context, p, summary),
                        child: const Text('Export'),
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
  const _RadarChartPainter({
    required this.labels,
    required this.values,
    required this.hasData,
  });

  final List<String> labels;
  final List<double> values;
  final bool hasData;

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

    // Only draw the data polygon when real practice data exists.
    if (hasData) {
      final dataPath = Path();
      final pts = <Offset>[];
      for (var i = 0; i < n; i++) {
        final pt = pointAt(i, radius * values[i].clamp(0.0, 1.0));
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

      for (final pt in pts) {
        canvas.drawCircle(pt, 4.5, Paint()..color = KhattyColors.primary);
      }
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
  bool shouldRepaint(_RadarChartPainter old) =>
      old.values != values || old.hasData != hasData;
}

/// Multi-session handwriting trend line chart matching Figma `P-01` scrolled.
class _TrendChartPainter extends CustomPainter {
  const _TrendChartPainter({required this.points});

  final List<TrendPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    const leftPad = 34.0;
    const rightPad = 14.0;
    const topPad = 12.0;
    const bottomPad = 24.0;
    final chartW = (size.width - leftPad - rightPad).clamp(
      1.0,
      double.infinity,
    );
    final chartH = (size.height - topPad - bottomPad).clamp(
      1.0,
      double.infinity,
    );

    final gridPaint = Paint()
      ..color = KhattyColors.surfaceBorder
      ..strokeWidth = 1;

    for (final pct in const [0.0, 0.5, 1.0]) {
      final y = topPad + chartH * (1 - pct);
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(size.width - rightPad, y),
        gridPaint,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: '${(pct * 100).round()}%',
          style: const TextStyle(
            fontFamily: KhattyTheme.fontFamily,
            fontSize: 10,
            color: KhattyColors.textMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(leftPad - tp.width - 6, y - tp.height / 2));
    }

    final offsets = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final x = leftPad + chartW * (i / (points.length - 1));
      final y = topPad + chartH * (1 - points[i].score.clamp(0.0, 1.0));
      offsets.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (final o in offsets.skip(1)) {
      linePath.lineTo(o.dx, o.dy);
    }

    final areaPath = Path.from(linePath)
      ..lineTo(offsets.last.dx, topPad + chartH)
      ..lineTo(offsets.first.dx, topPad + chartH)
      ..close();

    canvas.drawPath(
      areaPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            KhattyColors.primary.withValues(alpha: 0.24),
            KhattyColors.primary.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(leftPad, topPad, chartW, chartH)),
    );

    canvas.drawPath(
      linePath,
      Paint()
        ..color = KhattyColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    for (var i = 0; i < offsets.length; i++) {
      canvas.drawCircle(
        offsets[i],
        4.5,
        Paint()..color = KhattyColors.surfaceCard,
      );
      canvas.drawCircle(offsets[i], 3.5, Paint()..color = KhattyColors.primary);
      // Show date labels cleanly without crowding
      final showLabel =
          points.length <= 5 ||
          i == 0 ||
          i == points.length - 1 ||
          i == points.length ~/ 2;
      if (showLabel) {
        final tp = TextPainter(
          text: TextSpan(
            text: points[i].shortLabel,
            style: const TextStyle(
              fontFamily: KhattyTheme.fontFamily,
              fontSize: 10,
              color: KhattyColors.textMuted,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(
          canvas,
          Offset(
            (offsets[i].dx - tp.width / 2).clamp(0.0, size.width - tp.width),
            topPad + chartH + 6,
          ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_TrendChartPainter old) => old.points != points;
}
