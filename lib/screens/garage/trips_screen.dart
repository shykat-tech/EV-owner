import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/trip.dart';
import '../../providers/trips_provider.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../utils/number_format.dart';
import '../../widgets/glass_panel.dart';
import '../../widgets/section_label.dart';
import 'live_trip_screen.dart';
import '../../theme/app_icons.dart';
import '../../widgets/motion.dart';

/// Garage → Trips: total km, Start a trip (or return to the live one),
/// and every trip, newest first. Swipe a trip to delete it.
class TripsScreen extends ConsumerWidget {
  const TripsScreen({super.key});

  static const path = '/garage/trips';
  static String tripPath(String tripId) => '/garage/trips/$tripId';

  Future<void> _startTrip(BuildContext context, WidgetRef ref) async {
    HapticFeedback.mediumImpact();
    final started = await ref.read(liveTripProvider.notifier).start();
    if (!context.mounted) return;
    if (started) {
      context.go(LiveTripScreen.path);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Turn on location and allow EV Club to record trips.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trips = ref.watch(tripsProvider);
    final totals = ref.watch(tripTotalsProvider);
    final live = ref.watch(liveTripProvider);
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Trips')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.bottomClearance,
        ),
        children: staggered([
          GlassPanel(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatKm(totals.km),
                        style: textTheme.headlineMedium,
                      ),
                      Text(
                        'driven in ${totals.trips} '
                        '${totals.trips == 1 ? 'trip' : 'trips'}',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(AppIcons.route, size: 40, color: colors.primary),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (live != null)
            FilledButton.icon(
              onPressed: () => context.go(LiveTripScreen.path),
              icon: const Icon(AppIcons.navigation),
              label: Text('Trip in progress · ${formatKm(live.distanceKm)}'),
            )
          else
            FilledButton.icon(
              onPressed: () => _startTrip(context, ref),
              icon: const Icon(AppIcons.play),
              label: const Text('Start a trip'),
            ),
          const SizedBox(height: AppSpacing.lg),
          if (trips.isEmpty)
            Text(
              'No trips yet. Press Start when you set off, and End when '
              'you arrive. We record the route with your phone\'s GPS.',
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            )
          else ...[
            const SectionLabel('Your trips'),
            for (final trip in trips)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Dismissible(
                  key: ValueKey(trip.id),
                  direction: DismissDirection.endToStart,
                  onDismissed: (_) => _delete(context, ref, trip),
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: AppSpacing.lg),
                    child: Icon(AppIcons.delete, color: colors.error),
                  ),
                  child: _TripRow(
                    trip: trip,
                    onTap: () => context.go(tripPath(trip.id)),
                  ),
                ),
              ),
          ],
        ]),
      ),
    );
  }

  void _delete(BuildContext context, WidgetRef ref, Trip trip) {
    final notifier = ref.read(tripsProvider.notifier);
    notifier.remove(trip.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Trip deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => notifier.add(trip),
        ),
      ),
    );
  }
}

class _TripRow extends StatelessWidget {
  const _TripRow({required this.trip, required this.onTap});

  final Trip trip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return GlassPanel(
      onTap: onTap,
      child: Row(
        children: [
          Icon(AppIcons.route, color: colors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${formatDayShort(trip.startedAt)} · '
                  '${formatTime(trip.startedAt)}',
                  style: textTheme.titleSmall,
                ),
                Text(
                  '${formatDuration(trip.duration)} · '
                  '${formatNumber(trip.averageSpeedKmh)} km/h avg',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(formatKm(trip.distanceKm), style: textTheme.titleMedium),
        ],
      ),
    );
  }
}
