import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/car_catalog.dart';
import '../../providers/onboarding_provider.dart';
import '../../theme/app_accent.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/car_image.dart';
import '../../widgets/section_label.dart';
import '../../theme/app_icons.dart';

/// Onboarding step 4: brand → swipe through its models (big pictures) →
/// colour. The car picture takes the colour live; the app's accent stays
/// Champagne for everyone.
class CarSelectScreen extends ConsumerWidget {
  const CarSelectScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(onboardingProvider);
    final notifier = ref.read(onboardingProvider.notifier);
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final accent = AppAccent.of(context);
    final brand = draft.brand;
    final model = draft.model;

    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent),
      extendBodyBehindAppBar: true,
      body: DecoratedBox(
        // Studio light (with a warm champagne tint), behind the car.
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.35),
            radius: 0.9,
            colors: [
              Color.lerp(AppColors.studioLight, accent.base, 0.4)!,
              AppColors.background,
            ],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.lg,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'STEP 4 OF 4',
                      style: textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        letterSpacing: 2,
                      ),
                    ),
                    Text(
                      'Which EV do you drive?',
                      style: textTheme.headlineMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final b in CarCatalog.enabledBrands)
                          ChoiceChip(
                            label: Text(b.name),
                            selected: brand?.name == b.name,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              notifier.selectBrand(b);
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 230,
                child: brand == null
                    ? const _PickABrand()
                    : _ModelCarousel(
                        // A new key per brand: a fresh carousel, back on
                        // page 1, whenever the brand changes.
                        key: ValueKey(brand.name),
                        models: brand.models,
                        selected: model,
                        colour: draft.colour,
                        onSelected: notifier.selectModel,
                      ),
              ),
              if (model != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: AppSpacing.lg),
                      const SectionLabel('Colour'),
                      Wrap(
                        spacing: AppSpacing.md,
                        runSpacing: AppSpacing.md,
                        children: [
                          for (final option in model.colours)
                            _ColourSwatch(
                              option: option,
                              selected: draft.colour?.name == option.name,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                notifier.selectColour(option);
                              },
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
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.lg,
                  0,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    // null onPressed = disabled, until a car is picked.
                    onPressed: draft.hasCar
                        ? () => context.go('/onboarding/card')
                        : null,
                    child: const Text('Continue'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickABrand extends StatelessWidget {
  const _PickABrand();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(AppIcons.car, size: 96, color: colors.outline),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Pick your brand to see its models',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Swipe through a brand's models; the centred one is selected.
/// Neighbours peek in from the sides (viewportFraction < 1).
class _ModelCarousel extends StatefulWidget {
  const _ModelCarousel({
    super.key,
    required this.models,
    required this.selected,
    required this.colour,
    required this.onSelected,
  });

  final List<CarModelInfo> models;
  final CarModelInfo? selected;
  final CarColourOption? colour;
  final void Function(CarModelInfo model) onSelected;

  @override
  State<_ModelCarousel> createState() => _ModelCarouselState();
}

class _ModelCarouselState extends State<_ModelCarousel> {
  // PageController: drives the PageView from code (like a ref to a slider).
  final _pages = PageController(viewportFraction: 0.78);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    _pages.animateToPage(
      index,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return PageView.builder(
      controller: _pages,
      itemCount: widget.models.length,
      onPageChanged: (index) {
        HapticFeedback.selectionClick();
        widget.onSelected(widget.models[index]);
      },
      itemBuilder: (context, index) {
        final model = widget.models[index];
        final isSelected = model.name == widget.selected?.name;
        // The selected model shows the chosen colour; others their first.
        final colour = isSelected && widget.colour != null
            ? widget.colour!
            : model.colours.first;

        return GestureDetector(
          onTap: () => _goTo(index),
          // Not-selected models are smaller and dimmer.
          child: AnimatedScale(
            scale: isSelected ? 1 : 0.85,
            duration: const Duration(milliseconds: 300),
            child: AnimatedOpacity(
              opacity: isSelected ? 1 : 0.45,
              duration: const Duration(milliseconds: 300),
              child: Column(
                children: [
                  Expanded(
                    child: CarImage(
                      imagePath: model.imagePath,
                      colour: colour.colour,
                      colourName: colour.name,
                    ),
                  ),
                  Text(model.name, style: textTheme.headlineSmall),
                  Text(
                    model.bodyType,
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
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
