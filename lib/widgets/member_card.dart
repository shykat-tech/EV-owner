import 'package:material_ui/material_ui.dart';

import '../theme/app_accent.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_icons.dart';

/// How the membership card looks.
enum MemberCardStyle {
  /// Gradient in the owner's accent colour (Home, card reveal).
  accent,

  /// Brushed silver with a light sheen and a gold chip, tinted a little
  /// toward the champagne accent (Profile: the "Wallet" direction).
  metallic,
}

/// The hero component: the membership card.
///
/// Same shape as a bank card (85.6 × 54 mm).
class MemberCard extends StatelessWidget {
  const MemberCard({
    super.key,
    required this.memberName,
    required this.memberNumber,
    required this.carName,
    required this.memberSince,
    this.style = MemberCardStyle.accent,
  });

  final String memberName;
  final String memberNumber;
  final String carName;
  final String memberSince;
  final MemberCardStyle style;

  /// Hero tags: the card flies from Home / Profile into the full-screen
  /// card. Separate tags, because every tab stays alive (preloaded), and
  /// two heroes on screen may not share a tag.
  static const homeHeroTag = 'member-card-home';
  static const profileHeroTag = 'member-card-profile';

  /// Width ÷ height of a real bank card.
  static const double _cardAspectRatio = 85.6 / 54;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final accent = AppAccent.of(context);
    final metallic = style == MemberCardStyle.metallic;

    // Text colour that reads well on the card.
    final onCard = metallic ? AppColors.onMetal : accent.onAccent;

    final decoration = metallic
        ? BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            // Platinum bands, each warmed 20–30% toward champagne.
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(AppColors.silverLight, accent.light, 0.2)!,
                Color.lerp(AppColors.silverMid, accent.base, 0.25)!,
                Color.lerp(AppColors.silverDark, accent.dark, 0.3)!,
                Color.lerp(AppColors.silverMid, accent.light, 0.25)!,
                Color.lerp(AppColors.silverDark, accent.dark, 0.3)!,
              ],
              stops: const [0, 0.25, 0.5, 0.72, 1],
            ),
            border: Border.all(color: AppColors.metalSheen),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 24,
                offset: Offset(0, 10),
              ),
            ],
          )
        : BoxDecoration(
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
          );

    return AspectRatio(
      aspectRatio: _cardAspectRatio,
      child: Container(
        decoration: decoration,
        // Clip the sheen to the card's rounded corners.
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // The sheen: a soft diagonal band of light across the metal.
            if (metallic)
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment(-1, -0.6),
                      end: Alignment(1, 0.6),
                      colors: [
                        Colors.transparent,
                        AppColors.metalSheen,
                        Colors.transparent,
                      ],
                      stops: [0.3, 0.45, 0.6],
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top row: (chip +) club name on the left, bolt on the right.
                  Row(
                    children: [
                      if (metallic) ...[
                        const _GoldChip(),
                        const SizedBox(width: AppSpacing.sm),
                      ],
                      Text(
                        'EV CLUB',
                        style: textTheme.labelLarge?.copyWith(
                          color: onCard,
                          letterSpacing: 3,
                        ),
                      ),
                      const Spacer(),
                      Icon(AppIcons.charging, color: onCard),
                    ],
                  ),
                  const Spacer(), // pushes the rest to the bottom of the card
                  Text(
                    memberName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.headlineMedium?.copyWith(color: onCard),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    carName,
                    style: textTheme.bodyMedium?.copyWith(color: onCard),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // Bottom row: member number and "member since".
                  Row(
                    children: [
                      // Flexible + FittedBox: if the number is too wide (big
                      // system font, small card), shrink it instead of
                      // overflowing.
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            memberNumber,
                            style: textTheme.labelLarge?.copyWith(
                              color: onCard,
                              letterSpacing: 1.5,
                              // Same-width digits, like on a real card.
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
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
          ],
        ),
      ),
    );
  }
}

/// The small gold "chip" of a bank card.
class _GoldChip extends StatelessWidget {
  const _GoldChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSpacing.xl,
      height: AppSpacing.lg,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.sm / 2),
        gradient: const LinearGradient(
          colors: [AppColors.chipGoldLight, AppColors.chipGoldDark],
        ),
      ),
    );
  }
}
