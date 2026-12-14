import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/app_info.dart';
import '../../core/models/profile.dart';
import 'handwriting_summary.dart';

/// Generates a clean, printable Khatty handwriting progress PDF suitable for
/// parents, teachers, and occupational therapists. Supports both English (LTR)
/// and Arabic (RTL with embedded Cairo TTF fonts).
Future<Uint8List> buildParentReportPdf(
  Profile profile,
  HandwritingSummary summary, {
  DateTime? generatedAt,
}) async {
  final isAr = profile.language.isArabic;
  String t(String en, String ar) => isAr ? ar : en;

  pw.ThemeData? pdfTheme;
  try {
    final regular = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Cairo-Regular.ttf'),
    );
    final bold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/Cairo-Bold.ttf'),
    );
    pdfTheme = pw.ThemeData.withFont(base: regular, bold: bold);
  } catch (_) {
    // Pure-Dart unit tests without Flutter asset bindings fall back to default.
  }

  final doc = pw.Document(
    title: t(
      "${profile.name}'s Handwriting Progress Report",
      'تقرير تقدّم الخط - ${profile.name}',
    ),
    author: t(AppInfo.displayName, 'خطي'),
    theme: pdfTheme,
  );
  final when = (generatedAt ?? DateTime.now()).toLocal();
  final dateLabel =
      '${when.year}-${when.month.toString().padLeft(2, '0')}-${when.day.toString().padLeft(2, '0')}';

  const brandBlue = PdfColor.fromInt(0xFF2F73DA);
  const navy = PdfColor.fromInt(0xFF1F3A5F);
  const muted = PdfColor.fromInt(0xFF5A6B7D);
  const softBg = PdfColor.fromInt(0xFFF5F7FA);
  const amberBg = PdfColor.fromInt(0xFFFCEBCF);
  const amberInk = PdfColor.fromInt(0xFF9A5A0A);

  String pct(double v) => '${(v * 100).round()}%';

  pw.Widget metricBar(String label, double value) {
    final filled = (value.clamp(0.0, 1.0) * 100).round();
    final remaining = 100 - filled;
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 150,
            child: pw.Text(
              label,
              style: const pw.TextStyle(fontSize: 11, color: navy),
            ),
          ),
          pw.Expanded(
            child: pw.Container(
              height: 9,
              decoration: pw.BoxDecoration(
                color: softBg,
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Row(
                children: [
                  if (filled > 0)
                    pw.Expanded(
                      flex: filled,
                      child: pw.Container(
                        decoration: pw.BoxDecoration(
                          color: brandBlue,
                          borderRadius: pw.BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  if (remaining > 0) pw.Spacer(flex: remaining),
                ],
              ),
            ),
          ),
          pw.SizedBox(width: 10),
          pw.SizedBox(
            width: 38,
            child: pw.Text(
              pct(value),
              textAlign: pw.TextAlign.right,
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
                color: navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      textDirection: isAr ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    t(AppInfo.displayName.replaceAll('·', '-'), 'خطي'),
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                      color: brandBlue,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    t('Handwriting Progress Report', 'تقرير تقدّم الخط'),
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                      color: navy,
                    ),
                  ),
                ],
              ),
              pw.Text(
                t('Date: $dateLabel', 'التاريخ: $dateLabel'),
                style: const pw.TextStyle(fontSize: 10, color: muted),
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: softBg,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      profile.researchCode != null
                          ? '${profile.name} (${t('Code', 'الرمز')} ${profile.researchCode})'
                          : profile.name,
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                        color: navy,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      profile.hand == Hand.left
                          ? t('Left-handed', 'الكتابة باليسار')
                          : t('Right-handed', 'الكتابة باليمين'),
                      style: const pw.TextStyle(fontSize: 11, color: muted),
                    ),
                  ],
                ),
                pw.Text(
                  summary.onTrack
                      ? t('Status: On track', 'الحالة: على المسار الصحيح')
                      : t('Status: Building', 'الحالة: قيد التطوّر'),
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                    color: brandBlue,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            t('Practice Overview', 'ملخص التمرين'),
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
              color: navy,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: navy,
            ),
            cellStyle: const pw.TextStyle(fontSize: 10, color: navy),
            headerDecoration: const pw.BoxDecoration(color: softBg),
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 7,
            ),
            headers: [t('Metric', 'المؤشر'), t('Value', 'القيمة')],
            data: [
              [
                t('Letters copied', 'الحروف المنسوخة'),
                '${summary.lettersPractised} / ${summary.totalLetters}',
              ],
              [
                t('Words practised', 'الكلمات المتدرّب عليها'),
                '${summary.wordsPractised} / ${summary.totalWords}',
              ],
              [
                t('Total letter stars', 'مجموع النجوم'),
                '${summary.totalStars}',
              ],
              [
                t('Average letter stars', 'متوسط نجوم الحروف'),
                summary.lettersPractised == 0
                    ? t('N/A', 'غير متوفر')
                    : '${summary.avgStars.toStringAsFixed(1)} / 3.0',
              ],
              [
                t('Active streak', 'الأيام المتواصلة'),
                t(
                  '${summary.streak} ${summary.streak == 1 ? 'day' : 'days'}',
                  '${summary.streak} أيام',
                ),
              ],
            ],
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            t('Handwriting Skill Indicators', 'مؤشرات مهارات الخط'),
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
              color: navy,
            ),
          ),
          pw.SizedBox(height: 10),
          if (!summary.hasData)
            pw.Text(
              t(
                'No scored practice sessions recorded yet.',
                'لا توجد جلسات تمرين مسجلة بعد.',
              ),
              style: const pw.TextStyle(fontSize: 11, color: muted),
            )
          else ...[
            metricBar(t('Shape clarity', 'وضوح الشكل'), summary.shape),
            metricBar(t('Letter size control', 'التحكم بالحجم'), summary.size),
            metricBar(
              t('Baseline alignment', 'الالتزام بالسطر'),
              summary.baseline,
            ),
            metricBar(
              t('Stroke order & direction', 'ترتيب واتجاه الخطوات'),
              summary.strokes,
            ),
            metricBar(
              t('Practice consistency', 'الانتظام في التمرين'),
              summary.consistency,
            ),
          ],
          if (summary.trend.length >= 2) ...[
            pw.SizedBox(height: 18),
            pw.Text(
              t('Recent Session Trend', 'تطوّر الجلسات الأخيرة'),
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: navy,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: navy,
              ),
              cellStyle: const pw.TextStyle(fontSize: 10, color: navy),
              headerDecoration: const pw.BoxDecoration(color: softBg),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 5,
              ),
              headers: [for (final p in summary.trend) p.shortLabel],
              data: [
                [for (final p in summary.trend) pct(p.score)],
              ],
            ),
          ],
          pw.Spacer(),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: amberBg,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Text(
              t(
                'Disclaimer: These metrics are educational practice indicators '
                    'and do not constitute a medical diagnosis.',
                'تنويه: هذه المؤشرات تعليمية لدعم التمرين ولا تُعد تشخيصاً طبياً.',
              ),
              style: const pw.TextStyle(fontSize: 9.5, color: amberInk),
            ),
          ),
        ],
      ),
    ),
  );

  return doc.save();
}
