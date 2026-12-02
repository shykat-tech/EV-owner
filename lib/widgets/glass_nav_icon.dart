import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'glass_capsule.dart';

/// The icon inside every Back / Close button: a 40 px circle of the same
/// frosted glass as the tab bar, with the chevron (or ×) in it.
///
/// Set once in the theme (`actionIconTheme`), so every AppBar's back
/// button looks like this, without changing each screen.
class GlassNavIcon extends StatelessWidget {
  const GlassNavIcon({super.key, required this.icon, this.iconSize = 20});

  final IconData icon;
  final double iconSize;

  static const double size = 40;

  @override
  Widget build(BuildContext context) {
    return GlassCapsule(
      width: size,
      height: size, // a capsule as wide as it is tall: a circle
      child: Center(
        child: Icon(icon, size: iconSize, color: AppColors.textPrimary),
      ),
    );
  }
}
