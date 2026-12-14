import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/i18n/l10n.dart';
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
    final l = context.l10n;
    final report = summary.toTextReport(profile);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.t('Progress report', 'تقرير التقدّم')),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: SelectableText(
              report,
              key: const Key('parent-report-text'),
              style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                fontFamily: l.isAr ? KhattyTheme.fontFamily : 'monospace',
                fontSize: 12.5,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l.close),
          ),
          OutlinedButton.icon(
            key: const Key('copy-report-button'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: report));
              if (!dialogContext.mounted) return;
              ScaffoldMessenger.of(dialogContext).showSnackBar(
                SnackBar(
                  content: Text(
                    l.t('Report copied to clipboard', 'تم نسخ التقرير'),
                  ),
                ),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: Text(l.t('Copy', 'نسخ')),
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
                  SnackBar(
                    content: Text(
                      l.t(
                        'Report saved to ${file.path}',
                        'تم حفظ التقرير في ${file.path}',
                      ),
                    ),
                  ),
                );
              } catch (e) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(
                    content: Text(
                      l.t('Could not save report: $e', 'تعذّر حفظ التقرير: $e'),
                    ),
                  ),
                );
              }
            },
            icon: const Icon(Icons.description_outlined, size: 18),
            label: Text(l.t('Save TXT', 'حفظ نص')),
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
                  SnackBar(
                    content: Text(
                      l.t(
                        'PDF saved to ${file.path}',
                        'تم حفظ ملف PDF في ${file.path}',
                      ),
                    ),
                  ),
                );
              } catch (e) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(
                    content: Text(
                      l.t('Could not save PDF: $e', 'تعذّر حفظ ملف PDF: $e'),
                    ),
                  ),
                );
              }
            },
            icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
            label: Text(l.t('Save PDF', 'حفظ PDF')),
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
                    subject: l.t(
                      "${profile.name}'s Khatty Progress Report",
                      'تقرير تقدّم ${profile.name} في خطي',
                    ),
                    text: l.t(
                      'Handwriting progress summary from Khatty.',
                      'ملخص تقدّم الخط من تطبيق خطي.',
                    ),
                  ),
                );
              } catch (e) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(
                    content: Text(
                      l.t(
                        'Could not open share sheet: $e',
                        'تعذّر فتح نافذة المشاركة: $e',
                      ),
                    ),
                  ),
                );
              }
            },
            icon: const Icon(Icons.share_outlined, size: 18),
            label: Text(l.t('Share', 'مشاركة')),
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
    final l = context.l10n;
    final summary = HandwritingSummary.fromHistory(h, language: p.language);
    final onTrack = summary.onTrack;
    final text = Theme.of(context).textTheme;

    final lastDate = h.attempts.isNotEmpty
        ? l.t(
            'Last practice: ${l.formatWhen(h.attempts.last.at)}',
            'آخر تمرين: ${l.formatWhen(h.attempts.last.at)}',
          )
        : l.t('No sessions yet', 'لا توجد جلسات بعد');

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                KhattyParentHeader(
                  title: l.t("${p.name}'s Results", 'نتائج ${p.name}'),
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
                                  p.name,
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
                            label: onTrack
                                ? l.t('On track', 'على المسار الصحيح')
                                : l.t('Building', 'قيد التطوّر'),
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
                            ? l.t(
                                'Complete a few letter exercises or games to see personalized progress insights here.',
                                'أكمل بعض تمارين الحروف أو الألعاب لتظهر هنا مؤشرات التقدّم.',
                              )
                            : onTrack
                            ? l.t(
                                '${p.name} is making steady progress across ${summary.lettersPractised} letters with an average of ${summary.avgStars.toStringAsFixed(1)} stars.',
                                'يحرز ${p.name} تقدّماً ثابتاً عبر ${summary.lettersPractised} حرفاً بمتوسط ${summary.avgStars.toStringAsFixed(1)} نجوم.',
                              )
                            : l.t(
                                'We noticed a few letters that could use extra practice. Short daily sessions with Qalloum will help build confidence.',
                                'لاحظنا بعض الحروف التي تحتاج لمزيد من التمرين. جلسات يومية قصيرة مع قلّوم ستبني الثقة.',
                              ),
                        style: text.bodyLarge?.copyWith(
                          color: KhattyColors.childInk,
                        ),
                      ),
                      const SizedBox(height: 12),
                      KhattyPillBadge(
                        label: l.t(
                          'Practice indicator, not a medical diagnosis',
                          'مؤشر تعليمي للتمرين وليس تشخيصاً طبياً',
                        ),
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
                        title: l.t('Letter accuracy', 'دقّة الحروف'),
                        subtitle: summary.lettersPractised == 0
                            ? l.t('No letters copied yet', 'لم تُنسخ حروف بعد')
                            : l.t(
                                '${summary.lettersPractised} of ${summary.totalLetters} letters · ${summary.avgStars.toStringAsFixed(1)} avg stars',
                                '${summary.lettersPractised} من ${summary.totalLetters} حرفاً · متوسط ${summary.avgStars.toStringAsFixed(1)} نجوم',
                              ),
                        good: summary.avgStars >= 2.2,
                      ),
                      const SizedBox(height: 14),
                      _MetricRow(
                        icon: Icons.timeline_rounded,
                        title: l.t(
                          'Practice consistency',
                          'الانتظام في التمرين',
                        ),
                        subtitle: summary.streak > 0
                            ? l.t(
                                '${summary.streak}-day active streak',
                                'سلسلة نشطة لـ ${summary.streak} أيام',
                              )
                            : l.t('Try 5 minutes a day', 'جرّب ٥ دقائق يومياً'),
                        good: summary.streak >= 3,
                      ),
                      const SizedBox(height: 14),
                      _MetricRow(
                        icon: Icons.spellcheck_rounded,
                        title: l.t('Words practised', 'الكلمات المتدرّب عليها'),
                        subtitle: summary.wordsPractised == 0
                            ? l.t('No words written yet', 'لم تُكتب كلمات بعد')
                            : l.t(
                                '${summary.wordsPractised} of ${summary.totalWords} words',
                                '${summary.wordsPractised} من ${summary.totalWords} كلمة',
                              ),
                        good: summary.wordsPractised >= 3,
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
                              l.t('Overall picture', 'الصورة العامة'),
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
                            child: Text(
                              l.t('Full breakdown', 'التفاصيل الكاملة'),
                            ),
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
                                labels: HandwritingSummary.radarLabelsFor(
                                  l.language,
                                ),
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
                                  l.t(
                                    'No practice data yet',
                                    'لا توجد بيانات تمرين بعد',
                                  ),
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
                        l.t('Progress over time', 'التقدّم عبر الأيام'),
                        style: text.titleLarge?.copyWith(
                          color: KhattyColors.childInk,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        summary.trend.length >= 2
                            ? l.t(
                                'Average handwriting indicator across recent practice days',
                                'متوسط مؤشر الخط خلال أيام التمرين الأخيرة',
                              )
                            : l.t(
                                'Practise on 2 or more days to see a multi-session trend',
                                'تدرّب في يومين أو أكثر لمشاهدة منحنى التقدّم',
                              ),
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
                                      ? l.t(
                                          'No sessions recorded yet',
                                          'لم تُسجّل جلسات بعد',
                                        )
                                      : l.t(
                                          '1 session day recorded — check back after your next day!',
                                          'تم تسجيل يوم واحد — عد بعد تمرين اليوم التالي!',
                                        ),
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
                              l.t(
                                'Share progress report',
                                'مشاركة تقرير التقدّم',
                              ),
                              style: text.titleSmall?.copyWith(
                                color: KhattyColors.childInk,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              l.t(
                                'Export PDF, save text, or share with teachers and therapists.',
                                'صدّر PDF أو احفظ نصاً أو شاركه مع المعلمين والأخصائيين.',
                              ),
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
                        child: Text(l.t('Export', 'تصدير')),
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
