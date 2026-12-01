import 'package:material_ui/material_ui.dart';

import '../theme/app_accent.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'car_image.dart';
import '../theme/app_icons.dart';

/// The owner's car on a "photo studio" backdrop, lit in the accent colour,
/// with a soft floor shadow.
///
/// [imagePath]: a transparent car image from assets/cars/.
/// If null, shows a car icon instead.
/// [overlay] is drawn at the top (e.g. greeting + buttons).
/// [bottomOverlap] is how much of the bottom gets covered by something
/// else (e.g. the Home sheet), so the car is centred in the visible part.
class CarHero extends StatelessWidget {
  const CarHero({
    super.key,
    required this.height,
    this.imagePath,
    this.colour,
    this.colourName,
    this.overlay,
    this.bottomOverlap = 0,
  });

  final double height;
  final String? imagePath;

  /// The owner's car colour: the picture is shown in it (a real photo in
  /// that colour if there is one, otherwise recoloured). Null = as is.
  final Color? colour;
  final String? colourName;
  final Widget? overlay;
  final double bottomOverlap;

  /// How much of the screen width the car takes.
  static const double _carWidthFactor = 0.75;

  @override
  Widget build(BuildContext context) {
    final accent = AppAccent.of(context);

    // The studio light: neutral grey mixed with 35% of the accent,
    // so a blue car sits in a soft blue glow.
    final glow = Color.lerp(AppColors.studioLight, accent.base, 0.35)!;

    return SizedBox(
      height: height,
      // Stack = layers on top of each other (like position: absolute).
      child: Stack(
        children: [
          // Layer 1: studio light, brightest just behind the car.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, 0.1),
                  radius: 0.95,
                  colors: [glow, AppColors.surface, AppColors.background],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
            ),
          ),
          // Layer 2: top overlay, then the car centred in the space left
          // between the overlay and the covered bottom part.
          Column(
            children: [
              if (overlay != null) SafeArea(bottom: false, child: overlay!),
              Expanded(
                child: Center(
                  child: FractionallySizedBox(
                    widthFactor: _carWidthFactor,
                    child: _CarWithShadow(
                      imagePath: imagePath,
                      colour: colour,
                      colourName: colourName,
                      iconColor: accent.base,
                    ),
                  ),
                ),
              ),
              SizedBox(height: bottomOverlap),
            ],
          ),
        ],
      ),
    );
  }
}

/// The car image with a soft oval shadow under its wheels.
class _CarWithShadow extends StatelessWidget {
  const _CarWithShadow({
    required this.imagePath,
    required this.colour,
    required this.colourName,
    required this.iconColor,
  });

  final String? imagePath;
  final Color? colour;
  final String? colourName;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    // Stack sizes itself to the car; the shadow sits at the bottom, behind it.
    return Stack(
      alignment: Alignment.bottomCenter,
      clipBehavior: Clip.none, // let the blurred shadow spread outside
      children: [
        FractionallySizedBox(
          widthFactor: 0.9,
          child: Container(
            height: AppSpacing.sm,
            decoration: const BoxDecoration(
              color: AppColors.shadow,
              borderRadius: BorderRadius.all(Radius.elliptical(200, 20)),
              boxShadow: [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 24,
                  spreadRadius: 6,
                ),
              ],
            ),
          ),
        ),
        if (imagePath != null && colour != null)
          CarImage(
            imagePath: imagePath,
            colour: colour!,
            colourName: colourName ?? '',
          )
        else if (imagePath != null)
          // BoxFit.contain: as big as fits, never cropped.
          Image.asset(imagePath!, fit: BoxFit.contain)
        else
          Icon(AppIcons.car, size: 120, color: iconColor),
      ],
    );
  }
}
