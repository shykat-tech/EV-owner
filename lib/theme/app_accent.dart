import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// The app's accent: one colour, Champagne, for every owner.
///
/// [base] is used for highlights (selected states, key icons, numbers);
/// [light] → [base] → [dark] for gradients (member card, glows).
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

  /// The one accent of EV Club.
  static const champagne = AppAccent(
    base: AppColors.champagne,
    light: AppColors.champagneLight,
    dark: AppColors.champagneDeep,
    onAccent: AppColors.onChampagne,
  );

  final Color base;
  final Color light;
  final Color dark;
  final Color onAccent; // text/icons drawn on top of the accent

  /// Diagonal light → base → dark gradient: the brushed-metal look.
  LinearGradient get gradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [light, base, dark],
    stops: const [0.0, 0.5, 1.0],
  );

  /// Shortcut: `AppAccent.of(context).base`.
  static AppAccent of(BuildContext context) =>
      Theme.of(context).extension<AppAccent>()!;

  // ThemeExtension needs these two methods.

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
