import 'package:material_ui/material_ui.dart';

import '../../core/i18n/l10n.dart';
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
///   protected by an adults-only Parent Gate.
/// - **Parent Mode**: 2 tabs — Results (`P-01` with 5-axis radar chart) and
///   Settings, with a yellow "Child Mode" pill to switch back.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  var _parentMode = false;
  var _childTab = 0;
  var _parentTab = 0;

  Future<void> _toParent() async {
    final passed = await showParentGate(context);
    if (!passed || !mounted) return;
    setState(() => _parentMode = true);
  }

  void _toChild() => setState(() => _parentMode = false);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final childItems = [
      KhattyNavItem(
        label: l.navGames,
        icon: Icons.sports_esports_outlined,
        selectedIcon: Icons.sports_esports_rounded,
      ),
      KhattyNavItem(
        label: l.navMyStars,
        icon: Icons.emoji_events_outlined,
        selectedIcon: Icons.emoji_events_rounded,
      ),
      KhattyNavItem(
        label: l.navMyProfile,
        icon: Icons.person_outline,
        selectedIcon: Icons.person,
      ),
    ];

    final parentItems = [
      KhattyNavItem(
        label: l.navResults,
        icon: Icons.bar_chart_outlined,
        selectedIcon: Icons.bar_chart_rounded,
      ),
      KhattyNavItem(
        label: l.navSettings,
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings_rounded,
      ),
    ];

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
          items: parentItems,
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
        items: childItems,
        selectedIndex: _childTab,
        onSelect: (i) => setState(() => _childTab = i),
      ),
    );
  }
}
