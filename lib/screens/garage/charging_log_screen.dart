import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/charging_session.dart';
import '../../providers/charging_provider.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../utils/number_format.dart';
import '../../theme/app_icons.dart';
import '../../widgets/motion.dart';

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
            icon: const Icon(AppIcons.add),
            onPressed: () => context.go(addPath),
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
          _MonthHeadline(summary: thisMonth),
          const SizedBox(height: AppSpacing.lg),
          if (sessions.isEmpty)
            const _EmptyState()
          else ...[
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: () => context.go(addPath),
                icon: const Icon(AppIcons.add),
                label: const Text('Log a charge'),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            for (final session in sessions) _SessionRow(session: session),
          ],
        ]),
      ),
    );
  }
}

/// The month in one giant number (Cinematic direction):
/// "DECEMBER · 7 SESSIONS", "৳2,350", "spent on 186.0 kWh · ৳12.6 per kWh".
class _MonthHeadline extends StatelessWidget {
  const _MonthHeadline({required this.summary});

  final ChargingSummary summary;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final average = summary.averageCostPerKwh;
    final sessions = summary.sessions == 1
        ? '1 session'
        : '${summary.sessions} sessions';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${formatMonthLong(now)} · $sessions'.toUpperCase(),
          style: textTheme.labelSmall?.copyWith(
            color: colors.onSurfaceVariant,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        // FittedBox: a big amount shrinks instead of overflowing.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            formatTaka(summary.costBdt),
            style: textTheme.displayLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          [
            'spent on ${formatKwh(summary.kWh)}',
            if (average != null) '${formatTaka(average)} per kWh',
          ].join(' · '),
          style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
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
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.stationName,
                    // Serif title (Playfair, from the theme's headline*).
                    style: textTheme.headlineSmall?.copyWith(
                      fontSize: textTheme.titleMedium?.fontSize,
                    ),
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
          icon: const Icon(AppIcons.add),
          label: const Text('Log a session'),
        ),
      ],
    );
  }
}
