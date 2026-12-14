import 'package:material_ui/material_ui.dart';

import '../../core/i18n/l10n.dart';
import '../../core/models/profile.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_components.dart';
import '../../core/widgets/khatty_mascot.dart';
import '../profiles/profile_avatar.dart';

/// Parent-to-child hand-over screen matching Figma `S-04_HandOver`:
/// warm illustration of Qalloum + writing pad + child's avatar, plus 3 calm
/// tips before handing the device to the child.
class HandOverPage extends StatelessWidget {
  const HandOverPage({
    super.key,
    required this.profile,
    required this.onStart,
    this.onBack,
  });

  final Profile profile;
  final VoidCallback onStart;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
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
                            l.t('Ready to play?', 'جاهزون للّعب؟'),
                            style: text.headlineSmall?.copyWith(
                              color: KhattyColors.childInk,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l.t(
                              'Hand the device to ${profile.name} and sit nearby.',
                              'سلّم الجهاز إلى ${profile.name} واجلس بالقرب منه.',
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
                  background: KhattyColors.pastelPeach,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 22,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const QalloumMascot(
                        pose: QalloumPose.celebrate,
                        height: 88,
                      ),
                      const SizedBox(width: 14),
                      Container(
                        width: 78,
                        height: 60,
                        decoration: BoxDecoration(
                          color: KhattyColors.surfaceCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: KhattyColors.surfaceBorder,
                            width: 1.5,
                          ),
                        ),
                        child: const Icon(
                          Icons.gesture_rounded,
                          color: KhattyColors.primary,
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 14),
                      ProfileAvatar(
                        avatar: profile.avatar,
                        size: 68,
                        showRing: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                KhattyPastelCard(
                  background: KhattyColors.surfaceCard,
                  borderColor: KhattyColors.surfaceBorder,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      _TipRow(
                        color: KhattyColors.success,
                        bg: KhattyColors.successSoft,
                        text: l.t(
                          'Sit beside ${profile.name} without intervening',
                          'اجلس بجانب ${profile.name} بهدوء دون تدخّل',
                        ),
                      ),
                      const SizedBox(height: 12),
                      _TipRow(
                        color: KhattyColors.primary,
                        bg: KhattyColors.primarySoft,
                        text: l.t(
                          'Let them guide the pen or finger on their own',
                          'دعه يوجّه القلم أو إصبعه بنفسه',
                        ),
                      ),
                      const SizedBox(height: 12),
                      _TipRow(
                        color: KhattyColors.pastelLavenderStrong,
                        bg: KhattyColors.pastelLavender,
                        text: l.t(
                          'Keep distractions nearby to a minimum',
                          'اجعل المكان هادئاً وبعيداً عن المشتّتات',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                FilledButton(
                  key: const Key('handover-start'),
                  onPressed: onStart,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                  child: Text(l.t("Ready, let's start!", 'جاهز، لنبدأ!')),
                ),
                if (onBack != null) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    key: const Key('handover-back'),
                    onPressed: onBack,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: Text(l.back),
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

class _TipRow extends StatelessWidget {
  const _TipRow({required this.color, required this.bg, required this.text});

  final Color color;
  final Color bg;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          child: Icon(Icons.check_rounded, color: color, size: 17),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: KhattyColors.childInk,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
