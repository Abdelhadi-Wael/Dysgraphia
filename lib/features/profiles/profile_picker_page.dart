import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/profile.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_components.dart';
import '../../core/widgets/khatty_mascot.dart';
import '../onboarding/onboarding_flow_page.dart';
import 'profile_avatar.dart';

/// "Who's practising?" Shown when there is more than one profile.
class ProfilePickerPage extends ConsumerWidget {
  const ProfilePickerPage({super.key, required this.profiles});

  final List<Profile> profiles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const QalloumMascot(pose: QalloumPose.wave, height: 96),
              const SizedBox(height: 12),
              Text(
                "Who's practising?",
                style: text.headlineMedium?.copyWith(
                  color: KhattyColors.childInk,
                ),
              ),
              const SizedBox(height: 28),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                alignment: WrapAlignment.center,
                children: [
                  for (final p in profiles)
                    _Tile(
                      key: Key('pick-${p.id}'),
                      onTap: () =>
                          ref.read(appDataProvider.notifier).select(p.id),
                      child: Column(
                        children: [
                          ProfileAvatar(avatar: p.avatar, size: 72),
                          const SizedBox(height: 12),
                          Text(p.name, style: text.titleMedium),
                          const SizedBox(height: 4),
                          KhattyPillBadge(
                            label: p.mode == ProfileMode.kid
                                ? 'Child'
                                : 'Adult',
                            background: p.mode == ProfileMode.kid
                                ? KhattyColors.primarySoft
                                : KhattyColors.surfaceApp,
                            foreground: p.mode == ProfileMode.kid
                                ? KhattyColors.primaryDark
                                : KhattyColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  _Tile(
                    key: const Key('add-profile'),
                    background: KhattyColors.primarySoft,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const OnboardingFlowPage(),
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: const BoxDecoration(
                            color: KhattyColors.surfaceCard,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            size: 36,
                            color: KhattyColors.primary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Add someone',
                          style: text.titleMedium?.copyWith(
                            color: KhattyColors.primaryDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const SizedBox(height: 26),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.onTap,
    required this.child,
    this.background = KhattyColors.surfaceCard,
  });

  final VoidCallback onTap;
  final Widget child;
  final Color background;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 168,
    child: KhattyPastelCard(
      background: background,
      borderColor: background == KhattyColors.surfaceCard
          ? KhattyColors.surfaceBorder
          : null,
      onTap: onTap,
      padding: const EdgeInsets.all(20),
      child: child,
    ),
  );
}
