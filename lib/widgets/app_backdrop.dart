import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// The background behind every screen, as in Shykat's references: slate
/// blue at the top darkening smoothly to blue-black at the bottom, a
/// brighter glow from the top left, a grey haze in the top-right corner,
/// and a soft glow from the bottom-right corner. Glass cards on top let it show through.
///
/// The theme puts it behind each page (see AppTheme's page transitions),
/// and main.dart once more behind everything, for full-screen scenes.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Four layers: the vertical light, then three soft radial glows.
    // (One BoxDecoration holds one gradient, so they're nested.)
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.backgroundTop,
            AppColors.backgroundMid,
            AppColors.background,
          ],
          stops: [0, 0.55, 1],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(-0.6, -1.1),
            radius: 1.1,
            colors: [
              AppColors.backgroundGlowSoft.withValues(alpha: 0.38),
              AppColors.backgroundGlowSoft.withValues(alpha: 0),
            ],
          ),
        ),
        child: DecoratedBox(
          // The grey haze, top right.
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(1.15, -1.05),
              radius: 0.9,
              colors: [
                AppColors.backgroundHaze.withValues(alpha: 0.15),
                AppColors.backgroundHaze.withValues(alpha: 0),
              ],
            ),
          ),
          child: DecoratedBox(
            // The subtle one: bottom right, like light from below.
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(1.2, 1.05),
                radius: 0.95,
                colors: [
                  AppColors.backgroundGlowSoft.withValues(alpha: 0.32),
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
