import 'package:material_ui/material_ui.dart';

import '../../features/profiles/profile_avatar.dart';
import '../i18n/l10n.dart';
import '../theme/khatty_theme.dart';

/// A single destination in [KhattyBottomBar].
class KhattyNavItem {
  const KhattyNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Custom bottom navigation bar matching the Khatty Figma `Child Bottom Navbar`
/// and `Parent Bottom Navbar`: white top-28 rounded shell, soft upward shadow,
/// and full-slot `#E6EFFD` rounded-16 active pill.
class KhattyBottomBar extends StatelessWidget {
  const KhattyBottomBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<KhattyNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 82,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        color: KhattyColors.surfaceCard,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(KhattyRadii.childCard),
        ),
        boxShadow: [
          BoxShadow(
            color: KhattyColors.navShadow,
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: _NavSlot(
                item: items[i],
                selected: i == selectedIndex,
                onTap: () => onSelect(i),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NavSlot extends StatelessWidget {
  const _NavSlot({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final KhattyNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? KhattyColors.primaryDark : KhattyColors.textMuted;
    return Material(
      color: selected ? KhattyColors.primarySoft : Colors.transparent,
      borderRadius: BorderRadius.circular(KhattyRadii.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(KhattyRadii.card),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? item.selectedIcon : item.icon,
              size: 26,
              color: color,
            ),
            const SizedBox(height: 2),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: KhattyTheme.fontFamily,
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Top header for Child Mode screens (matches Figma S-13 / S-19):
/// illustrated animal avatar + greeting + floating "Parent Mode" pill.
class KhattyChildHeader extends StatelessWidget {
  const KhattyChildHeader({
    super.key,
    required this.name,
    required this.avatar,
    required this.onSwitchToParent,
    this.titleOverride,
  });

  final String name;
  final int avatar;
  final VoidCallback onSwitchToParent;
  final String? titleOverride;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    return Row(
      children: [
        if (titleOverride == null) ...[
          ProfileAvatar(avatar: avatar, size: 52, showRing: true),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              l.hiName(name),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.titleLarge?.copyWith(
                color: KhattyColors.childInk,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ] else
          Expanded(
            child: Text(
              titleOverride!,
              style: text.headlineSmall?.copyWith(
                color: KhattyColors.childInk,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        const SizedBox(width: 12),
        _ModePill(
          key: const Key('switch-to-parent'),
          label: l.t('Parent Mode', 'وضع ولي الأمر'),
          background: KhattyColors.surfaceCard,
          borderColor: KhattyColors.surfaceBorder,
          onTap: onSwitchToParent,
        ),
      ],
    );
  }
}

/// Top header for Parent Mode screens (matches Figma P-01):
/// bold page title + bright yellow "Child Mode" pill.
class KhattyParentHeader extends StatelessWidget {
  const KhattyParentHeader({
    super.key,
    required this.title,
    required this.onSwitchToChild,
  });

  final String title;
  final VoidCallback onSwitchToChild;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final l = context.l10n;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.headlineSmall?.copyWith(
              color: KhattyColors.childInk,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 12),
        _ModePill(
          key: const Key('switch-to-child'),
          label: l.childModePill,
          background: KhattyColors.star,
          onTap: onSwitchToChild,
        ),
      ],
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    super.key,
    required this.label,
    required this.background,
    required this.onTap,
    this.borderColor,
  });

  final String label;
  final Color background;
  final Color? borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1.5)
            : null,
        boxShadow: const [
          BoxShadow(
            color: KhattyColors.navShadow,
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: KhattyTheme.fontFamily,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: KhattyColors.parentNavy,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
