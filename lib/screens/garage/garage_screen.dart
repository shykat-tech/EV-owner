import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/charging_provider.dart';
import '../../providers/documents_provider.dart';
import '../../providers/trips_provider.dart';
import '../../theme/app_spacing.dart';
import '../../utils/number_format.dart';
import '../../widgets/glass_panel.dart';
import '../../data/charging_stations.dart';
import 'charging_log_screen.dart';
import 'charging_map_screen.dart';
import 'live_trip_screen.dart';
import 'trips_screen.dart';

/// Garage tab: a hub with one row per area, each showing a live summary.
class GarageScreen extends ConsumerWidget {
  const GarageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documents = ref.watch(documentsProvider);
    final thisMonth = ref.watch(thisMonthChargingProvider);
    final tripTotals = ref.watch(tripTotalsProvider);
    final live = ref.watch(liveTripProvider);
    final today = DateTime.now();

    final documentsSubtitle = documents.isEmpty
        ? 'Add your tax token, insurance and more'
        : '${documents.length} saved · next: '
              '${documents.first.type.label}, '
              '${documents.first.describe(today).toLowerCase()}';

    return Scaffold(
      appBar: AppBar(title: const Text('Garage')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.bottomClearance,
        ),
        children: [
          _HubRow(
            icon: Icons.folder_outlined,
            title: 'Documents',
            subtitle: documentsSubtitle,
            onTap: () => context.go('/garage/documents'),
          ),
          const SizedBox(height: AppSpacing.sm),
          _HubRow(
            icon: Icons.ev_station_outlined,
            title: 'Charging log',
            subtitle: thisMonth.sessions == 0
                ? 'Log your charges to track kWh and cost'
                : 'This month: ${formatKwh(thisMonth.kWh)} · '
                      '${formatTaka(thisMonth.costBdt)}',
            onTap: () => context.go(ChargingLogScreen.path),
          ),
          const SizedBox(height: AppSpacing.sm),
          _HubRow(
            icon: Icons.map_outlined,
            title: 'Charging map',
            subtitle: '${DhakaStations.all.length} stations around Dhaka',
            onTap: () => context.go(ChargingMapScreen.path),
          ),
          const SizedBox(height: AppSpacing.sm),
          _HubRow(
            icon: Icons.route_outlined,
            title: 'Trips',
            subtitle: live != null
                ? 'Trip in progress · ${formatKm(live.distanceKm)}'
                : tripTotals.trips == 0
                ? 'Record your drives with GPS'
                : '${formatKm(tripTotals.km)} in ${tripTotals.trips} trips',
            onTap: () => context.go(
              live != null ? LiveTripScreen.path : TripsScreen.path,
            ),
          ),
        ],
      ),
    );
  }
}

/// One hub row. Without [onTap] it's shown dimmed (not available yet).
class _HubRow extends StatelessWidget {
  const _HubRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final enabled = onTap != null;

    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: GlassPanel(
        onTap: onTap,
        child: Row(
          children: [
            Icon(icon, color: colors.primary),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.titleSmall),
                  Text(
                    subtitle,
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (enabled)
              Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
