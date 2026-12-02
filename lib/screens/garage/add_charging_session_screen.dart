import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/charging_stations.dart';
import '../../models/charging_session.dart';
import '../../providers/charging_provider.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../utils/number_format.dart';
import '../../widgets/glass_panel.dart';
import '../../widgets/section_label.dart';
import '../../theme/app_icons.dart';

/// Garage → Charging log → Log a session: date, station, kWh, cost.
class AddChargingSessionScreen extends ConsumerStatefulWidget {
  const AddChargingSessionScreen({super.key});

  @override
  ConsumerState<AddChargingSessionScreen> createState() =>
      _AddChargingSessionScreenState();
}

class _AddChargingSessionScreenState
    extends ConsumerState<AddChargingSessionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _stationController = TextEditingController();
  final _kwhController = TextEditingController();
  final _costController = TextEditingController();
  DateTime _date = DateTime.now();

  @override
  void initState() {
    super.initState();
    // Rebuild when kWh or cost change, to update the live "৳ per kWh" hint.
    _kwhController.addListener(_refresh);
    _costController.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _stationController.dispose();
    _kwhController.dispose();
    _costController.dispose();
    super.dispose();
  }

  /// Fills in the station, and the cost from its price when the kWh is
  /// known and no cost is typed yet.
  void _pickStation(ChargingStation station) {
    setState(() {
      _stationController.text = station.name;
      final kWh = double.tryParse(_kwhController.text);
      if (kWh != null && kWh > 0 && _costController.text.isEmpty) {
        _costController.text = (kWh * station.pricePerKwh).toStringAsFixed(0);
      }
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 2),
      lastDate: now, // can't log a charge in the future
    );
    if (picked != null) setState(() => _date = picked);
  }

  /// Positive number check, shared by the kWh and cost fields.
  String? _validatePositive(String? value, {required double max}) {
    final number = double.tryParse(value ?? '');
    if (number == null || number <= 0) return 'Enter a number above 0';
    if (number > max) return 'That looks too high (max ${formatNumber(max)})';
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final session = ChargingSession(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      date: _date,
      stationName: _stationController.text.trim(),
      kWh: double.parse(_kwhController.text),
      costBdt: double.parse(_costController.text),
    );
    await ref.read(chargingProvider.notifier).add(session);
    if (!mounted) return;
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final kWh = double.tryParse(_kwhController.text);
    final cost = double.tryParse(_costController.text);

    // Allows digits and one decimal point, e.g. "38.5".
    final decimalOnly = [
      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Log a session')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.bottomClearance,
          ),
          children: [
            const SectionLabel('Date'),
            GlassPanel(
              onTap: _pickDate,
              child: Row(
                children: [
                  Icon(AppIcons.calendar, color: colors.primary),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(formatDate(_date), style: textTheme.bodyLarge),
                  ),
                  Icon(AppIcons.chevronRight, color: colors.onSurfaceVariant),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            const SectionLabel('Station'),
            TextFormField(
              controller: _stationController,
              decoration: const InputDecoration(
                hintText: 'Station name, or pick one below',
              ),
              textCapitalization: TextCapitalization.words,
              validator: (value) => (value ?? '').trim().isEmpty
                  ? 'Enter or pick a station'
                  : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            // Quick picks: tapping one fills in the field.
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final station in DhakaStations.all)
                  ActionChip(
                    label: Text(station.area),
                    onPressed: () => _pickStation(station),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _kwhController,
                    decoration: const InputDecoration(
                      labelText: 'Energy',
                      suffixText: 'kWh',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: decimalOnly,
                    validator: (value) => _validatePositive(value, max: 200),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: TextFormField(
                    controller: _costController,
                    decoration: const InputDecoration(
                      labelText: 'Cost',
                      prefixText: '৳ ',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: decimalOnly,
                    validator: (value) => _validatePositive(value, max: 20000),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            // Live hint, recalculated as you type.
            Text(
              (kWh != null && kWh > 0 && cost != null)
                  ? '${formatTaka(cost / kWh)} per kWh'
                  : ' ',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            FilledButton(onPressed: _save, child: const Text('Save session')),
          ],
        ),
      ),
    );
  }
}
