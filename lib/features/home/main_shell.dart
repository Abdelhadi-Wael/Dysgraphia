import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/profile.dart';
import '../../core/state/app_data.dart';
import '../../core/widgets/khatty_chrome.dart';
import '../../core/widgets/parent_gate.dart';
import '../parent/parent_results_page.dart';
import '../profiles/child_profile_page.dart';
import '../progress/rewards_page.dart';
import '../settings/settings_page.dart';
import 'games_hub_page.dart';

/// The app's main screen once a profile is chosen, matching the Khatty Figma
/// dual-mode architecture:
/// - **Child Mode** (default): 3 tabs — Games (`S-13`), My Stars (`S-19`),
///   and My Profile (`S-21`), with a floating "Parent Mode" switch pill
///   protected by an adults-only Parent Gate for child profiles.
/// - **Parent Mode**: 2 tabs — Results (`P-01` with 5-axis radar chart) and
///   Settings, with a yellow "Child Mode" pill to switch back.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  var _parentMode = false;
  var _childTab = 0;
  var _parentTab = 0;

  Future<void> _toParent() async {
    final profile = ref.read(appDataProvider).value?.current;
    if (profile?.mode == ProfileMode.kid) {
      final passed = await showParentGate(context);
      if (!passed || !mounted) return;
    }
    setState(() => _parentMode = true);
  }

  void _toChild() => setState(() => _parentMode = false);

  static const _childItems = [
    KhattyNavItem(
      label: 'Games',
      icon: Icons.sports_esports_outlined,
      selectedIcon: Icons.sports_esports_rounded,
    ),
    KhattyNavItem(
      label: 'My Stars',
      icon: Icons.emoji_events_outlined,
      selectedIcon: Icons.emoji_events_rounded,
    ),
    KhattyNavItem(
      label: 'My Profile',
      icon: Icons.person_outline,
      selectedIcon: Icons.person,
    ),
  ];

  static const _parentItems = [
    KhattyNavItem(
      label: 'Results',
      icon: Icons.bar_chart_outlined,
      selectedIcon: Icons.bar_chart_rounded,
    ),
    KhattyNavItem(
      label: 'Settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    if (_parentMode) {
      return Scaffold(
        body: IndexedStack(
          index: _parentTab,
          children: [
            ParentResultsPage(onSwitchToChild: _toChild),
            SettingsPage(onSwitchToChild: _toChild),
          ],
        ),
        bottomNavigationBar: KhattyBottomBar(
          items: _parentItems,
          selectedIndex: _parentTab,
          onSelect: (i) => setState(() => _parentTab = i),
        ),
      );
    }

    return Scaffold(
      body: IndexedStack(
        index: _childTab,
        children: [
          GamesHubPage(onSwitchToParent: _toParent),
          RewardsPage(
            onSwitchToParent: _toParent,
            onGoToGames: () => setState(() => _childTab = 0),
          ),
          ChildProfilePage(onSwitchToParent: _toParent),
        ],
      ),
      bottomNavigationBar: KhattyBottomBar(
        items: _childItems,
        selectedIndex: _childTab,
        onSelect: (i) => setState(() => _childTab = i),
      ),
    );
  }
}
