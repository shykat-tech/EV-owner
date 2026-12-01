import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// One tab in the [PillNavBar]: an outline icon, and a filled one for
/// when it's selected (like iOS tab bars).
class PillNavItem {
  const PillNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;

  /// Not shown on screen; used for the tooltip and screen readers.
  final String label;
}

/// The bottom bar: a solid dark capsule with equal slots. A white circle
/// sits behind the selected tab and SLIDES to the tab you tap; the
/// selected icon turns filled and dark. Other icons are thin outlines.
///
/// [trailing] (the SOS button) sits in the same row, same height.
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
  static const double height = 64;

  /// Inner padding of the capsule, and the white circle's size.
  static const double _inset = 6;
  static const double _circle = height - _inset * 2;

  /// Width of the compact (centred) capsule: one 76 px slot per tab.
  double get _compactWidth => items.length * 76.0 + _inset * 2;

  /// The slide: long and gently decelerating, so it glides.
  static const _slide = Duration(milliseconds: 420);
  static const Curve _slideCurve = Curves.easeOutQuint;

  @override
  Widget build(BuildContext context) {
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
      // RepaintBoundary: the bar paints on its own layer, so page
      // animations behind it don't make it repaint (and vice versa).
      child: RepaintBoundary(
        child: Row(
          // Without a trailing button the capsule hugs its tabs, centred.
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _maybeExpanded(
              expand: extra != null,
              child: Container(
                width: extra != null ? null : _compactWidth,
                height: height,
                padding: const EdgeInsets.all(_inset),
                // Solid fill (no blur): crisp, cheap to draw, and the same
                // colour on every phone.
                decoration: const ShapeDecoration(
                  color: AppColors.navBar,
                  shape: StadiumBorder(),
                  shadows: [
                    BoxShadow(
                      color: AppColors.shadow,
                      blurRadius: 24,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                // LayoutBuilder: gives the capsule's width, so we can place
                // the circles. The first and last circles sit exactly
                // `_inset` from the ends (the same gap as top and bottom),
                // and the rest are spread evenly between them.
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final step = items.length < 2
                        ? 0.0
                        : (constraints.maxWidth - _circle) / (items.length - 1);
                    return Stack(
                      // Fill the capsule, and never clip the circle.
                      fit: StackFit.expand,
                      clipBehavior: Clip.none,
                      children: [
                        // The white circle, gliding to the selected slot.
                        AnimatedPositioned(
                          duration: _slide,
                          curve: _slideCurve,
                          left: step * currentIndex,
                          top: 0,
                          width: _circle,
                          height: _circle,
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppColors.pill,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        // Each icon centred on its circle position. The tap
                        // area is the full step wide, so gaps aren't dead.
                        for (var i = 0; i < items.length; i++)
                          Positioned(
                            left: step * i - (step - _circle) / 2,
                            width: step,
                            top: 0,
                            height: _circle,
                            child: _NavButton(
                              item: items[i],
                              selected: i == currentIndex,
                              onTap: () => onSelected(i),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
            if (extra != null) ...[const SizedBox(width: AppSpacing.sm), extra],
          ],
        ),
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
    // Tooltip: the tab's name on long-press (and for screen readers).
    return Tooltip(
      message: item.label,
      child: Semantics(
        selected: selected,
        button: true,
        label: item.label,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Center(
            // AnimatedSwitcher: outline ↔ filled icon cross-fade while the
            // circle slides in underneath.
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: Icon(
                selected ? item.selectedIcon : item.icon,
                key: ValueKey(selected),
                size: 24,
                color: selected ? AppColors.onPill : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Expanded when [expand], otherwise the child as it is.
Widget _maybeExpanded({required bool expand, required Widget child}) =>
    expand ? Expanded(child: child) : child;
