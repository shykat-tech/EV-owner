import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/number_plate.dart';
import '../../models/charging_setup.dart';
import '../../providers/badges_provider.dart';
import '../../providers/charging_estimate_provider.dart';
import '../../providers/owner_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../utils/number_format.dart';
import '../../widgets/car_image.dart';
import '../../widgets/motion.dart';
import '../../widgets/number_plate_view.dart';
import '../../widgets/odometer_sheet.dart';
import '../../widgets/section_label.dart';
import '../../utils/haptics.dart';

/// Profile → Car details: the car our team registered (read-only), the
/// odometer (the owner updates it; it drives the distance badges) and
/// the number plate, which only the owner sets.
class CarDetailsScreen extends ConsumerStatefulWidget {
  const CarDetailsScreen({super.key});

  @override
  ConsumerState<CarDetailsScreen> createState() => _CarDetailsScreenState();
}

class _CarDetailsScreenState extends ConsumerState<CarDetailsScreen> {
  // Start from the saved plate, or the most common one (Dhaka Metro-GA).
  late final NumberPlate? _saved = ref.read(ownerProvider)?.car.plate;
  late String _area = _saved?.area ?? NumberPlate.areas.first;
  late String _series = _saved?.series ?? 'GA';
  late final _numberController = TextEditingController(
    text: _saved?.number ?? '',
  );

  @override
  void initState() {
    super.initState();
    // Rebuild on every keystroke, so the plate preview updates live.
    _numberController.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _numberController.dispose();
    super.dispose();
  }

  NumberPlate get _plate =>
      NumberPlate(area: _area, series: _series, number: _numberController.text);

  Future<void> _save() async {
    await ref.read(ownerProvider.notifier).updatePlate(_plate);
    if (!mounted) return;
    Haptics.lightImpact();
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Number plate saved')));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final owner = ref.watch(ownerProvider);
    if (owner == null) return const Scaffold();
    final car = owner.car;

    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final complete = NumberPlate.isValidNumber(_numberController.text);

    return Scaffold(
      appBar: AppBar(title: const Text('My Vehicle')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.bottomClearance,
        ),
        children: staggered([
          SizedBox(
            height: 150,
            child: CarImage(
              imagePath: car.imagePath,
              colour: car.colour,
              colourName: car.colourName,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(car.displayName, style: textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${car.bodyType} · ${car.colourName}',
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _InfoRow(label: 'Brand', value: car.brand),
          _InfoRow(label: 'Model', value: car.model),
          _InfoRow(label: 'Colour', value: car.colourName),
          if (car.deliveredAt != null)
            _InfoRow(label: 'Delivered', value: formatDate(car.deliveredAt!)),
          _InfoRow(
            label: 'Odometer',
            value: formatKm(ref.watch(drivenKmProvider)),
            onTap: () => showOdometerSheet(context),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Set by EV Club when your membership was created.',
            style: textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => context.go('/home/concierge'),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: const Text('Something wrong? Ask the concierge'),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── Charging at home ──
          const SectionLabel('Charging at home'),
          const SizedBox(height: AppSpacing.sm),
          const _ChargingSetupCard(),
          const SizedBox(height: AppSpacing.lg),

          // ── Number plate ──
          const SectionLabel('Number plate'),
          const SizedBox(height: AppSpacing.sm),
          Center(child: NumberPlateView(plate: _plate)),
          const SizedBox(height: AppSpacing.lg),
          Text('Area', style: textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          // One scrolling row of chips (10 areas don't fit on one line).
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              children: [
                for (final area in NumberPlate.areas)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: Text(area),
                      selected: _area == area,
                      onSelected: (_) => setState(() => _area = area),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Class', style: textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final series in NumberPlate.seriesLetters)
                ChoiceChip(
                  label: Text(series),
                  selected: _series == series,
                  onSelected: (_) => setState(() => _series = series),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Number', style: textTheme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _numberController,
            decoration: const InputDecoration(hintText: '12-3456'),
            keyboardType: TextInputType.number,
            // Our own formatter: digits only, the dash added for you.
            inputFormatters: [_PlateNumberFormatter()],
            onSubmitted: (_) {
              if (complete) _save();
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              // null = disabled until the number is complete.
              onPressed: complete ? _save : null,
              child: const Text('Save plate'),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Keeps only digits (at most 6) and writes them as "12-3456".
///
/// A TextInputFormatter sees every edit before it reaches the field and
/// can change it, like a controlled input's onChange in React that
/// reformats the value.
class _PlateNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), ''); // \D = non-digit
    if (digits.length > 6) digits = digits.substring(0, 6);
    final text = digits.length > 2
        ? '${digits.substring(0, 2)}-${digits.substring(2)}'
        : digits;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length), // cursor at end
    );
  }
}

/// A read-only row: label left, value right, hairline below.
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.onTap});

  final String label;
  final String value;

  /// Set → the row is tappable and shows a chevron.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: colors.outline, width: 0.5)),
        ),
        child: Row(
          children: [
            Expanded(child: Text(label, style: textTheme.bodyLarge)),
            Text(
              value,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: AppSpacing.xs),
              Icon(AppIcons.chevronRight, color: colors.onSurfaceVariant),
            ],
          ],
        ),
      ),
    );
  }
}

