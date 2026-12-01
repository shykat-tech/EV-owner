import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/trip.dart';
import '../../providers/trips_provider.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/route_map.dart';
import 'trip_summary_screen.dart';
import 'trips_screen.dart';

/// Garage → Trips → live trip: map following you, a running clock,
/// distance and average speed, and "End trip".
///
/// Stays inside the Garage tab, so the SOS button is always at hand.
class LiveTripScreen extends ConsumerStatefulWidget {
  const LiveTripScreen({super.key});

  static const path = '/garage/trips/live';

  @override
  ConsumerState<LiveTripScreen> createState() => _LiveTripScreenState();
}

class _LiveTripScreenState extends ConsumerState<LiveTripScreen> {
  /// Lets us move the map's camera from code (like a React ref).
  final _mapController = MapController();
  bool _ending = false;

  Future<void> _endTrip() async {
    setState(() => _ending = true);
    HapticFeedback.mediumImpact();
    final trip = await ref.read(liveTripProvider.notifier).end();
    if (!mounted) return;
    // Replace the live screen with the trip's summary.
    context.go(trip == null ? TripsScreen.path : TripsScreen.tripPath(trip.id));
  }

  @override
  Widget build(BuildContext context) {
    final live = ref.watch(liveTripProvider);

    // ref.listen: run code when a provider changes, without rebuilding
    // (like useEffect on that value). Here: follow the newest GPS point.
    ref.listen(liveTripProvider, (previous, next) {
      final point = next?.lastPoint;
      if (point != null && point != previous?.lastPoint) {
        _mapController.move(point, 16);
      }
    });

    if (live == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Live trip')),
        body: Center(
          child: Text(
            _ending ? 'Saving your trip…' : 'No trip is being recorded.',
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Live trip')),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.bottomClearance,
        ),
        child: Column(
          children: [
            // Expanded: the map takes all the height that's left.
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                child: _LiveMap(live: live, controller: _mapController),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _LiveStats(live: live),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _ending ? null : _endTrip,
                icon: const Icon(Icons.stop),
                label: const Text('End trip'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The live map, plus "Waiting for GPS…" until the first point arrives.
class _LiveMap extends StatelessWidget {
  const _LiveMap({required this.live, required this.controller});

  final LiveTrip live;
  final MapController controller;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        RouteMap(route: live.route, controller: controller),
        if (live.route.isEmpty)
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Chip(
                avatar: const Icon(Icons.gps_not_fixed, size: 18),
                label: const Text('Waiting for GPS…'),
              ),
            ),
          ),
      ],
    );
  }
}

/// Distance / clock / speed. The clock ticks every second by itself.
class _LiveStats extends StatefulWidget {
  const _LiveStats({required this.live});

  final LiveTrip live;

  @override
  State<_LiveStats> createState() => _LiveStatsState();
}

class _LiveStatsState extends State<_LiveStats> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    // Rebuild once a second so the clock moves (like setInterval).
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel(); // like clearInterval in a useEffect cleanup
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final elapsed = DateTime.now().difference(widget.live.startedAt);
    final hours = elapsed.inSeconds / 3600;
    return TripStatsPanel(
      distanceKm: widget.live.distanceKm,
      clock: elapsed,
      averageSpeedKmh: hours == 0 ? 0 : widget.live.distanceKm / hours,
    );
  }
}
