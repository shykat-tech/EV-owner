import 'package:material_ui/material_ui.dart';

import '../theme/app_accent.dart';
import '../theme/app_spacing.dart';
import '../theme/app_icons.dart';

/// The EV Club logo: a bolt in a metallic accent circle + "EV CLUB".
/// A placeholder until we have a designed logo file.
class EvClubLogo extends StatelessWidget {
  const EvClubLogo({super.key, this.size = 72});

  /// Diameter of the circle; the wordmark scales with it.
  final double size;

  @override
  Widget build(BuildContext context) {
    final accent = AppAccent.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: accent.gradient,
            boxShadow: [
              BoxShadow(
                color: accent.base.withValues(alpha: 0.4),
                blurRadius: size * 0.5,
              ),
            ],
          ),
          child: Icon(
            AppIcons.charging,
            color: accent.onAccent,
            size: size * 0.55,
          ),
        ),
        SizedBox(height: size * 0.25),
        Text(
          'EV CLUB',
          style: textTheme.labelLarge?.copyWith(
            fontSize: size * 0.22,
            letterSpacing: size * 0.08,
          ),
        ),
      ],
    );
  }
}

/// A brand name drawn as a wide, spaced-out wordmark (e.g. "B Y D").
/// Stands in for real brand logo files, which come from the admin panel later.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, required this.brand});

  final String brand;

  @override
  Widget build(BuildContext context) {
    final accent = AppAccent.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          brand.toUpperCase(),
          style: textTheme.displayMedium?.copyWith(
            fontFamily: textTheme.labelLarge?.fontFamily, // sans, not serif
            letterSpacing: 12,
            color: accent.light,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'EV CLUB MEMBER',
          style: textTheme.labelSmall?.copyWith(
            letterSpacing: 4,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
