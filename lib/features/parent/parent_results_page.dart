import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/i18n/l10n.dart';
import '../../core/models/history.dart';
import '../../core/models/profile.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_chrome.dart';
import '../../core/widgets/khatty_components.dart';
import '../export/drawing_exporter.dart';
import 'ai_screening_card.dart';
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
    final text = Theme.of(context).textTheme;

    // Learning Analytics KPI calculations
    final avgAccuracy = h.attempts.isEmpty
        ? 0.0
        : h.attempts.map((a) => a.overall).reduce((a, b) => a + b) /
              h.attempts.length;
    var totalPracticeMs = 0;
    var traceCount = 0;
    var copyCount = 0;
    var wordCount = 0;
    var gameCount = 0;
    var traceSec = 0.0;
    var copySec = 0.0;
    var wordSec = 0.0;
    var gameSec = 0.0;
    for (final a in h.attempts) {
      var durSec = 0.0;
      if (a.drawing.strokes.isNotEmpty) {
        final first = a.drawing.strokes.first.points;
        final last = a.drawing.strokes.last.points;
        if (first.isNotEmpty && last.isNotEmpty) {
          final ms = math.max(0, last.last.t - first.first.t);
          totalPracticeMs += ms;
          durSec = ms / 1000.0;
        }
      }
      switch (a.kind) {
        case PracticeKind.trace:
          traceCount++;
          traceSec += durSec;
        case PracticeKind.copy:
          copyCount++;
          copySec += durSec;
        case PracticeKind.word:
          wordCount++;
          wordSec += durSec;
        case PracticeKind.game:
          gameCount++;
          gameSec += durSec;
      }
    }
    final totalSec = totalPracticeMs ~/ 1000;
    final mins = totalSec ~/ 60;
    final secs = totalSec % 60;
    final timeLabel = mins > 0 ? '${mins}m ${secs}s' : '${secs}s';
    final completionPct = summary.totalLetters == 0
        ? 0
        : ((summary.lettersPractised / summary.totalLetters) * 100).round();

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 680;

            final kpiTiles = [
              _AnalyticsKpiTile(
                icon: Icons.workspace_premium_outlined,
                accent: const Color(0xFFE11D48),
                value: '${(avgAccuracy * 100).round()}%',
                label: l.t('Average Accuracy', 'متوسط الدقّة'),
              ),
              _AnalyticsKpiTile(
                icon: Icons.schedule_rounded,
                accent: const Color(0xFF6366F1),
                value: timeLabel,
                label: l.t('Total Time', 'إجمالي الوقت'),
              ),
              _AnalyticsKpiTile(
                icon: Icons.layers_outlined,
                accent: const Color(0xFF10B981),
                value: '${h.attempts.length}',
                label: l.t('Exercises Done', 'التمارين المنجزة'),
              ),
              _AnalyticsKpiTile(
                icon: Icons.trending_up_rounded,
                accent: KhattyColors.primary,
                value: '$completionPct%',
                label: l.t('Completion Rate', 'نسبة الإنجاز'),
              ),
            ];

            final activitiesCard = KhattyPastelCard(
              background: KhattyColors.surfaceCard,
              borderColor: KhattyColors.surfaceBorder,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFE4E6),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.pie_chart_outline_rounded,
                          color: Color(0xFFE11D48),
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.t('My Activities', 'الأنشطة'),
                              style: text.titleSmall?.copyWith(
                                color: KhattyColors.childInk,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              l.t(
                                'Practice breakdown by type',
                                'توزيع التمارين حسب النوع',
                              ),
                              style: text.bodySmall?.copyWith(
                                color: KhattyColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 130,
                    child: Center(
                      child: SizedBox(
                        width: 124,
                        height: 124,
                        child: CustomPaint(
                          painter: _ActivityPiePainter(
                            values: [
                              traceCount.toDouble(),
                              copyCount.toDouble(),
                              wordCount.toDouble(),
                              gameCount.toDouble(),
                            ],
                            colors: const [
                              Color(0xFF3B82F6),
                              Color(0xFF10B981),
                              Color(0xFFF59E0B),
                              Color(0xFFEC4899),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _ActivityLegendRow(
                    color: const Color(0xFF3B82F6),
                    label: l.t('Tracing', 'التتبّع'),
                    count: traceCount,
                    total: h.attempts.length,
                  ),
                  const SizedBox(height: 6),
                  _ActivityLegendRow(
                    color: const Color(0xFF10B981),
                    label: l.t('Letter Copy', 'نسخ الحروف'),
                    count: copyCount,
                    total: h.attempts.length,
                  ),
                  const SizedBox(height: 6),
                  _ActivityLegendRow(
                    color: const Color(0xFFF59E0B),
                    label: l.t('Words', 'الكلمات'),
                    count: wordCount,
                    total: h.attempts.length,
                  ),
                  const SizedBox(height: 6),
                  _ActivityLegendRow(
                    color: const Color(0xFFEC4899),
                    label: l.t('Motor Games', 'الألعاب الحركية'),
                    count: gameCount,
                    total: h.attempts.length,
                  ),
                ],
              ),
            );

            final radarCard = KhattyPastelCard(
              background: KhattyColors.surfaceCard,
              borderColor: KhattyColors.surfaceBorder,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: KhattyColors.primarySoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.radar_rounded,
                          color: KhattyColors.primary,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.t('Overall picture', 'الصورة العامة'),
                            style: text.titleSmall?.copyWith(
                              color: KhattyColors.childInk,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            l.t(
                              'Shape, size, baseline, strokes & habit',
                              'الشكل والحجم والسطر والخطوات والالتزام',
                            ),
                            style: text.bodySmall?.copyWith(
                              color: KhattyColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 220,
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
            );

            final practiceTimeCard = KhattyPastelCard(
              background: KhattyColors.surfaceCard,
              borderColor: KhattyColors.surfaceBorder,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFE4E6),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.bar_chart_rounded,
                          color: Color(0xFFE11D48),
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.t('Practice Time', 'وقت التمرين'),
                              style: text.titleSmall?.copyWith(
                                color: KhattyColors.childInk,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              l.t(
                                'Seconds spent on each activity',
                                'الوقت المستغرق في كل نشاط',
                              ),
                              style: text.bodySmall?.copyWith(
                                color: KhattyColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 195,
                    child: CustomPaint(
                      key: const Key('parent-practice-bar-chart'),
                      size: Size.infinite,
                      painter: _PracticeBarChartPainter(
                        labels: [
                          l.t('Tracing', 'تتبّع'),
                          l.t('Copy', 'نسخ'),
                          l.t('Words', 'كلمات'),
                          l.t('Games', 'ألعاب'),
                        ],
                        values: [traceSec, copySec, wordSec, gameSec],
                      ),
                    ),
                  ),
                ],
              ),
            );

            final trendCard = KhattyPastelCard(
              background: KhattyColors.surfaceCard,
              borderColor: KhattyColors.surfaceBorder,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: KhattyColors.pastelMint,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.show_chart_rounded,
                          color: KhattyColors.pastelMintStrong,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.t('Progress Journey', 'رحلة التقدّم'),
                              style: text.titleSmall?.copyWith(
                                color: KhattyColors.childInk,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              summary.trend.length >= 2
                                  ? l.t(
                                      'Average indicator across recent days',
                                      'متوسط المؤشر خلال الأيام الأخيرة',
                                    )
                                  : l.t(
                                      'Practise on 2+ days to see a trend',
                                      'تدرّب في يومين أو أكثر لمشاهدة المنحنى',
                                    ),
                              style: text.bodySmall?.copyWith(
                                color: KhattyColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 150,
                    child: summary.trend.length >= 2
                        ? CustomPaint(
                            key: const Key('parent-trend-chart'),
                            size: Size.infinite,
                            painter: _TrendChartPainter(points: summary.trend),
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
            );

            final achievementsCard = KhattyPastelCard(
              background: KhattyColors.surfaceCard,
              borderColor: KhattyColors.surfaceBorder,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: KhattyColors.starSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.emoji_events_outlined,
                          color: KhattyColors.amber,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        l.t('Milestones', 'الإنجازات'),
                        style: text.titleSmall?.copyWith(
                          color: KhattyColors.childInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _AchievementTile(
                    icon: Icons.star_rounded,
                    iconColor: KhattyColors.amber,
                    bg: const Color(0xFFFFF4D6),
                    title: l.t(
                      '${summary.totalStars} Stars Earned',
                      '${summary.totalStars} نجمة مكتسبة',
                    ),
                    subtitle: l.t(
                      '${summary.avgStars.toStringAsFixed(1)} avg stars per letter',
                      'متوسط ${summary.avgStars.toStringAsFixed(1)} نجوم للحرف',
                    ),
                  ),
                  const SizedBox(height: 8),
                  _AchievementTile(
                    icon: Icons.local_fire_department_rounded,
                    iconColor: const Color(0xFF0284C7),
                    bg: const Color(0xFFE0F2FE),
                    title: summary.streak > 0
                        ? l.t(
                            '${summary.streak}-Day Streak',
                            'سلسلة ${summary.streak} أيام',
                          )
                        : l.t('First Step', 'الخطوة الأولى'),
                    subtitle: summary.streak > 0
                        ? l.t(
                            'Keep the daily habit going!',
                            'حافظ على التمرين اليومي!',
                          )
                        : l.t('Try 5 minutes a day', 'جرّب ٥ دقائق يومياً'),
                  ),
                  const SizedBox(height: 8),
                  _AchievementTile(
                    icon: Icons.spellcheck_rounded,
                    iconColor: const Color(0xFF9333EA),
                    bg: const Color(0xFFF3E8FF),
                    title: l.t(
                      '${summary.wordsPractised} Words Practised',
                      '${summary.wordsPractised} كلمات متدرّب عليها',
                    ),
                    subtitle: l.t(
                      '${summary.lettersPractised} of ${summary.totalLetters} letters',
                      '${summary.lettersPractised} من ${summary.totalLetters} حرفاً',
                    ),
                  ),
                ],
              ),
            );

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    KhattyParentHeader(
                      title: l.t("${p.name}'s Results", 'نتائج ${p.name}'),
                      onSwitchToChild: onSwitchToChild,
                    ),
                    const SizedBox(height: 14),
                    // 4 KPI Tiles (4-across on wide, 2x2 on narrow)
                    if (isWide)
                      Row(
                        children: [
                          for (var i = 0; i < kpiTiles.length; i++) ...[
                            if (i > 0) const SizedBox(width: 12),
                            Expanded(child: kpiTiles[i]),
                          ],
                        ],
                      )
                    else
                      Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: kpiTiles[0]),
                              const SizedBox(width: 10),
                              Expanded(child: kpiTiles[1]),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(child: kpiTiles[2]),
                              const SizedBox(width: 10),
                              Expanded(child: kpiTiles[3]),
                            ],
                          ),
                        ],
                      ),
                    const SizedBox(height: 14),
                    // AI Motor Screening Card (offline)
                    AiScreeningCard(history: h),
                    const SizedBox(height: 14),
                    // Middle row: Practice Time Bar Chart + Activities Pie
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 6, child: practiceTimeCard),
                          const SizedBox(width: 14),
                          Expanded(flex: 5, child: activitiesCard),
                        ],
                      )
                    else ...[
                      practiceTimeCard,
                      const SizedBox(height: 14),
                      activitiesCard,
                    ],
                    const SizedBox(height: 14),
                    // Overall picture radar chart
                    radarCard,
                    const SizedBox(height: 14),
                    // Bottom row: Progress Journey + Milestones
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 6, child: trendCard),
                          const SizedBox(width: 14),
                          Expanded(flex: 5, child: achievementsCard),
                        ],
                      )
                    else ...[
                      trendCard,
                      const SizedBox(height: 14),
                      achievementsCard,
                    ],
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
                            onPressed: () =>
                                _showReportDialog(context, p, summary),
                            child: Text(l.t('Export', 'تصدير')),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AnalyticsKpiTile extends StatelessWidget {
  const _AnalyticsKpiTile({
    required this.icon,
    required this.accent,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color accent;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return KhattyPastelCard(
      background: KhattyColors.surfaceCard,
      borderColor: KhattyColors.surfaceBorder,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 22),
          const SizedBox(height: 12),
          Text(
            value,
            style: text.headlineSmall?.copyWith(
              color: accent,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.bodySmall?.copyWith(color: KhattyColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _ActivityLegendRow extends StatelessWidget {
  const _ActivityLegendRow({
    required this.color,
    required this.label,
    required this.count,
    required this.total,
  });

  final Color color;
  final String label;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final pct = total == 0 ? 0.0 : (count / total) * 100.0;
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: text.bodySmall?.copyWith(color: KhattyColors.childInk),
          ),
        ),
        Text(
          '${pct.toStringAsFixed(1)}%',
          style: text.bodySmall?.copyWith(
            color: KhattyColors.childInk,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _ActivityPiePainter extends CustomPainter {
  const _ActivityPiePainter({required this.values, required this.colors});

  final List<double> values;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold<double>(0.0, (a, b) => a + b);
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    if (total <= 0) {
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = KhattyColors.surfaceApp,
      );
      return;
    }

    var start = -math.pi / 2;
    final border = Paint()
      ..color = KhattyColors.surfaceCard
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var i = 0; i < values.length; i++) {
      if (values[i] <= 0) continue;
      final sweep = (values[i] / total) * 2 * math.pi;
      canvas.drawArc(
        rect,
        start,
        sweep,
        true,
        Paint()..color = colors[i % colors.length],
      );
      canvas.drawArc(rect, start, sweep, true, border);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _ActivityPiePainter old) =>
      old.values != values || old.colors != colors;
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({
    required this.icon,
    required this.iconColor,
    required this.bg,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final Color bg;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: text.labelLarge?.copyWith(
                    color: KhattyColors.childInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subtitle,
                  style: text.bodySmall?.copyWith(
                    color: KhattyColors.textMuted,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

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

    for (var i = 0; i < n; i++) {
      canvas.drawLine(Offset(cx, cy), pointAt(i, radius), gridPaint);
    }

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

class _PracticeBarChartPainter extends CustomPainter {
  const _PracticeBarChartPainter({required this.labels, required this.values});

  final List<String> labels;
  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 34.0;
    const bottomPad = 26.0;
    const topPad = 12.0;
    final chartW = size.width - leftPad - 8;
    final chartH = size.height - bottomPad - topPad;
    final maxVal = values.fold<double>(0.0, math.max);
    final ceilVal = maxVal <= 0 ? 60.0 : (maxVal * 1.15);

    final gridPaint = Paint()
      ..color = KhattyColors.surfaceBorder
      ..strokeWidth = 1;

    for (var step = 0; step <= 3; step++) {
      final frac = step / 3;
      final y = topPad + chartH * (1 - frac);
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(leftPad + chartW, y),
        gridPaint,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: '${(ceilVal * frac).round()}s',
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

    final n = values.length;
    final slotW = chartW / n;
    final barW = math.min(36.0, slotW * 0.52);
    final barPaint = Paint()..color = const Color(0xFF10B981);

    for (var i = 0; i < n; i++) {
      final cx = leftPad + slotW * (i + 0.5);
      final h = (values[i] / ceilVal).clamp(0.0, 1.0) * chartH;
      if (h > 1) {
        final rect = RRect.fromRectAndCorners(
          Rect.fromLTWH(cx - barW / 2, topPad + chartH - h, barW, h),
          topLeft: const Radius.circular(6),
          topRight: const Radius.circular(6),
        );
        canvas.drawRRect(rect, barPaint);
      }

      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: const TextStyle(
            fontFamily: KhattyTheme.fontFamily,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: KhattyColors.textMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cx - tp.width / 2, topPad + chartH + 8));
    }
  }

  @override
  bool shouldRepaint(_PracticeBarChartPainter old) => old.values != values;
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
