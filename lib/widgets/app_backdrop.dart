import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// The background behind every screen: blue-black, with a slate-blue glow
/// from the top left, a softer one from the top right, and a faint one
/// rising from the bottom-right corner; black in between. Glass cards on
/// top let it show through.
///
/// The theme puts it behind each page (see AppTheme's page transitions),
/// and main.dart once more behind everything, for full-screen scenes.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Four layers: the base colour, then three soft radial glows.
    // (One BoxDecoration holds one gradient, so they're nested.)
    return DecoratedBox(
      decoration: const BoxDecoration(color: AppColors.background),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(-0.7, -1.15),
            radius: 1.25,
            colors: [
              AppColors.backgroundGlow.withValues(alpha: 0.95),
              AppColors.backgroundGlow.withValues(alpha: 0),
            ],
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(1.1, -0.85),
              radius: 0.9,
              colors: [
                AppColors.backgroundGlowSoft.withValues(alpha: 0.45),
                AppColors.backgroundGlowSoft.withValues(alpha: 0),
              ],
            ),
          ),
          child: DecoratedBox(
            // The subtle one: bottom right, like light from below.
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(1.15, 1.1),
                radius: 0.85,
                colors: [
                  AppColors.backgroundGlowSoft.withValues(alpha: 0.35),
                  AppColors.backgroundGlowSoft.withValues(alpha: 0),
                ],
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
