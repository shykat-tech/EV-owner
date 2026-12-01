import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/charging_session.dart';
import '../../providers/charging_provider.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../utils/number_format.dart';
import '../../widgets/glass_panel.dart';
import '../../widgets/section_label.dart';

/// Garage → Charging log: this month's totals, then every session.
class ChargingLogScreen extends ConsumerWidget {
  const ChargingLogScreen({super.key});

  static const path = '/garage/charging';
  static const addPath = '/garage/charging/add';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(chargingProvider);
    final thisMonth = ref.watch(thisMonthChargingProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Charging log'),
        actions: [
          IconButton(
            tooltip: 'Log a session',
            icon: const Icon(Icons.add),
            onPressed: () => context.go(addPath),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.bottomClearance,
        ),
        children: [
          _MonthSummary(summary: thisMonth),
          const SizedBox(height: AppSpacing.lg),
          if (sessions.isEmpty)
            const _EmptyState()
          else ...[
            const SectionLabel('Sessions'),
            for (final session in sessions)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _SessionRow(session: session),
              ),
          ],
        ],
      ),
    );
  }
}

/// "December 2026": total kWh, total taka, number of sessions, average.
class _MonthSummary extends StatelessWidget {
  const _MonthSummary({required this.summary});

  final ChargingSummary summary;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final average = summary.averageCostPerKwh;

    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            // "1 Dec 2026" → "Dec 2026": formatDate, minus the day.
            'This month · ${formatDate(now).split(' ').skip(1).join(' ')}',
            style: textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              _Total(value: formatKwh(summary.kWh), label: 'Energy'),
              _Total(value: formatTaka(summary.costBdt), label: 'Spent'),
              _Total(value: '${summary.sessions}', label: 'Sessions'),
            ],
          ),
          if (average != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Average ${formatTaka(average)} per kWh',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // FittedBox: a long number shrinks instead of overflowing.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: textTheme.titleLarge),
          ),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// One session; swipe left to delete (with Undo).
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
        decoration: BoxDecoration(
          color: colors.error,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Icon(Icons.delete_outline, color: colors.onError),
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
      child: GlassPanel(
        child: Row(
          children: [
            Icon(Icons.bolt, color: colors.primary),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.stationName,
                    style: textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis, // "Gulshan Ave…"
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
          Icons.ev_station_outlined,
          size: AppSpacing.xxl,
          color: colors.onSurfaceVariant,
        ),
        const SizedBox(height: AppSpacing.md),
        Text('No charging sessions yet', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Log each charge to see your monthly kWh and cost.',
          style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton.icon(
          onPressed: () => context.go(ChargingLogScreen.addPath),
          icon: const Icon(Icons.add),
          label: const Text('Log a session'),
        ),
      ],
    );
  }
}
