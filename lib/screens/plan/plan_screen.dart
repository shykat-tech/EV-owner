import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/destinations.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/motion.dart';
import '../../widgets/section_label.dart';

/// The trip planner, step one: where from, where to. Opened by the Plan
/// button next to the tab bar, full screen over the tabs.
///
/// Feature 6 adds what happens after "Plan route": the animated route,
/// drive time and charging stops.
class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key});

  static const path = '/plan';

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  static const _currentLocation = 'Current location';

  final _from = TextEditingController(text: _currentLocation);
  final _to = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Rebuild when "To" changes: the ticks in the list follow it.
    _to.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  /// Swaps From and To (Dhaka → Cox's Bazar becomes Cox's Bazar → Dhaka).
  void _swap() {
    HapticFeedback.selectionClick();
    final from = _from.text;
    _from.text = _to.text;
    _to.text = from;
  }

  void _pick(Destination destination) {
    HapticFeedback.selectionClick();
    _to.text = destination.name;
    FocusScope.of(context).unfocus(); // close the keyboard if it's open
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
          _RouteFields(from: _from, to: _to, onSwap: _swap),
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel('Popular from Dhaka'),
          for (final destination in Destinations.popular)
            _DestinationRow(
              destination: destination,
              selected: _to.text == destination.name,
              onTap: () => _pick(destination),
            ),
          const SizedBox(height: AppSpacing.lg),
          const FilledButton(
            onPressed: null, // Feature 6: the route itself
            child: Text('Plan route'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Coming soon: the route, drive time and charging stops.',
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
          ),
        ]),
      ),
    );
  }
}

/// From and To, one above the other like a map app: a dot, a dotted line
/// and a pin on the left, the swap button on the right.
class _RouteFields extends StatelessWidget {
  const _RouteFields({
    required this.from,
    required this.to,
    required this.onSwap,
  });

  final TextEditingController from;
  final TextEditingController to;
  final VoidCallback onSwap;

  @override
  Widget build(BuildContext context) {
    // Plain fields inside the card: the card is the frame.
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
        AppSpacing.xs,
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
              children: [
                TextField(
                  controller: from,
                  decoration: bare.copyWith(hintText: 'From'),
                  textInputAction: TextInputAction.next,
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
          IconButton(
            onPressed: onSwap,
            tooltip: 'Swap',
            icon: const Icon(AppIcons.swap, color: AppColors.textSecondary),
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

/// One popular destination: name, what it is, and roughly how far.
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
