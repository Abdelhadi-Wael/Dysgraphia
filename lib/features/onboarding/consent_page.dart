import 'package:material_ui/material_ui.dart';

import '../../core/i18n/l10n.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_components.dart';
import '../../core/widgets/khatty_mascot.dart';

/// Privacy & non-diagnostic consent screen matching Figma `S-02_Consent`.
///
/// Shown during first-run onboarding and also reusable from Parent Settings
/// ("Privacy & data") so parents can review data handling or reset history.
class ConsentPage extends StatelessWidget {
  const ConsentPage({
    super.key,
    this.onAgree,
    this.onBack,
    this.footerActions,
    this.showAppBar = false,
  });

  final VoidCallback? onAgree;
  final VoidCallback? onBack;
  final Widget? footerActions;
  final bool showAppBar;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    return Scaffold(
      appBar: showAppBar
          ? AppBar(title: Text(l.t('Privacy & data', 'الخصوصية والبيانات')))
          : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                Row(
                  children: [
                    const QalloumMascot(pose: QalloumPose.wave, height: 74),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.t('Before we begin', 'قبل أن نبدأ'),
                            style: text.headlineSmall?.copyWith(
                              color: KhattyColors.childInk,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l.t(
                              'We only keep what is needed on this device, and '
                                  'you can delete it anytime.',
                              'نحتفظ فقط بما يلزم على هذا الجهاز، ويمكنك حذفه في أي وقت.',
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
                const SizedBox(height: 18),
                KhattyPastelCard(
                  background: KhattyColors.surfaceCard,
                  borderColor: KhattyColors.surfaceBorder,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      _ConsentRow(
                        icon: Icons.edit_outlined,
                        iconBg: KhattyColors.successSoft,
                        iconColor: KhattyColors.success,
                        title: l.t('What we store', 'ماذا نحفظ'),
                        body: l.t(
                          'Pen or finger strokes, timing, and practice '
                              'progress for each profile.',
                          'حركات القلم أو الإصبع والتوقيت وتقدّم التمرين لكل ملف.',
                        ),
                      ),
                      const Divider(height: 24),
                      _ConsentRow(
                        icon: Icons.insights_outlined,
                        iconBg: KhattyColors.primarySoft,
                        iconColor: KhattyColors.primary,
                        title: l.t('Why we store it', 'لماذا نحفظها'),
                        body: l.t(
                          'To calculate handwriting indicators, stars, and '
                              'helpful tips over time.',
                          'لحساب مؤشرات الخط والنجوم والنصائح المفيدة مع الوقت.',
                        ),
                      ),
                      const Divider(height: 24),
                      _ConsentRow(
                        icon: Icons.shield_outlined,
                        iconBg: KhattyColors.pastelLavender,
                        iconColor: KhattyColors.pastelLavenderStrong,
                        title: l.t('Who can see it', 'من يمكنه رؤيتها'),
                        body: l.t(
                          'Only people using this device, unless a parent '
                              'chooses to export a summary report.',
                          'فقط من يستخدم هذا الجهاز، إلا إذا اختار ولي الأمر تصدير تقرير.',
                        ),
                      ),
                      const Divider(height: 24),
                      _ConsentRow(
                        icon: Icons.delete_outline_rounded,
                        iconBg: KhattyColors.riskHighSoft,
                        iconColor: KhattyColors.riskHigh,
                        title: l.t('How to delete it', 'كيف تحذفها'),
                        body: l.t(
                          'Clear practice history or delete a profile '
                              'anytime from Parent Settings.',
                          'امسح سجل التمرين أو احذف أي ملف في أي وقت من إعدادات ولي الأمر.',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: KhattyColors.riskModerateSoft,
                    borderRadius: BorderRadius.circular(KhattyRadii.card),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        color: KhattyColors.riskModerate,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l.t(
                            'Khatty is a handwriting practice and early '
                                'indicator helper — not a medical diagnosis.',
                            'خطي أداة مساعدة للتدريب ومؤشرات الخط المبكرة — وليس تشخيصاً طبياً.',
                          ),
                          style: text.bodyMedium?.copyWith(
                            color: KhattyColors.childInk,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (onAgree != null) ...[
                  const SizedBox(height: 20),
                  FilledButton(
                    key: const Key('consent-agree'),
                    onPressed: onAgree,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                    ),
                    child: Text(l.t('Agree & continue', 'موافق، متابعة')),
                  ),
                ],
                if (onBack != null) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    key: const Key('consent-back'),
                    onPressed: onBack,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: Text(l.back),
                  ),
                ],
                if (footerActions != null) ...[
                  const SizedBox(height: 16),
                  footerActions!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ConsentRow extends StatelessWidget {
  const _ConsentRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
          child: Icon(icon, color: iconColor, size: 20),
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
              const SizedBox(height: 2),
              Text(
                body,
                style: text.bodySmall?.copyWith(
                  color: KhattyColors.textMuted,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
