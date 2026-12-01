import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// A frosted-glass panel: blurs whatever is behind it, adds a light
/// translucent fill and a thin bright border. Tappable if [onTap] is given.
///
/// Used for cards, chips, rows: anything that "floats" on the background.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.radius = AppRadius.lg,
    this.onTap,
    this.borderColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap; // `?` = optional, can be null

  /// Highlight border (e.g. amber for "due soon"). Default: faint white.
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);

    // 1. ClipRRect: cut everything to the rounded shape.
    return ClipRRect(
      borderRadius: borderRadius,
      // 2. BackdropFilter: blur what is drawn *behind* this widget.
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        // 3. Material: the translucent fill + border, and a surface
        //    for the InkWell tap ripple to draw on.
        child: Material(
          color: AppColors.glass,
          shape: RoundedRectangleBorder(
            borderRadius: borderRadius,
            side: BorderSide(color: borderColor ?? AppColors.glassBorder),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}
