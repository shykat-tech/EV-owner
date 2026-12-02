import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/charging_session.dart';
import '../../providers/charging_estimate_provider.dart';
import '../../providers/charging_provider.dart';
import '../../theme/app_colors.dart';
import '../../widgets/charging_quick_log.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../utils/number_format.dart';
import '../../theme/app_icons.dart';
import '../../widgets/motion.dart';

/// Garage → Charging log: this month (logged + estimated home charging),
/// then every logged charge. + opens the one-tap quick log.
class ChargingLogScreen extends ConsumerWidget {
  const ChargingLogScreen({super.key});

  static const path = '/garage/charging';
  static const addPath = '/garage/charging/add';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(chargingProvider);
    final month = ref.watch(monthChargingProvider);
    void quickLog() => showQuickLogSheet(context, stationPath: addPath);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Charging log'),
        actions: [
          IconButton(
            tooltip: 'Log a session',
            icon: const Icon(AppIcons.add),
            onPressed: quickLog,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.bottomClearance,
        ),
        children: staggered([
          _MonthHeadline(month: month),
          const SizedBox(height: AppSpacing.md),
          _Breakdown(month: month),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed: quickLog,
            icon: const Icon(AppIcons.add),
            label: const Text('Log a charge'),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (sessions.isEmpty)
            const _EmptyState()
          else
            for (final session in sessions) _SessionRow(session: session),
        ]),
      ),
    );
  }
}

/// The month in one giant number: "DECEMBER · 1,140 KM", "~৳2,050",
/// "205 kWh · ৳10.0 per kWh". "~" when part of it is estimated.
class _MonthHeadline extends StatelessWidget {
  const _MonthHeadline({required this.month});

  final MonthCharging month;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final now = DateTime.now();
    final average = month.averagePerKwh;
    final approx = month.hasEstimate ? '~' : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${formatMonthLong(now)} · ${formatNumber(month.kmDriven)} km driven'
              .toUpperCase(),
          style: textTheme.labelSmall?.copyWith(
            color: AppColors.textSecondary,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        // FittedBox: a big amount shrinks instead of overflowing.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '$approx${formatTaka(month.totalCost)}',
            style: textTheme.displayLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          [
            formatKwh(month.totalKwh),
            if (average != null) '${formatTaka(average)} per kWh',
          ].join(' · '),
          style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

/// Logged vs estimated, side by side, so the "~" is explained.
class _Breakdown extends StatelessWidget {
  const _Breakdown({required this.month});

  final MonthCharging month;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    Widget part(IconData icon, String title, String value, String detail) =>
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: AppShapes.frostedCard(AppRadius.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 14, color: AppColors.accentBlue),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall?.copyWith(
                          color: AppColors.textTertiary,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(value, style: textTheme.titleMedium),
                Text(
                  detail,
                  maxLines: 2,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          part(
            AppIcons.check,
            'LOGGED',
            formatTaka(month.loggedCost),
            '${month.loggedCount} '
                '${month.loggedCount == 1 ? 'charge' : 'charges'} · '
                '${formatKwh(month.loggedKwh)}',
          ),
          const SizedBox(width: AppSpacing.sm),
          part(
            AppIcons.home,
            'ESTIMATED',
            '~${formatTaka(month.estimatedCost)}',
            '${formatKwh(month.estimatedKwh)} at home, from the km you drove',
          ),
        ],
      ),
    );
  }
}

/// One session in a quiet list: serif station name, date · kWh, cost.
/// Swipe left to delete (with Undo).
class _SessionRow extends ConsumerWidget {
  const _SessionRow({required this.session});

  final ChargingSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final notifier = ref.read(chargingProvider.notifier);

    return Dismissible(
      key: ValueKey(session.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.lg),
        color: colors.error,
        child: Icon(AppIcons.delete, color: colors.onError),
      ),
      onDismissed: (_) {
        notifier.remove(session.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Session deleted'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () => notifier.add(session),
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        decoration: BoxDecoration(
          // Hairline between rows instead of panels.
          border: Border(top: BorderSide(color: colors.outline)),
        ),
        child: Row(
          children: [
            // The charge's type: home, portable or station.
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceHighest,
              ),
              child: Icon(session.type.icon, size: 16),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.stationName,
                    style: textTheme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${formatDate(session.date)} · ${formatKwh(session.kWh)}',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(formatTaka(session.costBdt), style: textTheme.titleSmall),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Column(
      children: [
        const SizedBox(height: AppSpacing.xl),
        Icon(
          AppIcons.charging,
          size: AppSpacing.xxl,
          color: colors.onSurfaceVariant,
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Nothing logged yet', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'No need to log every charge: we estimate home charging from '
          'the km you drive. Log station charges for exact costs.',
          style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
