import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/i18n/l10n.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_chrome.dart';
import '../../core/widgets/khatty_components.dart';
import 'profile_avatar.dart';

/// Child Mode "My Profile" tab matching Figma `S-21_ChildProfile_Mobile`:
/// lavender hero card with large character avatar, 4-character picker card,
/// and clean toggles card for sound effects & Qalloum's voice.
class ChildProfilePage extends ConsumerWidget {
  const ChildProfilePage({super.key, required this.onSwitchToParent});

  final VoidCallback onSwitchToParent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider).value;
    final p = data?.current;
    if (p == null) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    final l = context.l10n;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                KhattyChildHeader(
                  name: p.name,
                  avatar: p.avatar,
                  titleOverride: l.navMyProfile,
                  onSwitchToParent: onSwitchToParent,
                ),
                const SizedBox(height: 16),
                KhattyPastelCard(
                  background: KhattyColors.pastelLavender,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 28,
                  ),
                  child: Column(
                    children: [
                      ProfileAvatar(
                        avatar: p.avatar,
                        size: 106,
                        selected: true,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        p.name,
                        style: text.headlineLarge?.copyWith(
                          color: KhattyColors.childInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l.t('Khatty Champion', 'بطل خطي'),
                        style: text.bodyLarge?.copyWith(
                          color: KhattyColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                KhattyPastelCard(
                  background: KhattyColors.surfaceCard,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.t('Change your character', 'اختر شخصيتك المفضّلة'),
                        style: text.titleMedium?.copyWith(
                          color: KhattyColors.childInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (final idx in const [1, 0, 2, 3])
                            InkWell(
                              key: Key('child-avatar-$idx'),
                              customBorder: const CircleBorder(),
                              onTap: () => ref
                                  .read(appDataProvider.notifier)
                                  .updateProfile(p.copyWith(avatar: idx)),
                              child: ProfileAvatar(
                                avatar: idx,
                                size: 64,
                                selected: (p.avatar % 4) == idx,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                KhattyPastelCard(
                  background: KhattyColors.surfaceCard,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        key: const Key('child-sounds'),
                        title: Text(
                          l.t('Sound effects', 'المؤثرات الصوتية'),
                          style: text.titleMedium?.copyWith(
                            color: KhattyColors.childInk,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        value: p.sounds,
                        onChanged: (v) => ref
                            .read(appDataProvider.notifier)
                            .updateProfile(p.copyWith(sounds: v)),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      SwitchListTile(
                        key: const Key('child-read-aloud'),
                        title: Text(
                          l.t("Qalloum's voice", 'صوت قلّوم'),
                          style: text.titleMedium?.copyWith(
                            color: KhattyColors.childInk,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        value: p.readAloud,
                        onChanged: (v) => ref
                            .read(appDataProvider.notifier)
                            .updateProfile(p.copyWith(readAloud: v)),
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
