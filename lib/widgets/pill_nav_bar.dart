import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// One tab in the [PillNavBar].
class PillNavItem {
  const PillNavItem({required this.icon, required this.label});

  /// A thin outline icon (the same one selected or not).
  final IconData icon;
  final String label;
}

/// The bottom bar: a dark glass capsule with the tabs and, in the same
/// row, a [trailing] widget (the SOS button).
///
/// The selected tab is a white pill with icon + name; the others are
/// just outline icons. Every tab has a tooltip with its name (long-press,
/// screen readers, tests).
class PillNavBar extends StatelessWidget {
  const PillNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onSelected,
    this.trailing,
  });

  final List<PillNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelected; // a function that takes an int
  final Widget? trailing;

  /// Height of the capsule (and of the SOS circle next to it).
  static const double height = 56;

  @override
  Widget build(BuildContext context) {
    const shape = BorderRadius.all(Radius.circular(AppRadius.pill));
    final extra = trailing;

    // SafeArea keeps it above the phone's gesture bar.
    // `minimum` adds the gap around it, so it "floats".
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: shape,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  height: height,
                  padding: const EdgeInsets.all(AppSpacing.xs + 2),
                  decoration: BoxDecoration(
                    color: AppColors.surface.withValues(alpha: 0.85),
                    borderRadius: shape,
                    border: Border.all(color: AppColors.glassBorder),
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < items.length; i++)
                        // The selected tab gets more room for its name
                        // (flex 3 vs 1, like flex-grow in CSS).
                        Expanded(
                          flex: i == currentIndex ? 3 : 1,
                          child: _NavButton(
                            item: items[i],
                            selected: i == currentIndex,
                            onTap: () => onSelected(i),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (extra != null) ...[const SizedBox(width: AppSpacing.sm), extra],
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final PillNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    // Tooltip: the tab's name on long-press (and for screen readers).
    return Tooltip(
      message: item.label,
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          // AnimatedContainer: the white pill fades in/out when you switch.
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: double.infinity,
            decoration: BoxDecoration(
              color: selected ? AppColors.pill : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Side space only inside the white pill: icon-only tabs are
                // narrow on small phones (≈36 px). Not animated padding:
                // half-way frames would overflow.
                if (selected) const SizedBox(width: AppSpacing.sm),
                Icon(
                  item.icon,
                  size: 20,
                  color: selected ? AppColors.onPill : colors.onSurfaceVariant,
                ),
                if (selected) ...[
                  const SizedBox(width: AppSpacing.xs),
                  // Flexible + FittedBox: "Concierge" shrinks a little on
                  // narrow phones instead of overflowing.
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        item.label,
                        maxLines: 1,
                        style: textTheme.labelLarge?.copyWith(
                          color: AppColors.onPill,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