/// How the owner charges: wall box (and its power), portable charger, and
/// the home electricity rate. Used for the charging estimate, the
/// one-tap home log and the trip planner. Saves as you change it.
class _ChargingSetupCard extends ConsumerWidget {
  const _ChargingSetupCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setup = ref.watch(chargingSetupProvider);
    final notifier = ref.read(chargingSetupProvider.notifier);
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: AppShapes.frostedCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SwitchRow(
            label: 'Wall charger',
            detail: 'Overnight at home',
            value: setup.hasWallbox,
            onChanged: (on) => notifier.update(setup.copyWith(hasWallbox: on)),
          ),
          if (setup.hasWallbox)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final kw in const [7.0, 11.0])
                    ChoiceChip(
                      label: Text('${kw.round()} kW'),
                      selected: setup.wallboxKw == kw,
                      onSelected: (_) =>
                          notifier.update(setup.copyWith(wallboxKw: kw)),
                    ),
                ],
              ),
            ),
          const Divider(),
          _SwitchRow(
            label: 'Portable charger',
            detail: 'Normal socket, about 2.3 kW',
            value: setup.hasPortable,
            onChanged: (on) => notifier.update(setup.copyWith(hasPortable: on)),
          ),
          const Divider(),
          InkWell(
            onTap: () => _editRate(context, ref, setup),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Home electricity rate',
                      style: textTheme.bodyLarge,
                    ),
                  ),
                  Text(
                    '${formatTaka(setup.homeRate)} per kWh',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  const Icon(
                    AppIcons.chevronRight,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// A small sheet to type the rate (taka per kWh).
  Future<void> _editRate(
    BuildContext context,
    WidgetRef ref,
    ChargingSetup setup,
  ) async {
    final controller = TextEditingController(
      text: formatNumber(setup.homeRate, decimals: 1),
    );
    final rate = await showModalBottomSheet<double>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (sheet) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          MediaQuery.viewInsetsOf(sheet).bottom + AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Home electricity rate',
              style: Theme.of(sheet).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              decoration: const InputDecoration(
                prefixText: '৳ ',
                suffixText: 'per kWh',
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: () =>
                  Navigator.of(sheet).pop(double.tryParse(controller.text)),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (rate != null && rate > 0) {
      await ref
          .read(chargingSetupProvider.notifier)
          .update(setup.copyWith(homeRate: rate));
    }
  }
}

/// A label with a line of detail, and a switch on the right.
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.detail,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String detail;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // The whole row toggles, not only the small switch (like iOS).
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: textTheme.bodyLarge),
                  Text(
                    detail,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}
