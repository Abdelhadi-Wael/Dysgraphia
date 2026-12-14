import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/i18n/l10n.dart';
import '../../core/models/profile.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_components.dart';
import '../../core/widgets/khatty_mascot.dart';
import '../../core/widgets/parent_gate.dart';
import '../onboarding/onboarding_flow_page.dart';
import 'profile_avatar.dart';
import 'profile_form_page.dart';

/// "Who's practising?" Shown when there is more than one profile.
class ProfilePickerPage extends ConsumerStatefulWidget {
  const ProfilePickerPage({super.key, required this.profiles});

  final List<Profile> profiles;

  @override
  ConsumerState<ProfilePickerPage> createState() => _ProfilePickerPageState();
}

class _ProfilePickerPageState extends ConsumerState<ProfilePickerPage> {
  var _managing = false;

  Future<void> _enterManageMode() async {
    final passed = await showParentGate(context);
    if (!passed || !mounted) return;
    setState(() => _managing = true);
  }

  Future<void> _confirmDelete(Profile profile) async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.t('Delete ${profile.name}?', 'حذف ${profile.name}؟')),
        content: Text(
          l.t(
            'This removes the profile and all of its practice history from '
                'this device. Exported files are kept. This cannot be undone.',
            'سيؤدي هذا إلى حذف الملف وسجل التمرين بالكامل من هذا الجهاز. تبقى الملفات المصدّرة محفوظة ولا يمكن التراجع.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: KhattyColors.riskHigh,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await ref.read(appDataProvider.notifier).deleteProfile(profile.id);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            const PositionedDirectional(
              top: 12,
              end: 16,
              child: LanguageToggleButton(),
            ),
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 56, 24, 24),
                child: Column(
                  children: [
                    const QalloumMascot(pose: QalloumPose.wave, height: 96),
                    const SizedBox(height: 12),
                    Text(
                      _managing
                          ? l.t('Manage profiles', 'إدارة الملفات')
                          : l.t("Who's practising?", 'من سيتدرّب الآن؟'),
                      style: text.headlineMedium?.copyWith(
                        color: KhattyColors.childInk,
                      ),
                    ),
                    if (_managing) ...[
                      const SizedBox(height: 6),
                      Text(
                        l.t(
                          'Tap a profile to edit, or tap the trash icon to remove it.',
                          'اضغط على ملف لتعديله، أو اضغط على أيقونة الحذف لإزالته.',
                        ),
                        textAlign: TextAlign.center,
                        style: text.bodyMedium?.copyWith(
                          color: KhattyColors.textMuted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      alignment: WrapAlignment.center,
                      children: [
                        for (final p in widget.profiles)
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              _Tile(
                                key: Key('pick-${p.id}'),
                                onTap: () {
                                  if (_managing) {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            ProfileFormPage(profile: p),
                                      ),
                                    );
                                  } else {
                                    ref
                                        .read(appDataProvider.notifier)
                                        .select(p.id);
                                  }
                                },
                                child: Column(
                                  children: [
                                    ProfileAvatar(avatar: p.avatar, size: 72),
                                    const SizedBox(height: 12),
                                    Text(
                                      p.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: text.titleMedium,
                                    ),
                                  ],
                                ),
                              ),
                              if (_managing)
                                PositionedDirectional(
                                  top: 6,
                                  end: 6,
                                  child: Material(
                                    color: KhattyColors.riskHighSoft,
                                    shape: const CircleBorder(),
                                    child: IconButton(
                                      key: Key('delete-profile-${p.id}'),
                                      tooltip: l.t(
                                        'Delete ${p.name}',
                                        'حذف ${p.name}',
                                      ),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: KhattyColors.riskHigh,
                                        size: 20,
                                      ),
                                      onPressed: () => _confirmDelete(p),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        if (!_managing)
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
                                  l.t('Add someone', 'إضافة متعلم'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.titleMedium?.copyWith(
                                    color: KhattyColors.primaryDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    if (_managing)
                      FilledButton.icon(
                        key: const Key('picker-manage-done'),
                        onPressed: () => setState(() => _managing = false),
                        icon: const Icon(Icons.check_rounded),
                        label: Text(l.done),
                      )
                    else
                      TextButton.icon(
                        key: const Key('picker-manage-profiles'),
                        onPressed: _enterManageMode,
                        icon: const Icon(
                          Icons.manage_accounts_outlined,
                          size: 20,
                        ),
                        label: Text(l.t('Manage profiles', 'إدارة الملفات')),
                      ),
                  ],
                ),
              ),
            ),
          ],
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
