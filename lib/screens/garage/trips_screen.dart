import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/trip.dart';
import '../../models/trip_telemetry.dart';
import '../../data/demo_trips.dart';
import '../../providers/trips_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../utils/number_format.dart';
import '../../widgets/circuit_view.dart';
import '../../widgets/motion.dart';
import '../../widgets/speed_trace.dart';
import 'live_trip_screen.dart';

/// Garage → Trips: the season in three numbers, Start a trip (or back to
/// the live one), and every trip as an F1-style circuit card, newest
/// first. Tap a card to open it (one at a time); swipe it to delete.
class TripsScreen extends ConsumerStatefulWidget {
  const TripsScreen({super.key});

  static const path = '/garage/trips';
  static String tripPath(String tripId) => '/garage/trips/$tripId';

  @override
  ConsumerState<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends ConsumerState<TripsScreen> {
  /// The open card's trip id (null: all closed). Like an accordion.
  String? _openId;

  void _toggle(String id) {
    HapticFeedback.selectionClick();
    setState(() => _openId = _openId == id ? null : id);
  }

  Future<void> _startTrip() async {
    HapticFeedback.mediumImpact();
    final started = await ref.read(liveTripProvider.notifier).start();
    if (!mounted) return;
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

  /// Adds the sample drives (around Dhaka, with full telemetry). Skips
  /// any already added, so tapping twice doesn't duplicate them.
  Future<void> _addSamples() async {
    HapticFeedback.lightImpact();
    final have = {for (final t in ref.read(tripsProvider)) t.id};
    final samples = [
      for (final trip in DemoTrips.samples(DateTime.now()))
        if (!have.contains(trip.id)) trip,
    ];
    await ref.read(tripsProvider.notifier).addAll(samples);
  }

  void _delete(Trip trip) {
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

  @override
  Widget build(BuildContext context) {
    final trips = ref.watch(tripsProvider);
    final totals = ref.watch(tripTotalsProvider);
    final live = ref.watch(liveTripProvider);
    final textTheme = Theme.of(context).textTheme;
    final longest = trips.fold(
      0.0,
      (most, trip) => math.max(most, trip.distanceKm),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Trips')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.bottomClearance,
        ),
        children: [
          ...staggered([
            // The season, F1-style: three big numbers.
            Row(
              children: [
                Expanded(
                  child: _SeasonStat(
                    value: formatNumber(totals.km),
                    label: 'KM DRIVEN',
                  ),
                ),
                Expanded(
                  child: _SeasonStat(
                    value: '${totals.trips}',
                    label: totals.trips == 1 ? 'TRIP' : 'TRIPS',
                  ),
                ),
                Expanded(
                  child: _SeasonStat(
                    value: formatNumber(longest),
                    label: 'LONGEST KM',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            if (live != null)
              FilledButton.icon(
                onPressed: () => context.go(LiveTripScreen.path),
                icon: const Icon(AppIcons.navigation),
                label: Text('Trip in progress · ${formatKm(live.distanceKm)}'),
              )
            else
              FilledButton.icon(
                onPressed: _startTrip,
                icon: const Icon(AppIcons.play),
                label: const Text('Start a trip'),
              ),
            const SizedBox(height: AppSpacing.lg),
            if (trips.isEmpty)
              Text(
                'No trips yet. Press Start when you set off, and End when '
                'you arrive. Each trip is drawn here like a race circuit.',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            // Prototype: nothing drawable yet → offer sample drives, so
            // the circuit cards can be seen.
            if (!trips.any((t) => CircuitGeometry.isDrawable(t.route)))
              _SampleTripsCard(onAdd: _addSamples),
          ]),
          for (final trip in trips)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Dismissible(
                key: ValueKey(trip.id),
                direction: DismissDirection.endToStart,
                onDismissed: (_) => _delete(trip),
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: AppSpacing.lg),
                  child: const Icon(
                    AppIcons.delete,
                    color: AppColors.textPrimary,
                  ),
                ),
                child: _CircuitCard(
                  trip: trip,
                  open: _openId == trip.id,
                  onToggle: () => _toggle(trip.id),
                  onOpenMap: () => context.go(TripsScreen.tripPath(trip.id)),
                  onDelete: () => _delete(trip),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A big number over a small label in capitals.
class _SeasonStat extends StatelessWidget {
  const _SeasonStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w300,
          ),
        ),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            color: AppColors.textTertiary,
            letterSpacing: 1.4,
          ),
        ),
      ],
    );
  }
}

/// One trip as a circuit card. Closed: title, the circuit, three numbers.
/// Open: a bigger circuit that draws itself again, and the details below.
class _CircuitCard extends StatefulWidget {
  const _CircuitCard({
    required this.trip,
    required this.open,
    required this.onToggle,
    required this.onOpenMap,
    required this.onDelete,
  });

  final Trip trip;
  final bool open;
  final VoidCallback onToggle;
  final VoidCallback onOpenMap;
  final VoidCallback onDelete;

  @override
  State<_CircuitCard> createState() => _CircuitCardState();
}

class _CircuitCardState extends State<_CircuitCard> {
  int _replay = 0; // a new number = draw the circuit again

  @override
  void didUpdateWidget(_CircuitCard old) {
    super.didUpdateWidget(old);
    // Just opened: replay the drawing in the bigger frame.
    if (widget.open && !old.open) _replay++;
  }

  @override
  Widget build(BuildContext context) {
    final trip = widget.trip;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      clipBehavior: Clip.antiAlias, // keep the glow inside the corners
      decoration: ShapeDecoration(
        color: AppColors.surfaceHigh,
        shape: AppShapes.continuous(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Pressable(
            onTap: widget.onToggle,
            pressedScale: 0.98,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.md,
                    AppSpacing.md,
                    0,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(trip.title, style: textTheme.titleMedium),
                            Text(
                              '${formatDayShort(trip.startedAt)} · '
                                      '${formatTime(trip.startedAt)}'
                                  .toUpperCase(),
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.textTertiary,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // The chevron turns down when the card is open.
                      AnimatedRotation(
                        turns: widget.open ? 0.25 : 0,
                        duration: AppMotion.standard,
                        curve: AppMotion.ease,
                        child: const Icon(
                          AppIcons.chevronRight,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                // The circuit grows when the card opens.
                AnimatedContainer(
                  duration: AppMotion.slow,
                  curve: AppMotion.ease,
                  height: widget.open ? 230 : 150,
                  child: CircuitView(route: trip.route, replay: _replay),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    0,
                    AppSpacing.md,
                    AppSpacing.md,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _CardStat(
                          value: formatKm(trip.distanceKm),
                          label: 'DISTANCE',
                        ),
                      ),
                      Expanded(
                        child: _CardStat(
                          value: formatDuration(trip.duration),
                          label: 'TIME',
                        ),
                      ),
                      Expanded(
                        child: _CardStat(
                          value: '${formatNumber(trip.averageSpeedKmh)} km/h',
                          label: 'AVERAGE',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // AnimatedSize: the card grows/shrinks smoothly as the details
          // appear and disappear.
          AnimatedSize(
            duration: AppMotion.slow,
            curve: AppMotion.ease,
            alignment: Alignment.topCenter,
            child: widget.open
                ? _Details(
                    trip: trip,
                    onReplay: () => setState(() => _replay++),
                    onOpenMap: widget.onOpenMap,
                    onDelete: widget.onDelete,
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// A value over a small capital label (inside a card).
class _CardStat extends StatelessWidget {
  const _CardStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleSmall,
        ),
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            color: AppColors.textTertiary,
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }
}

/// What an open card shows: start → end, the telemetry (speed trace,
/// sectors, top speed) when the trip has it, and the actions.
class _Details extends StatelessWidget {
  const _Details({
    required this.trip,
    required this.onReplay,
    required this.onOpenMap,
    required this.onDelete,
  });

  final Trip trip;
  final VoidCallback onReplay;
  final VoidCallback onOpenMap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final telemetry = TripTelemetry.of(trip);
    final caps = textTheme.labelSmall?.copyWith(
      color: AppColors.textTertiary,
      letterSpacing: 1.4,
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.hairline, width: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${formatTime(trip.startedAt)}  →  ${formatTime(trip.endedAt)}',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          if (telemetry == null)
            Text(
              'Speed trace and sector times are recorded for trips from '
              'now on.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            )
          else ...[
            Text('SPEED', style: caps),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(height: 110, child: SpeedTrace(telemetry: telemetry)),
            const SizedBox(height: AppSpacing.md),
            Text('SECTORS', style: caps),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                for (final sector in telemetry.sectors)
                  Expanded(child: _SectorTile(sector: sector)),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              TextButton.icon(
                onPressed: onReplay,
                icon: const Icon(AppIcons.play, size: 18),
                label: const Text('Replay'),
              ),
              TextButton.icon(
                onPressed: onOpenMap,
                icon: const Icon(AppIcons.map, size: 18),
                label: const Text('Map'),
              ),
              const Spacer(),
              IconButton(
                onPressed: onDelete,
                tooltip: 'Delete trip',
                icon: const Icon(
                  AppIcons.delete,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One sector: its colour bar, name, time and average speed.
class _SectorTile extends StatelessWidget {
  const _SectorTile({required this.sector});

  final Sector sector;

  static const _colours = [
    AppColors.sector1,
    AppColors.sector2,
    AppColors.sector3,
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 3,
            decoration: BoxDecoration(
              color: _colours[sector.number - 1],
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('S${sector.number}', style: textTheme.labelSmall),
          Text(formatDuration(sector.duration), style: textTheme.titleSmall),
          Text(
            '${formatNumber(sector.averageSpeedKmh)} km/h',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// "No routes to show yet": offers sample drives (prototype only), with a
/// faint circuit drawn on the card as a hint of what's coming.
class _SampleTripsCard extends StatelessWidget {
  const _SampleTripsCard({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: AppShapes.frostedCard(),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(AppIcons.route, size: 28, color: AppColors.accentBlue),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('No routes to show yet', style: textTheme.titleSmall),
                  Text(
                    'Add a few sample drives around Dhaka to see them as '
                    'circuits.',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton(
                    onPressed: onAdd,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                    ),
                    child: const Text('Add sample trips'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
