import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/destinations.dart';
import '../../providers/location_provider.dart';
import '../../providers/plan_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/motion.dart';
import '../../widgets/section_label.dart';
import 'route_screen.dart';

/// The trip planner, step one: where to, and the battery now. Opened by
/// the Plan button next to the tab bar, full screen over the tabs.
/// "Plan route" opens the route with its charging stops ([RouteScreen]).
class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({super.key});

  static const path = '/plan';

  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  final _to = TextEditingController();

  /// Battery when you leave, in percent. We can't read the car, so the
  /// owner sets it.
  double _battery = 80;

  @override
  void initState() {
    super.initState();
    // Rebuild while typing: the list filters as you type.
    _to.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _to.dispose();
    super.dispose();
  }

  /// The destination whose name is in "To", if any.
  Destination? get _picked {
    for (final destination in Destinations.popular) {
      if (destination.name == _to.text) return destination;
    }
    return null;
  }

  /// Destinations matching what's typed (all of them when it's empty or
  /// already a full name).
  List<Destination> get _matches {
    final query = _to.text.trim().toLowerCase();
    if (query.isEmpty || _picked != null) return Destinations.popular;
    return [
      for (final destination in Destinations.popular)
        if (destination.name.toLowerCase().contains(query) ||
            destination.region.toLowerCase().contains(query))
          destination,
    ];
  }

  void _pick(Destination destination) {
    HapticFeedback.selectionClick();
    _to.text = destination.name;
    FocusScope.of(context).unfocus(); // close the keyboard if it's open
  }

  void _plan(Destination destination) {
    HapticFeedback.lightImpact();
    context.push(RouteScreen.location(destination.id, _battery.round()));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final picked = _picked;
    final matches = _matches;
    // null while loading, or if location is off.
    final here = ref.watch(currentLocationProvider);
    final fromLabel = here.when(
      data: (point) => point == null
          ? 'Dhaka (location is off)'
          : isInBangladesh(point)
          ? 'Current location'
          : 'Dhaka (you’re outside Bangladesh)',
      loading: () => 'Finding your location…',
      error: (_, _) => 'Dhaka (location is off)',
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Plan a trip')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.xxl,
        ),
        children: staggered([
          _RouteFields(fromLabel: fromLabel, to: _to),
          const SizedBox(height: AppSpacing.md),
          _BatterySlider(
            value: _battery,
            onChanged: (value) => setState(() => _battery = value),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            // null (disabled) until a destination is picked.
            onPressed: picked == null ? null : () => _plan(picked),
            child: const Text('Plan route'),
          ),
          const SizedBox(height: AppSpacing.lg),
          SectionLabel(_to.text.isEmpty ? 'Popular from Dhaka' : 'Places'),
          if (matches.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Text(
                'No match. More places are coming; for now, pick one of '
                'the popular trips.',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          for (final destination in matches)
            _DestinationRow(
              destination: destination,
              selected: picked == destination,
              onTap: () => _pick(destination),
            ),
        ]),
      ),
    );
  }
}

/// From (where you are) and To (a search), one above the other like a
/// map app: a dot, a dotted line and a pin on the left.
class _RouteFields extends StatelessWidget {
  const _RouteFields({required this.fromLabel, required this.to});

  final String fromLabel;
  final TextEditingController to;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // A plain field inside the card: the card is the frame.
    const bare = InputDecoration(
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      filled: false,
      isDense: true,
      contentPadding: EdgeInsets.symmetric(vertical: AppSpacing.md),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      decoration: ShapeDecoration(
        color: AppColors.surfaceHigh,
        shape: AppShapes.continuous(AppRadius.lg),
      ),
      child: Row(
        children: [
          // The markers: start dot, dotted line, destination pin.
          const Column(
            children: [
              _Dot(),
              SizedBox(height: AppSpacing.xs),
              _DottedLine(),
              SizedBox(height: AppSpacing.xs),
              Icon(AppIcons.place, size: 18, color: AppColors.textPrimary),
            ],
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Text(fromLabel, style: textTheme.bodyLarge),
                ),
                const Divider(height: 0.5, thickness: 0.5),
                TextField(
                  controller: to,
                  decoration: bare.copyWith(hintText: 'Where to?'),
                  textInputAction: TextInputAction.search,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Battery now": a slider from 20% to 100% in steps of 5.
class _BatterySlider extends StatelessWidget {
  const _BatterySlider({required this.value, required this.onChanged});

  final double value;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      decoration: ShapeDecoration(
        color: AppColors.surfaceHigh,
        shape: AppShapes.continuous(AppRadius.lg),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                AppIcons.chargingFill,
                size: 18,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text('Battery now', style: textTheme.bodyLarge)),
              Text('${value.round()}%', style: textTheme.titleMedium),
            ],
          ),
          Slider(
            value: value,
            min: 20,
            max: 100,
            divisions: 16, // 5% steps
            label: '${value.round()}%',
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

/// The start marker: a small silver dot with a dark ring.
class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: AppColors.accent,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.surfaceHighest, width: 2),
      ),
    );
  }
}

/// Three small dots stacked: the road between From and To.
class _DottedLine extends StatelessWidget {
  const _DottedLine();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < 3; i++)
          Container(
            width: 3,
            height: 3,
            margin: const EdgeInsets.symmetric(vertical: 2),
            decoration: const BoxDecoration(
              color: AppColors.textTertiary,
              shape: BoxShape.circle,
            ),
          ),
      ],
    );
  }
}

/// One destination: name, what it is, and roughly how far from Dhaka.
class _DestinationRow extends StatelessWidget {
  const _DestinationRow({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final Destination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm + 4),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppColors.hairline, width: 0.5),
          ),
        ),
        child: Row(
          children: [
            // AnimatedContainer: the circle fades to silver when picked.
            AnimatedContainer(
              duration: AppMotion.quick,
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? AppColors.accent : AppColors.surfaceHighest,
              ),
              child: Icon(
                selected ? AppIcons.check : AppIcons.place,
                size: 18,
                color: selected ? AppColors.onAccent : AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(destination.name, style: textTheme.titleSmall),
                  Text(
                    destination.region,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '≈ ${destination.roughKmFromDhaka} km',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
