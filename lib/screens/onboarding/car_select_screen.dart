import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/car_catalog.dart';
import '../../providers/onboarding_provider.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/car_hero.dart';

/// Onboarding step 4: pick brand → model → colour.
///
/// The picked colour becomes the app's accent immediately (main.dart
/// watches the draft), so the whole screen re-tints as you choose.
class CarSelectScreen extends ConsumerWidget {
  const CarSelectScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(onboardingProvider);
    final notifier = ref.read(onboardingProvider.notifier);
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Your car')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.xl),
        children: [
          // Live preview of the chosen car.
          CarHero(height: 200, imagePath: draft.model?.imagePath),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  draft.model == null
                      ? 'Which EV do you drive?'
                      : '${draft.brand!.name} ${draft.model!.name}',
                  style: textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.lg),

                _SectionLabel('Brand'),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final brand in CarCatalog.enabledBrands)
                      ChoiceChip(
                        label: Text(brand.name),
                        selected: draft.brand?.name == brand.name,
                        onSelected: (_) => notifier.selectBrand(brand),
                      ),
                  ],
                ),

                // Models appear once a brand is picked.
                if (draft.brand != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _SectionLabel('Model'),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final model in draft.brand!.models)
                        ChoiceChip(
                          label: Text(model.name),
                          selected: draft.model?.name == model.name,
                          onSelected: (_) => notifier.selectModel(model),
                        ),
                    ],
                  ),
                ],

                // Colours appear once a model is picked.
                if (draft.model != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _SectionLabel('Colour'),
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.md,
                    children: [
                      for (final option in draft.model!.colours)
                        _ColourSwatch(
                          option: option,
                          selected: draft.colour?.name == option.name,
                          onTap: () => notifier.selectColour(option),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    draft.colour?.name ?? '',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],

                const SizedBox(height: AppSpacing.xl),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    // null onPressed = disabled button, until a car is picked.
                    onPressed: draft.hasCar
                        ? () => context.go('/onboarding/card')
                        : null,
                    child: const Text('Continue'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    );
  }
}

/// A round colour dot. The picked one gets a white ring.
class _ColourSwatch extends StatelessWidget {
  const _ColourSwatch({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final CarColourOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    // Semantics + Tooltip: screen readers and long-press say the colour name.
    return Semantics(
      label: option.name,
      selected: selected,
      button: true,
      child: Tooltip(
        message: option.name,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          // AnimatedContainer: when `selected` changes, the ring animates.
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 44,
            height: 44,
            padding: const EdgeInsets.all(AppSpacing.xs),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? colors.onSurface : colors.outline,
                width: selected ? 2 : 1,
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: option.colour,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
