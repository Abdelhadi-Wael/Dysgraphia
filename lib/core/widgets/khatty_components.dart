import 'package:material_ui/material_ui.dart';

import '../theme/khatty_theme.dart';
import 'khatty_mascot.dart';

/// A row of 3 stars styled after the Khatty Design System's Star Row component.
class KhattyStarRow extends StatelessWidget {
  const KhattyStarRow({
    super.key,
    required this.stars,
    this.size = 24,
    this.spacing = 4,
  });

  final int stars;
  final double size;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) SizedBox(width: spacing),
          Icon(
            i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
            size: size,
            color: i < stars ? KhattyColors.star : KhattyColors.surfaceBorder,
          ),
        ],
      ],
    );
  }
}

/// Crisp pill badge used on Khatty child cards and headers.
class KhattyPillBadge extends StatelessWidget {
  const KhattyPillBadge({
    super.key,
    required this.label,
    this.textKey,
    this.background = KhattyColors.surfaceCard,
    this.foreground = KhattyColors.primaryDark,
    this.icon,
  });

  final String label;
  final Key? textKey;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: foreground),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              key: textKey,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: KhattyTheme.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Warm peach mascot banner matching the Khatty Child Mode hero card.
class KhattyHeroBanner extends StatelessWidget {
  const KhattyHeroBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.pose = QalloumPose.wave,
    this.mascotHeight = 84,
    this.footer,
    this.background = KhattyColors.amberSoft,
  });

  final String title;
  final String subtitle;
  final QalloumPose pose;
  final double mascotHeight;
  final Widget? footer;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(KhattyRadii.childCard),
        boxShadow: const [
          BoxShadow(
            color: KhattyColors.cardShadow,
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              QalloumMascot(pose: pose, height: mascotHeight),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: text.titleLarge?.copyWith(
                        color: KhattyColors.childInk,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: text.bodyMedium?.copyWith(
                        color: KhattyColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (footer != null) ...[const SizedBox(height: 14), footer!],
        ],
      ),
    );
  }
}

/// Soft pastel card with rounded-28 corners and gentle elevation, matching
/// the Khatty Child Mode activity cards.
class KhattyPastelCard extends StatelessWidget {
  const KhattyPastelCard({
    super.key,
    required this.child,
    this.background = KhattyColors.surfaceCard,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.borderColor,
  });

  final Widget child;
  final Color background;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(KhattyRadii.childCard);
    return Container(
      decoration: BoxDecoration(
        color: background,
        borderRadius: radius,
        border: borderColor != null ? Border.all(color: borderColor!) : null,
        boxShadow: const [
          BoxShadow(
            color: KhattyColors.cardShadow,
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}
