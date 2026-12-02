import 'dart:ui' show ImageFilter, TileMode;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// A capsule of frosted glass (tab bar, Plan button): the page behind it
/// shows through, blurred and a little richer in colour, under a dark tint
/// that's lit from the top, with a thin bright rim.
///
/// Put several inside one [BackdropGroup] and they share one capture of
/// the background (the blur is the expensive part).
class GlassCapsule extends StatelessWidget {
  const GlassCapsule({
    super.key,
    required this.child,
    this.width,
    this.height = 64,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final double? width;
  final double height;
  final EdgeInsetsGeometry padding;

  /// How soft the blur is: higher = milkier glass.
  static const double blurSigma = 24;

  /// 1 = colours as they are; 1.4 = 40% more saturated, so what's behind
  /// glows through instead of turning muddy grey.
  static const double saturation = 1.4;

  /// A colour matrix that changes saturation: each output colour is a mix
  /// of red, green and blue (the standard luminance weights).
  static List<double> _saturate(double s) {
    const r = 0.2126, g = 0.7152, b = 0.0722;
    final i = 1 - s;
    return [
      r * i + s, g * i, b * i, 0, 0, //
      r * i, g * i + s, b * i, 0, 0, //
      r * i, g * i, b * i + s, 0, 0, //
      0, 0, 0, 1, 0, //
    ];
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(height / 2); // a true capsule

    return SizedBox(
      width: width,
      height: height,
      // ClipRRect: the blur only shows inside the capsule.
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter.grouped(
          // compose: first blur (inner), then saturate (outer).
          filter: ImageFilter.compose(
            outer: ColorFilter.matrix(_saturate(saturation)),
            inner: ImageFilter.blur(
              sigmaX: blurSigma,
              sigmaY: blurSigma,
              tileMode: TileMode.mirror,
            ),
          ),
          // Three layers: a dark tint, a white gradient over it (a
          // BoxDecoration with a gradient ignores its colour, so the tint
          // is its own box), and the rim drawn on top of the content.
          child: ColoredBox(
            color: AppColors.barGlassTint,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                // Light from above: brighter at the top edge.
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.barGlassTop, AppColors.barGlassBottom],
                ),
              ),
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: AppColors.barGlassEdge, width: 0.6),
                ),
                child: Padding(padding: padding, child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
