import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/app_info.dart';

import '../../core/models/history.dart';
import '../../core/models/profile.dart';
import '../../core/state/app_data.dart';
import '../../core/theme/khatty_theme.dart';
import '../../core/widgets/khatty_chrome.dart';
import '../../core/widgets/khatty_components.dart';
import '../assessment/assessment_page.dart';
import '../assessment/assessment_scorer.dart';
import '../dev/dev_tools_page.dart';
import '../onboarding/consent_page.dart';
import '../onboarding/onboarding_flow_page.dart';
import '../profiles/profile_avatar.dart';
import '../profiles/profile_form_page.dart';
import '../progress/progress_page.dart';

/// The "Me" / Parent Settings tab: who is practising, the writing check, and
/// settings.
class SettingsPage extends ConsumerWidget {
  const SettingsPage({
    super.key,
    this.onSwitchToChild,
    this.showDevTools = kDebugMode,
  });

  final VoidCallback? onSwitchToChild;

  /// Exposes [DevToolsPage]. Defaults to [kDebugMode] so release builds
  /// never ship developer shortcuts to end users.
  final bool showDevTools;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider).value;
    final p = data?.current;
    if (data == null || p == null) {
      return const SizedBox.shrink(); // switching away
    }
    final h = data.history;
    void push(Widget page) =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => page));

    return Scaffold(
      appBar: onSwitchToChild == null ? AppBar(title: const Text('Me')) : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                if (onSwitchToChild != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: KhattyParentHeader(
                      title: 'Settings',
                      onSwitchToChild: onSwitchToChild!,
                    ),
                  ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      KhattyPastelCard(
                        background: KhattyColors.amberSoft,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        child: ListTile(
                          leading: ProfileAvatar(avatar: p.avatar, size: 52),
                          title: Text(
                            p.name,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(color: KhattyColors.childInk),
                          ),
                          subtitle: Text(
                            '${p.mode == ProfileMode.kid ? 'Child' : 'Adult'} · '
                            '${p.hand == Hand.left ? 'Left' : 'Right'}-handed'
                            '${p.researchCode != null ? ' · Code ${p.researchCode}' : ''}',
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      KhattyPastelCard(
                        background: KhattyColors.surfaceCard,
                        borderColor: KhattyColors.surfaceBorder,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          children: [
                            ListTile(
                              leading: const Icon(Icons.edit_outlined),
                              title: const Text('Edit profile'),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => push(ProfileFormPage(profile: p)),
                            ),
                            const Divider(height: 1),
                            SwitchListTile(
                              key: const Key('me-read-aloud'),
                              secondary: const Icon(
                                Icons.record_voice_over_outlined,
                              ),
                              title: const Text('Read instructions aloud'),
                              value: p.readAloud,
                              onChanged: (v) => ref
                                  .read(appDataProvider.notifier)
                                  .updateProfile(p.copyWith(readAloud: v)),
                            ),
                            const Divider(height: 1),
                            SwitchListTile(
                              key: const Key('me-sounds'),
                              secondary: const Icon(Icons.music_note_outlined),
                              title: const Text('Sounds'),
                              value: p.sounds,
                              onChanged: (v) => ref
                                  .read(appDataProvider.notifier)
                                  .updateProfile(p.copyWith(sounds: v)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      KhattyPastelCard(
                        background: KhattyColors.childSky,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 6,
                        ),
                        child: ListTile(
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(
                              color: KhattyColors.surfaceCard,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.assignment_outlined,
                              color: KhattyColors.primary,
                            ),
                          ),
                          title: const Text('Writing check'),
                          subtitle: Text(
                            h.checks.isEmpty
                                ? 'About 5 minutes, not done yet'
                                : 'Last done ${formatWhen(h.checks.last.at)}',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => push(
                            AssessmentPage(
                              participant: p.researchCode,
                              onSaved: (result, file) {
                                final scored = const AssessmentScorer().score(
                                  result,
                                );
                                ref
                                    .read(appDataProvider.notifier)
                                    .addCheck(
                                      CheckRecord(
                                        tasks: result.tasks.length,
                                        skipped: result.tasks
                                            .where((t) => t.skipped)
                                            .length,
                                        file: file?.path,
                                        overallScore: scored.overall,
                                        taskScores: scored.taskScores,
                                      ),
                                    );
                              },
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      KhattyPastelCard(
                        background: KhattyColors.surfaceCard,
                        borderColor: KhattyColors.surfaceBorder,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          children: [
                            ListTile(
                              leading: const Icon(
                                Icons.switch_account_outlined,
                              ),
                              title: const Text('Switch person'),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () {
                                Navigator.of(context)
                                    .popUntil((r) => r.isFirst);
                                ref.read(appDataProvider.notifier).select(null);
                              },
                            ),
                            const Divider(height: 1),
                            ListTile(
                              leading: const Icon(Icons.person_add_alt),
                              title: const Text('Add someone'),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => push(const OnboardingFlowPage()),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      KhattyPastelCard(
                        background: KhattyColors.surfaceCard,
                        borderColor: KhattyColors.surfaceBorder,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          children: [
                            if (showDevTools) ...[
                              ListTile(
                                leading: const Icon(Icons.build_outlined),
                                title: const Text('Developer tools'),
                                subtitle: const Text(
                                  'Canvas test, letter gallery, exports',
                                ),
                                trailing: const Icon(
                                  Icons.chevron_right_rounded,
                                ),
                                onTap: () => push(const DevToolsPage()),
                              ),
                              const Divider(height: 1),
                            ],
                            ListTile(
                              leading: const Icon(Icons.privacy_tip_outlined),
                              title: const Text('Privacy & data'),
                              subtitle: const Text(
                                'Data handling and reset practice history',
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => push(
                                ConsentPage(
                                  showAppBar: true,
                                  footerActions: OutlinedButton.icon(
                                    key: const Key('reset-history-button'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: KhattyColors.riskHigh,
                                      side: const BorderSide(
                                        color: KhattyColors.riskHigh,
                                      ),
                                      minimumSize: const Size.fromHeight(52),
                                    ),
                                    icon: const Icon(
                                      Icons.delete_sweep_outlined,
                                    ),
                                    label: Text(
                                      "Reset ${p.name}'s practice history",
                                    ),
                                    onPressed: () async {
                                      final ok = await showDialog<bool>(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: Text(
                                            "Reset ${p.name}'s history?",
                                          ),
                                          content: const Text(
                                            'This clears all stars, challenges, '
                                            'and checks for this profile on this '
                                            'device. Exported files are kept.',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx, false),
                                              child: const Text('Cancel'),
                                            ),
                                            FilledButton(
                                              style: FilledButton.styleFrom(
                                                backgroundColor:
                                                    KhattyColors.riskHigh,
                                              ),
                                              onPressed: () =>
                                                  Navigator.pop(ctx, true),
                                              child: const Text('Reset'),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (ok != true || !context.mounted) {
                                        return;
                                      }
                                      await ref
                                          .read(appDataProvider.notifier)
                                          .clearCurrentHistory();
                                      if (!context.mounted) return;
                                      Navigator.of(context).pop();
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                "${p.name}'s history was reset",
                                              ),
                                            ),
                                          );
                                    },
                                  ),
                                ),
                              ),
                            ),
                            const Divider(height: 1),
                            ListTile(
                              leading: const Icon(Icons.info_outline),
                              title: const Text('About'),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => showAboutDialog(
                                context: context,
                                applicationName: AppInfo.displayName,
                                applicationVersion: AppInfo.version,
                                children: const [
                                  Text(AppInfo.description),
                                  SizedBox(height: 12),
                                  Text(AppInfo.privacySummary),
                                ],
                              ),
                            ),
                          ],
                        ),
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
