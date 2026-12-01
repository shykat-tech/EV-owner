import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/trips_provider.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../utils/number_format.dart';
import '../../widgets/route_map.dart';
import 'trips_screen.dart';
import '../../theme/app_icons.dart';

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

    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final topInset = MediaQuery.paddingOf(context).top + kToolbarHeight;

    return Scaffold(
      // Cinematic: the map fills the whole screen, even behind the app bar.
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Live trip'),
        backgroundColor: Colors.transparent,
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: RouteMap(route: live.route, controller: _mapController),
          ),
          // Dark fades at the top and bottom so the text stays readable.
          // IgnorePointer: touches pass through to the map below.
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      colors.surface.withValues(alpha: 0.9),
                      colors.surface.withValues(alpha: 0),
                      colors.surface.withValues(alpha: 0),
                      colors.surface.withValues(alpha: 0.95),
                    ],
                    stops: const [0, 0.35, 0.55, 0.85],
                  ),
                ),
              ),
            ),
          ),
          // Top: "● RECORDING" and the big serif clock.
          Positioned(
            top: topInset,
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            child: IgnorePointer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    live.route.isEmpty ? '● WAITING FOR GPS…' : '● RECORDING',
                    style: textTheme.labelSmall?.copyWith(
                      color: colors.primary,
                      letterSpacing: 2,
                    ),
                  ),
                  _EverySecond(
                    builder: (context) => Text(
                      formatClock(DateTime.now().difference(live.startedAt)),
                      style: textTheme.displayLarge,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Bottom: distance, average speed, and the End button.
          Positioned(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            bottom: AppSpacing.bottomClearance,
            child: Row(
              children: [
                _BigStat(
                  value: formatNumber(live.distanceKm, decimals: 1),
                  label: 'km',
                ),
                const SizedBox(width: AppSpacing.xl),
                _EverySecond(
                  builder: (context) {
                    final hours =
                        DateTime.now().difference(live.startedAt).inSeconds /
                        3600;
                    final speed = hours == 0 ? 0 : live.distanceKm / hours;
                    return _BigStat(
                      value: formatNumber(speed),
                      label: 'km/h avg',
                    );
                  },
                ),
                const Spacer(),
                // White, not red: red is kept for SOS, which sits nearby.
                IconButton.filled(
                  tooltip: 'End trip',
                  onPressed: _ending ? null : _endTrip,
                  iconSize: AppSpacing.xl,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  style: IconButton.styleFrom(
                    backgroundColor: colors.onSurface,
                    foregroundColor: colors.surface,
                  ),
                  icon: const Icon(AppIcons.stop),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A serif number with a small label under it ("12.4" / "km").
class _BigStat extends StatelessWidget {
  const _BigStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value, style: textTheme.headlineMedium),
        Text(
          label.toUpperCase(),
          style: textTheme.labelSmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }
}

/// Rebuilds [builder] once a second, so clocks move (like setInterval).
class _EverySecond extends StatefulWidget {
  const _EverySecond({required this.builder});

  final WidgetBuilder builder;

  @override
  State<_EverySecond> createState() => _EverySecondState();
}

class _EverySecondState extends State<_EverySecond> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel(); // like clearInterval in a useEffect cleanup
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
