import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'motion.dart';

/// A frosted-glass panel: blurs whatever is behind it, adds a faint fill
/// (a touch brighter at the top, like light falling on glass) and a
/// hairline edge. Continuous ("squircle") corners.
///
/// Tappable if [onTap] is given: it sinks slightly while pressed.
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

  /// Highlight edge (e.g. amber for "due soon"). Default: hairline white.
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final edge = borderColor;
    final shape = AppShapes.continuous(
      radius,
      side: BorderSide(
        color: edge ?? AppColors.glassBorder,
        width: edge == null ? 0.6 : 1,
      ),
    );

    // 1. ClipRSuperellipse: cut everything to the continuous shape.
    final panel = ClipRSuperellipse(
      borderRadius: BorderRadius.circular(radius),
      // 2. BackdropFilter: blur what is drawn *behind* this widget.
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        // 3. The fill + hairline edge.
        child: DecoratedBox(
          decoration: ShapeDecoration(
            shape: shape,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.glass.withValues(alpha: 0.09),
                AppColors.glass.withValues(alpha: 0.04),
              ],
            ),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );

    return Pressable(onTap: onTap, child: panel);
  }
}
