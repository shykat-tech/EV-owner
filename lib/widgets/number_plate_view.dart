import 'package:material_ui/material_ui.dart';

import '../models/number_plate.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// A number plate drawn like the real Bangladeshi one: white, black
/// lettering, area + class on top and the big number below.
///
///   DHAKA METRO-GA
///      12-3456
///
/// While the owner is still typing, [plate]'s number may be incomplete;
/// missing digits show as dim placeholders.
class NumberPlateView extends StatelessWidget {
  const NumberPlateView({super.key, required this.plate});

  final NumberPlate plate;

  static const _placeholder = '00-0000';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final typed = plate.number;
    // The rest of the placeholder after what's typed: "12-3" → "456".
    final rest = typed.length < _placeholder.length
        ? _placeholder.substring(typed.length)
        : '';

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm + AppSpacing.xs,
      ),
      decoration: ShapeDecoration(
        color: AppColors.pill,
        // A thin dark inner line, like the frame stamped into a plate.
        shape: AppShapes.continuous(
          AppRadius.sm,
          side: const BorderSide(color: AppColors.onPill, width: 1.5),
        ),
        shadows: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${plate.area}-${plate.series}'.toUpperCase(),
            style: textTheme.labelLarge?.copyWith(
              color: AppColors.onPill,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          // Text.rich: one line, two styles (typed digits + dim placeholder).
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: typed),
                TextSpan(
                  text: rest,
                  style: TextStyle(
                    color: AppColors.onPill.withValues(alpha: 0.2),
                  ),
                ),
              ],
            ),
            style: textTheme.headlineLarge?.copyWith(
              color: AppColors.onPill,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
              // Equal-width digits, so the plate doesn't wobble while typing.
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
