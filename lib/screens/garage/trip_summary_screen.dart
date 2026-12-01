import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/trips_provider.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../utils/number_format.dart';
import '../../widgets/glass_panel.dart';
import '../../widgets/route_map.dart';
import '../../widgets/motion.dart';

/// Garage → Trips → one trip: the route, distance, time and average speed.
/// Also shown right after you end a live trip.
class TripSummaryScreen extends ConsumerWidget {
  const TripSummaryScreen({super.key, required this.tripId});

  /// From the path: `/garage/trips/:tripId`
  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = ref.watch(
      tripsProvider.select(
        (trips) => trips.where((t) => t.id == tripId).firstOrNull,
      ),
    );
    if (trip == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This trip no longer exists.')),
      );
    }

    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Trip summary')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.bottomClearance,
        ),
        children: staggered([
          ClipRSuperellipse(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: SizedBox(height: 260, child: RouteMap(route: trip.route)),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            '${formatDayShort(trip.startedAt)} · '
            '${formatTime(trip.startedAt)} – ${formatTime(trip.endedAt)}',
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TripStatsPanel(
            distanceKm: trip.distanceKm,
            duration: trip.duration,
            averageSpeedKmh: trip.averageSpeedKmh,
          ),
          if (trip.route.length < 2) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'No route recorded: the phone had no GPS fix, '
              'or the car hardly moved.',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

/// Distance · Time · Avg speed, side by side. Used live and in the summary.
class TripStatsPanel extends StatelessWidget {
  const TripStatsPanel({
    super.key,
    required this.distanceKm,
    required this.averageSpeedKmh,
    this.duration,
    this.clock,
  });

  final double distanceKm;
  final double averageSpeedKmh;

  /// Shown as "45 min" (summary)...
  final Duration? duration;

  /// ...or as a running clock "12:34" (live trip).
  final Duration? clock;

  @override
  Widget build(BuildContext context) {
    final time = clock != null
        ? formatClock(clock!)
        : formatDuration(duration ?? Duration.zero);

    return GlassPanel(
      child: Row(
        children: [
          _Stat(value: formatKm(distanceKm), label: 'Distance'),
          _Stat(value: time, label: 'Time'),
          _Stat(
            value: '${formatNumber(averageSpeedKmh)} km/h',
            label: 'Avg speed',
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          FittedBox(child: Text(value, style: textTheme.titleLarge)),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
