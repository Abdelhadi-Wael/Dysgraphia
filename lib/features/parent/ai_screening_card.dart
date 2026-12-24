import 'package:material_ui/material_ui.dart';

import '../../core/i18n/l10n.dart';
import '../../core/models/history.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_components.dart';
import 'ai_screening_client.dart';

/// Auto-computed, ScribbleSense-inspired Handwriting Screening card on Parent
/// Results: shows Risk Indicator, 4 skill bars, motor metrics, and a tailored
/// "Recommended Next Step" — 100% offline, no button click required.
class AiScreeningCard extends StatelessWidget {
  const AiScreeningCard({
    super.key,
    required this.history,
    this.client = const AiScreeningClient(),
  });

  final History history;
  final AiScreeningClient client;

  (String, String) _nextStepFor(String? weakest) {
    switch (weakest) {
      case 'formation':
        return (
          'Focus on letter shapes — try 5 minutes of guided Tracing before copying.',
          'ركّز على شكل الحروف — جرّب ٥ دقائق من التتبّع الموجّه قبل النسخ.',
        );
      case 'size':
        return (
          'Work on even letter sizes — practise slow Letter Copy using the midline guide.',
          'اعمل على تناسق حجم الحروف — تدرّب على نسخ الحروف باستخدام خط المنتصف.',
        );
      case 'baseline':
        return (
          'Focus on baseline alignment — encourage sitting each letter right on the bottom line.',
          'ركّز على الثبات على السطر — شجّع الطفل على وضع كل حرف فوق السطر مباشرة.',
        );
      case 'movement':
        return (
          'Practise stroke order & direction — watch the stroke animation together before tracing.',
          'تدرّب على ترتيب واتجاه الجرات — شاهدا حركة الحرف معاً قبل البدء بالتتبّع.',
        );
      case 'fluency':
        return (
          'Build smooth hand control — warm up with River Bridge or Star Constellation games.',
          'طوّر سلاسة حركة اليد — ابدأ بالإحماء عبر ألعاب جسر النهر أو كوكبة النجوم.',
        );
      default:
        return (
          'Great motor control across all areas — ready to build fluency with short Words!',
          'تحكّم حركي رائع في جميع المجالات — جاهز الآن للتدرّب على الكلمات القصيرة!',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final text = Theme.of(context).textTheme;
    final res = client.analyzeSync(history);

    if (res == null) {
      return KhattyPastelCard(
        background: KhattyColors.surfaceCard,
        borderColor: KhattyColors.surfaceBorder,
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: KhattyColors.pastelLavender,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.fact_check_outlined,
                color: KhattyColors.pastelLavenderStrong,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.t('Handwriting Screening', 'فحص مهارات الخط'),
                    style: text.titleSmall?.copyWith(
                      color: KhattyColors.childInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l.t(
                      'Complete at least ${AiScreeningClient.minAttempts} letter or word exercises to unlock your screening report.',
                      'أكمل ${AiScreeningClient.minAttempts} تمارين حروف أو كلمات على الأقل لظهور تقرير الفحص.',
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
      );
    }

    final (badgeBg, badgeFg, badgeLabel) = switch (res.riskLevel) {
      'high' => (
        const Color(0xFFFFEBEE),
        const Color(0xFFC62828),
        l.t('Needs support', 'يحتاج دعماً'),
      ),
      'moderate' => (
        KhattyColors.riskModerateSoft,
        KhattyColors.riskModerate,
        l.t('Watch & practice', 'يحتاج متابعة'),
      ),
      _ => (
        KhattyColors.riskMildSoft,
        KhattyColors.riskMild,
        l.t('On track', 'ممتاز'),
      ),
    };

    final nextStep = _nextStepFor(res.weakestDomain);

    return KhattyPastelCard(
      background: KhattyColors.surfaceCard,
      borderColor: KhattyColors.surfaceBorder,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: KhattyColors.pastelLavender,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.fact_check_outlined,
                  color: KhattyColors.pastelLavenderStrong,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.t('Handwriting Screening', 'فحص مهارات الخط'),
                      style: text.titleSmall?.copyWith(
                        color: KhattyColors.childInk,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      l.t(
                        'Formation, spacing & motor fluency overview',
                        'نظرة شاملة على الشكل والتناسق وسلاسة الحركة',
                      ),
                      style: text.bodySmall?.copyWith(
                        color: KhattyColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              KhattyPillBadge(
                label: badgeLabel,
                background: badgeBg,
                foreground: badgeFg,
              ),
            ],
          ),
          const SizedBox(height: 14),
          // 4 mini KPI tiles
          Row(
            children: [
              Expanded(
                child: _MiniKpi(
                  label: l.t('Risk Indicator', 'مؤشر الصعوبة'),
                  value: '${(res.riskScore * 100).round()}%',
                  color: badgeFg,
                  bg: badgeBg,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniKpi(
                  label: l.t('Smoothness', 'السلاسة'),
                  value: '${(res.smoothness * 100).round()}%',
                  color: KhattyColors.pastelLavenderStrong,
                  bg: KhattyColors.pastelLavender,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniKpi(
                  label: l.t('Speed', 'السرعة'),
                  value: '${res.meanVelocity.toStringAsFixed(1)} u/s',
                  color: KhattyColors.primary,
                  bg: KhattyColors.primarySoft,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniKpi(
                  label: l.t('Mid-stops', 'توقفات'),
                  value: '${res.midStrokeStops}',
                  color: KhattyColors.riskModerate,
                  bg: KhattyColors.riskModerateSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // 4 Domain Skill Bars
          _SkillBar(
            label: l.t('Letter Formation', 'تشكيل الحروف'),
            value: res.formation,
          ),
          const SizedBox(height: 8),
          _SkillBar(
            label: l.t('Size Consistency', 'تناسق الحجم'),
            value: res.size,
          ),
          const SizedBox(height: 8),
          _SkillBar(
            label: l.t('Baseline Alignment', 'الثبات على السطر'),
            value: res.baseline,
          ),
          const SizedBox(height: 8),
          _SkillBar(
            label: l.t('Motor Fluency', 'سلاسة الحركة'),
            value: res.smoothness,
          ),
          const SizedBox(height: 14),
          // Recommended Next Step banner (ScribbleSense-inspired)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: res.weakestDomain == null
                  ? KhattyColors.pastelMint
                  : KhattyColors.pastelSky,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  res.weakestDomain == null
                      ? Icons.check_circle_rounded
                      : Icons.lightbulb_outline_rounded,
                  size: 18,
                  color: res.weakestDomain == null
                      ? KhattyColors.pastelMintStrong
                      : KhattyColors.pastelSkyStrong,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.t('Recommended next step', 'الخطوة التالية المقترحة'),
                        style: text.labelMedium?.copyWith(
                          color: KhattyColors.childInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l.t(nextStep.$1, nextStep.$2),
                        style: text.bodySmall?.copyWith(
                          color: KhattyColors.childInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            l.t(
              'Screening indicator only — not a medical diagnosis.',
              'مؤشر فحص مبدئي فقط — ليس تشخيصاً طبياً.',
            ),
            style: text.bodySmall?.copyWith(
              color: KhattyColors.textMuted,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

class _SkillBar extends StatelessWidget {
  const _SkillBar({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final pct = (value.clamp(0.0, 1.0) * 100).round();
    final color = value >= 0.75
        ? const Color(0xFF10B981)
        : value >= 0.55
        ? KhattyColors.amber
        : const Color(0xFFE11D48);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: text.bodySmall?.copyWith(
                  color: KhattyColors.childInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '$pct%',
              style: text.bodySmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: value.clamp(0.0, 1.0),
            minHeight: 7,
            backgroundColor: KhattyColors.surfaceApp,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _MiniKpi extends StatelessWidget {
  const _MiniKpi({
    required this.label,
    required this.value,
    required this.color,
    required this.bg,
  });

  final String label;
  final String value;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: bg.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: text.titleMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.bodySmall?.copyWith(
              color: KhattyColors.textMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
