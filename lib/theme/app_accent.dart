import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// The app's accent colours, made from ONE colour: the owner's car colour.
///
/// A blue car gives a blue app, a red car a red app. [base] is used for
/// highlights (selected tab, icons); [light] → [base] → [dark] for gradients
/// (member card, studio glow).
///
/// It is a ThemeExtension: our own extra section inside ThemeData.
/// Read it anywhere with `AppAccent.of(context)`.
@immutable
class AppAccent extends ThemeExtension<AppAccent> {
  const AppAccent({
    required this.base,
    required this.light,
    required this.dark,
    required this.onAccent,
  });

  /// Builds the palette from the car colour.
  ///
  /// Car colours can be very dark (black) or very light (white), which
  /// would be unreadable on our graphite background. So we keep the hue
  /// (blue stays blue) but clamp the lightness into a readable range.
  factory AppAccent.fromCarColour(Color carColour) {
    // HSL = hue (which colour), saturation (how strong), lightness.
    final hsl = HSLColor.fromColor(carColour);
    final base = hsl.withLightness(hsl.lightness.clamp(0.45, 0.65).toDouble());
    final baseColor = base.toColor();

    return AppAccent(
      base: baseColor,
      light: base
          .withLightness((base.lightness + 0.18).clamp(0.0, 0.85).toDouble())
          .toColor(),
      dark: base
          .withLightness((base.lightness - 0.22).clamp(0.12, 1.0).toDouble())
          .toColor(),
      // Dark text on light accents, white text on dark accents.
      onAccent: baseColor.computeLuminance() > 0.35
          ? AppColors.onPill
          : AppColors.textPrimary,
    );
  }

  final Color base;
  final Color light;
  final Color dark;
  final Color onAccent; // text/icons drawn on top of the accent

  /// Diagonal light → base → dark gradient: the "metallic" look.
  LinearGradient get gradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [light, base, dark],
    stops: const [0.0, 0.55, 1.0],
  );

  /// Shortcut: `AppAccent.of(context).base`.
  static AppAccent of(BuildContext context) =>
      Theme.of(context).extension<AppAccent>()!;

  // ThemeExtension needs these two methods.

  /// A copy with some colours replaced.
  @override
  AppAccent copyWith({
    Color? base,
    Color? light,
    Color? dark,
    Color? onAccent,
  }) {
    return AppAccent(
      base: base ?? this.base,
      light: light ?? this.light,
      dark: dark ?? this.dark,
      onAccent: onAccent ?? this.onAccent,
    );
  }

  /// Blends between two palettes (t = 0 → this, t = 1 → other).
  /// Flutter uses it to animate smoothly when the theme changes,
  /// e.g. when the owner picks a new car colour.
  @override
  AppAccent lerp(AppAccent? other, double t) {
    if (other == null) return this;
    return AppAccent(
      base: Color.lerp(base, other.base, t)!,
      light: Color.lerp(light, other.light, t)!,
      dark: Color.lerp(dark, other.dark, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
    );
  }
}
