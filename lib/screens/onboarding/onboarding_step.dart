import 'package:material_ui/material_ui.dart';

import '../../theme/app_spacing.dart';
import '../../widgets/glass_panel.dart';

/// The layout every form step shares: a transparent screen (the video
/// shows through) with one frosted glass card at the bottom.
///
/// The card sits at the bottom and moves up with the keyboard: a
/// `ListView(reverse: true)` starts from the bottom, and the Scaffold
/// shrinks when the keyboard opens.
class OnboardingStep extends StatelessWidget {
  const OnboardingStep({
    super.key,
    required this.step,
    required this.title,
    required this.children,
    this.subtitle,
  });

  /// e.g. 1 → "STEP 1 OF 2".
  final int step;
  final String title;
  final String? subtitle;

  /// Fields and buttons inside the card.
  final List<Widget> children;

  static const totalSteps = 2; // phone, code

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final sub = subtitle;

    return Scaffold(
      // Transparent: the cinematic background behind stays visible.
      backgroundColor: Colors.transparent,
      appBar: AppBar(backgroundColor: Colors.transparent),
      body: ListView(
        reverse: true, // children start at the bottom
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          SafeArea(
            top: false,
            child: GlassPanel(
              blur: true, // frosted over the video
              radius: AppRadius.xl,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'STEP $step OF $totalSteps',
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(title, style: textTheme.headlineMedium),
                  if (sub != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      sub,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  ...children,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
