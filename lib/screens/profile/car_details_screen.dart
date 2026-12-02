import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/number_plate.dart';
import '../../providers/badges_provider.dart';
import '../../providers/owner_provider.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../utils/number_format.dart';
import '../../widgets/car_image.dart';
import '../../widgets/motion.dart';
import '../../widgets/number_plate_view.dart';
import '../../widgets/section_label.dart';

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
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Number plate saved')));
    context.pop();
  }

  /// Opens a sheet from the bottom to type a new odometer reading.
  void _updateOdometer(double lastReadingKm) {
    showModalBottomSheet<void>(
      context: context,
      // The root navigator: the sheet opens above the floating tab bar,
      // not under it (the tab's own navigator sits below the bar).
      useRootNavigator: true,
      isScrollControlled: true, // lets it grow above the keyboard
      builder: (context) => _OdometerSheet(lastReadingKm: lastReadingKm),
    );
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
      appBar: AppBar(title: const Text('Car details')),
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
            onTap: () => _updateOdometer(car.odometer?.km ?? 0),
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

/// The bottom sheet for a new odometer reading. Returns nothing; it saves
/// through [ownerProvider] itself.
class _OdometerSheet extends ConsumerStatefulWidget {
  const _OdometerSheet({required this.lastReadingKm});

  /// The last saved reading: the new one can't be lower (odometers only
  /// go up).
  final double lastReadingKm;

  @override
  ConsumerState<_OdometerSheet> createState() => _OdometerSheetState();
}

class _OdometerSheetState extends ConsumerState<_OdometerSheet> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await ref
        .read(ownerProvider.notifier)
        .updateOdometer(double.parse(_controller.text));
    if (!mounted) return;
    HapticFeedback.lightImpact();
    Navigator.of(context).pop(); // close the sheet
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Padding(
      // viewInsets.bottom = the keyboard's height: the sheet moves up with it.
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min, // only as tall as the content
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Update odometer', style: textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'The km on your dashboard right now. Trips you record from '
              'here on are added on top.',
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextFormField(
              controller: _controller,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Odometer',
                suffixText: 'km',
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(7), // up to 9,999,999 km
              ],
              onFieldSubmitted: (_) => _save(),
              validator: (value) {
                final km = double.tryParse(value ?? '');
                if (km == null) return 'Enter the km on your dashboard';
                if (km < widget.lastReadingKm) {
                  return 'Can’t be lower than your last reading '
                      '(${formatKm(widget.lastReadingKm)})';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                child: const Text('Save reading'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
