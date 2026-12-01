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
                  // LayoutBuilder: gives us the capsule's width, so we can
                  // compute each tab's width (selected = 3 parts, others 1).
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final part = constraints.maxWidth / (items.length + 2);
                      return Row(
                        children: [
                          for (var i = 0; i < items.length; i++)
                            _NavButton(
                              item: items[i],
                              selected: i == currentIndex,
                              width: i == currentIndex ? part * 3 : part,
                              selectedWidth: part * 3,
                              onTap: () => onSelected(i),
                            ),
                        ],
                      );
                    },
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
    required this.width,
    required this.selectedWidth,
    required this.onTap,
  });

  final PillNavItem item;
  final bool selected;
  final double width;

  /// The full width of a selected tab (the content is laid out for it).
  final double selectedWidth;
  final VoidCallback onTap;

  static const _duration = Duration(milliseconds: 320);
  static const _curve = Curves.easeOutCubic;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final iconColor = selected ? AppColors.onPill : colors.onSurfaceVariant;

    // Tooltip: the tab's name on long-press (and for screen readers).
    return Tooltip(
      message: item.label,
      child: Semantics(
        selected: selected,
        button: true,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          // AnimatedContainer animates width AND colour together: the new
          // tab grows into a white pill while the old one shrinks back.
          child: AnimatedContainer(
            duration: _duration,
            curve: _curve,
            width: width,
            height: double.infinity,
            decoration: BoxDecoration(
              color: selected ? AppColors.pill : AppColors.pill.withAlpha(0),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            // The content is always laid out at full pill width
            // (OverflowBox) and clipped to the animating width (ClipRect),
            // so the name is *revealed* as the pill grows, never squashed.
            child: ClipRect(
              child: OverflowBox(
                minWidth: 0,
                maxWidth: selected ? selectedWidth : width,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // TweenAnimationBuilder: the icon colour fades too.
                    TweenAnimationBuilder<Color?>(
                      tween: ColorTween(end: iconColor),
                      duration: _duration,
                      builder: (context, color, _) =>
                          Icon(item.icon, size: 20, color: color),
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
        ),
      ),
    );
  }
}
