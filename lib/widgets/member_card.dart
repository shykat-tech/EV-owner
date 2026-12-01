import 'package:material_ui/material_ui.dart';

import '../theme/app_accent.dart';
import '../theme/app_spacing.dart';

/// The hero component: a metallic membership card in the owner's
/// accent colour (made from their car colour).
///
/// Same shape as a bank card (85.6 × 54 mm). The QR code and the
/// reveal animation come later (Phase 3).
class MemberCard extends StatelessWidget {
  const MemberCard({
    super.key,
    required this.memberName,
    required this.memberNumber,
    required this.carName,
    required this.memberSince,
  });

  final String memberName;
  final String memberNumber;
  final String carName;
  final String memberSince;

  /// Width ÷ height of a real bank card.
  static const double _cardAspectRatio = 85.6 / 54;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // The card takes the owner's accent (made from their car colour).
    final accent = AppAccent.of(context);

    // Text colour that reads well on the accent (white on dark, dark on light).
    final onCard = accent.onAccent;

    return AspectRatio(
      aspectRatio: _cardAspectRatio,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          // Light → base → dark accent, diagonally: looks like brushed metal.
          gradient: accent.gradient,
          // Thin bright edge, like light catching the card's rim.
          border: Border.all(color: accent.light.withValues(alpha: 0.7)),
          boxShadow: [
            BoxShadow(
              color: accent.base.withValues(alpha: 0.3),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: club name on the left, bolt icon on the right.
            Row(
              children: [
                Text(
                  'EV CLUB',
                  style: textTheme.labelLarge?.copyWith(
                    color: onCard,
                    letterSpacing: 3,
                  ),
                ),
                const Spacer(),
                Icon(Icons.bolt, color: onCard),
              ],
            ),
            const Spacer(), // pushes the rest to the bottom of the card
            Text(
              memberName,
              style: textTheme.headlineMedium?.copyWith(color: onCard),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(carName, style: textTheme.bodyMedium?.copyWith(color: onCard)),
            const SizedBox(height: AppSpacing.md),
            // Bottom row: member number and "member since".
            Row(
              children: [
                // Flexible + FittedBox: if the number is too wide (big system
                // font, small card), shrink it to fit instead of overflowing.
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      memberNumber,
                      style: textTheme.labelLarge?.copyWith(
                        color: onCard,
                        letterSpacing: 1.5,
                        // Same-width digits, so numbers line up like on a real card.
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Text(
                  'Since $memberSince',
                  style: textTheme.labelMedium?.copyWith(color: onCard),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
