import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_spacing.dart';
import '../../widgets/ev_club_logo.dart';
import '../../widgets/glass_button.dart';

/// Onboarding, first scene: the club's first impression over the
/// cinematic background (from OnboardingShell), and a glass button.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent, // the backdrop shows through
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.md),
              const Center(child: EvClubLogo(size: 56)),
              const Spacer(), // the scene fills the middle
              Text(
                'A private club for EV owners',
                style: textTheme.displaySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Events, partner privileges and a personal concierge, '
                'for every EV owner in Bangladesh.',
                style: textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              GlassButton(
                label: 'Get started',
                onPressed: () => context.go('/onboarding/name'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
