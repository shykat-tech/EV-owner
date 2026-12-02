import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../models/trip_plan.dart';
import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import 'dark_map.dart';

/// The planned route on the dark map, cinematic: the faint road first,
/// then the route draws itself from start to finish with a glowing head.
/// Chargers near the road pop in as the line reaches them; the ones
/// you'll stop at are bright, with a white ring.
class PlannedRouteMap extends StatefulWidget {
  const PlannedRouteMap({
    super.key,
    required this.plan,
    this.fitPadding = const EdgeInsets.all(AppSpacing.xxl),
    this.creditAlignment = Alignment.bottomRight,
    this.showCredit = true,
  });

  final TripPlan plan;

  /// Room around the route when the camera frames it (e.g. a big bottom
  /// padding when a panel covers the lower part of the map).
  final EdgeInsets fitPadding;

  final Alignment creditAlignment;

  /// False when the screen places the © OpenStreetMap label itself.
  final bool showCredit;

  @override
  State<PlannedRouteMap> createState() => _PlannedRouteMapState();
}

class _PlannedRouteMapState extends State<PlannedRouteMap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOutCubic,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// The part of the route drawn so far (at least the first 2 points).
  List<LatLng> _drawn(List<LatLng> route) {
    final count = math.max(2, (route.length * _progress.value).ceil());
    return route.sublist(0, math.min(count, route.length));
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final route = plan.route;
    final stopStations = {for (final s in plan.stops) s.station};

    return FlutterMap(
      options: MapOptions(
        initialCameraFit: CameraFit.coordinates(
          coordinates: route,
          padding: widget.fitPadding,
        ),
      ),
      children: [
        const DarkTileLayer(),
        // Only the route and markers rebuild on each frame, not the tiles.
        // Each layer gets its own AnimatedBuilder, so it stays a direct
        // child of the map (flutter_map lays its layers out itself).
        AnimatedBuilder(
          animation: _progress,
          builder: (context, _) {
            final drawn = _drawn(route);
            return PolylineLayer(
              polylines: [
                // The road still to come: faint.
                Polyline(
                  points: route,
                  strokeWidth: 4.5,
                  color: AppColors.circuitGhost,
                ),
                // The glow under the drawn part, then the line itself.
                Polyline(
                  points: drawn,
                  strokeWidth: 14,
                  color: AppColors.sector1.withValues(alpha: 0.14),
                ),
                Polyline(
                  points: drawn,
                  strokeWidth: 4.5,
                  color: AppColors.sector1,
                ),
              ],
            );
          },
        ),
        AnimatedBuilder(
          animation: _progress,
          builder: (context, _) {
            final t = _progress.value;
            final reachedKm = plan.distanceKm * t;
            return MarkerLayer(
              markers: [
                for (final s in plan.stationsOnRoute)
                  Marker(
                    point: LatLng(s.station.latitude, s.station.longitude),
                    width: 34,
                    height: 34,
                    child: AnimatedScale(
                      // Pops in (with a little overshoot) once reached.
                      scale: reachedKm >= s.alongKm ? 1 : 0,
                      duration: AppMotion.standard,
                      curve: AppMotion.spring,
                      child: _ChargerPin(
                        isStop: stopStations.contains(s.station),
                      ),
                    ),
                  ),
                Marker(
                  point: route.first,
                  width: 16,
                  height: 16,
                  child: const _StartDot(),
                ),
                if (t >= 1)
                  Marker(
                    point: route.last,
                    width: 30,
                    height: 30,
                    child: const Icon(
                      AppIcons.place,
                      color: AppColors.sector1,
                      size: 30,
                    ),
                  )
                else
                  // The glowing head while it draws.
                  Marker(
                    point: _drawn(route).last,
                    width: 26,
                    height: 26,
                    child: const _Head(),
                  ),
              ],
            );
          },
        ),
        // Below the status bar when it's at the top.
        if (widget.showCredit)
          SafeArea(child: MapCredit(alignment: widget.creditAlignment)),
      ],
    );
  }
}

/// A charger on the map: a dark circle with a bolt; a planned stop is
/// bright with a white ring.
class _ChargerPin extends StatelessWidget {
  const _ChargerPin({required this.isStop});

  final bool isStop;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.all(isStop ? 0 : 5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isStop ? AppColors.accent : AppColors.surfaceHigh,
        border: Border.all(
          color: isStop ? AppColors.sector1 : AppColors.glassBorder,
          width: isStop ? 2.5 : 1,
        ),
      ),
      child: Icon(
        AppIcons.chargingFill,
        size: isStop ? 16 : 12,
        color: isStop ? AppColors.onAccent : AppColors.textSecondary,
      ),
    );
  }
}

class _StartDot extends StatelessWidget {
  const _StartDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.accent,
        border: Border.all(color: AppColors.background, width: 3),
      ),
    );
  }
}

class _Head extends StatelessWidget {
  const _Head();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.sector1.withValues(alpha: 0.25),
      ),
      child: Center(
        child: Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.sector1,
          ),
        ),
      ),
    );
  }
}
