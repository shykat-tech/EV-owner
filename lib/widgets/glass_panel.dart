import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'motion.dart';

/// A glass panel: a faint white fill and continuous ("squircle") corners,
/// no border. With [blur], it also frosts what's behind it.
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
    this.blur = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap; // `?` = optional, can be null

  /// Highlight edge (e.g. white for "due soon"). Default: no edge.
  final Color? borderColor;

  /// Frost what's behind (only worth it over pictures or video, e.g. the
  /// onboarding card). Over a plain black page it adds nothing but costs
  /// a lot to draw, especially while screens animate.
  final bool blur;

  @override
  Widget build(BuildContext context) {
    final edge = borderColor;
    // No border: cards are separated by their fill and spacing alone.
    // Only an explicit highlight (e.g. "due soon") draws an edge.
    final shape = AppShapes.continuous(
      radius,
      side: edge == null ? BorderSide.none : BorderSide(color: edge),
    );

    final fill = DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        // A touch brighter at the top, like light falling on glass.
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
    );

    final panel = blur
        // ClipRSuperellipse + BackdropFilter: blur only what's behind
        // this shape.
        ? ClipRSuperellipse(
            borderRadius: BorderRadius.circular(radius),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: fill,
            ),
          )
        : fill;

    return Pressable(onTap: onTap, child: panel);
  }
}
