import 'package:material_ui/material_ui.dart';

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
    return Scaffold(
      appBar: showAppBar ? AppBar(title: const Text('Privacy & data')) : null,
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
                            'Before we begin',
                            style: text.headlineSmall?.copyWith(
                              color: KhattyColors.childInk,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'We only keep what is needed on this device, and '
                            'you can delete it anytime.',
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
                const KhattyPastelCard(
                  background: KhattyColors.surfaceCard,
                  borderColor: KhattyColors.surfaceBorder,
                  padding: EdgeInsets.all(18),
                  child: Column(
                    children: [
                      _ConsentRow(
                        icon: Icons.edit_outlined,
                        iconBg: KhattyColors.successSoft,
                        iconColor: KhattyColors.success,
                        title: 'What we store',
                        body:
                            'Pen or finger strokes, timing, and practice '
                            'progress for each profile.',
                      ),
                      Divider(height: 24),
                      _ConsentRow(
                        icon: Icons.insights_outlined,
                        iconBg: KhattyColors.primarySoft,
                        iconColor: KhattyColors.primary,
                        title: 'Why we store it',
                        body:
                            'To calculate handwriting indicators, stars, and '
                            'helpful tips over time.',
                      ),
                      Divider(height: 24),
                      _ConsentRow(
                        icon: Icons.shield_outlined,
                        iconBg: KhattyColors.pastelLavender,
                        iconColor: KhattyColors.pastelLavenderStrong,
                        title: 'Who can see it',
                        body:
                            'Only people using this device, unless a parent '
                            'chooses to export a summary report.',
                      ),
                      Divider(height: 24),
                      _ConsentRow(
                        icon: Icons.delete_outline_rounded,
                        iconBg: KhattyColors.riskHighSoft,
                        iconColor: KhattyColors.riskHigh,
                        title: 'How to delete it',
                        body:
                            'Clear practice history or delete a profile '
                            'anytime from Parent Settings.',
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
                          'Khatty is a handwriting practice and early '
                          'indicator helper — not a medical diagnosis.',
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
                    child: const Text('Agree & continue'),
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
                    child: const Text('Back'),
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
