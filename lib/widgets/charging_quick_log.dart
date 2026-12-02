import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../models/charging_session.dart';
import '../providers/charging_estimate_provider.dart';
import '../providers/charging_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/number_format.dart';
import 'motion.dart';
import '../utils/haptics.dart';

/// "Log a charge" in one tap: Home · Portable · Station.
/// Home and portable are pre-filled (kWh from the km since your last
/// charge, cost from your home rate): tap Save. Station opens the full
/// form at [stationPath] (kWh, cost, which station).
Future<void> showQuickLogSheet(
  BuildContext context, {
  required String stationPath,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true, // grows above the keyboard
    builder: (sheet) => _QuickLogSheet(
      onStation: () {
        Navigator.of(sheet).pop();
        context.go(stationPath);
      },
    ),
  );
}

class _QuickLogSheet extends ConsumerStatefulWidget {
  const _QuickLogSheet({required this.onStation});

  final VoidCallback onStation;

  @override
  ConsumerState<_QuickLogSheet> createState() => _QuickLogSheetState();
}

class _QuickLogSheetState extends ConsumerState<_QuickLogSheet> {
  /// Null: choosing the type. Home or portable: the pre-filled form.
  ChargeType? _type;
  late final _kwh = TextEditingController(
    text: ref.read(homeTopUpKwhProvider).toStringAsFixed(1),
  );

  @override
  void initState() {
    super.initState();
    _kwh.addListener(() => setState(() {})); // live cost
  }

  @override
  void dispose() {
    _kwh.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final kWh = double.tryParse(_kwh.text) ?? 0;
    if (kWh <= 0) return;
    final rate = ref.read(chargingSetupProvider).homeRate;
    final now = DateTime.now();
    await ref
        .read(chargingProvider.notifier)
        .add(
          ChargingSession(
            id: now.microsecondsSinceEpoch.toString(),
            date: now,
            stationName: _type!.label,
            kWh: kWh,
            costBdt: kWh * rate,
            type: _type!,
          ),
        );
    if (!mounted) return;
    Haptics.lightImpact();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final setup = ref.watch(chargingSetupProvider);
    final type = _type;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            type == null ? 'Log a charge' : type.label,
            style: textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          if (type == null)
            Row(
              children: [
                Expanded(
                  child: _TypeTile(
                    type: ChargeType.home,
                    detail: setup.hasWallbox
                        ? '${formatNumber(setup.wallboxKw)} kW wall box'
                        : 'No wall box set',
                    onTap: () => setState(() => _type = ChargeType.home),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _TypeTile(
                    type: ChargeType.portable,
                    detail: 'Normal socket',
                    onTap: () => setState(() => _type = ChargeType.portable),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _TypeTile(
                    type: ChargeType.station,
                    detail: 'Public charger',
                    onTap: widget.onStation,
                  ),
                ),
              ],
            )
          else ...[
            Text(
              'Pre-filled from your driving since the last charge. '
              'Change it if you know better.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _kwh,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,1}')),
              ],
              decoration: const InputDecoration(
                labelText: 'Energy added',
                suffixText: 'kWh',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '~${formatTaka((double.tryParse(_kwh.text) ?? 0) * setup.homeRate)}'
              ' at ${formatTaka(setup.homeRate)} per kWh (your home rate)',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(onPressed: _save, child: const Text('Save')),
          ],
        ],
      ),
    );
  }
}

/// One big choice: icon, name, a line of detail.
class _TypeTile extends StatelessWidget {
  const _TypeTile({
    required this.type,
    required this.detail,
    required this.onTap,
  });

  final ChargeType type;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.md,
        ),
        decoration: AppShapes.frostedCard(AppRadius.lg),
        child: Column(
          children: [
            Icon(type.icon, size: 26, color: AppColors.live),
            const SizedBox(height: AppSpacing.sm),
            Text(
              type == ChargeType.home
                  ? 'Home'
                  : type == ChargeType.portable
                  ? 'Portable'
                  : 'Station',
              style: textTheme.titleSmall,
            ),
            Text(
              detail,
              textAlign: TextAlign.center,
              maxLines: 2,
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
