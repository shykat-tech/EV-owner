import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import '../data/charging_stations.dart';

/// What kind of stop the planner put on the route.
enum StopKind {
  charger, // a public charger near the route
  portable, // no charger in reach: your own charger, slowly
}

/// One charging stop on a planned trip.
class PlanStop {
  const PlanStop({
    required this.kind,
    required this.alongKm,
    required this.arrivePercent,
    required this.leavePercent,
    required this.chargeTime,
    this.station,
  });

  final StopKind kind;
  final ChargingStation? station; // null for a portable stop

  /// How far into the trip the stop is.
  final double alongKm;

  final double arrivePercent;
  final double leavePercent;
  final Duration chargeTime;

  LatLng? get point =>
      station == null ? null : LatLng(station!.latitude, station!.longitude);
}

/// A charger that's close to the route, and where along it.
class StationOnRoute {
  const StationOnRoute(this.station, this.alongKm);

  final ChargingStation station;
  final double alongKm;
}

/// The planned trip: the road, the stops, and when you'll get there.
class TripPlan {
  const TripPlan({
    required this.route,
    required this.distanceKm,
    required this.driveTime,
    required this.stops,
    required this.stationsOnRoute,
    required this.startPercent,
    required this.arrivePercent,
    required this.leaveAt,
    required this.approximate,
    this.startNote,
  });

  final List<LatLng> route;
  final double distanceKm;
  final Duration driveTime;
  final List<PlanStop> stops;

  /// Every charger near the route (stops or not), for the map.
  final List<StationOnRoute> stationsOnRoute;

  final double startPercent;
  final double arrivePercent;
  final DateTime leaveAt;
  final bool approximate;

  /// Why the trip starts from central Dhaka instead of where you are
  /// (location off, or outside Bangladesh); null = from your location.
  final String? startNote;

  Duration get chargeTime =>
      stops.fold(Duration.zero, (total, stop) => total + stop.chargeTime);

  DateTime get arriveAt => leaveAt.add(driveTime + chargeTime);

  bool get needsPortableCharger =>
      stops.any((stop) => stop.kind == StopKind.portable);
}

/// Works out where to charge. Plain maths, no widgets: easy to test.
///
/// The rules (like a careful driver):
/// - never plan to arrive anywhere below [reservePercent];
/// - fast-charge to [chargeToPercent] (charging slows down after 80%);
/// - drive as far as is safe, then stop at the LAST charger before that
///   point (fewer stops);
/// - no charger in reach: a "portable" stop, charging slowly from a
///   normal socket with the owner's own charger.
abstract final class TripPlanner {
  static const reservePercent = 15.0;
  static const chargeToPercent = 80.0;

  /// Chargers further than this from the road aren't "on the route".
  static const nearRouteKm = 5.0;

  /// Real charging averages less than the charger's peak power.
  static const chargingEfficiency = 0.8;

  /// A portable charger on a normal 230 V socket: about 2.3 kW.
  static const portableKw = 2.3;

  static TripPlan plan({
    required List<LatLng> route,
    required double distanceKm,
    required Duration driveTime,
    required List<ChargingStation> stations,
    required double rangeKm,
    required double batteryKwh,
    required double maxDcKw,
    required double startPercent,
    required DateTime leaveAt,
    bool approximate = false,
    String? startNote,
  }) {
    final onRoute = stationsAlong(route, distanceKm, stations);
    final kmPerPercent = rangeKm / 100;

    final stops = <PlanStop>[];
    var position = 0.0; // km into the trip
    var percent = startPercent;

    // At most 20 stops: a safety net so a bad input can't loop forever.
    while (stops.length < 20) {
      final reach = position + (percent - reservePercent) * kmPerPercent;
      if (reach >= distanceKm) break; // we make it

      // The last charger we can reach, ahead of us.
      StationOnRoute? next;
      for (final candidate in onRoute) {
        if (candidate.alongKm > position + 1 && candidate.alongKm <= reach) {
          next = candidate;
        }
      }

      final PlanStop stop;
      if (next != null) {
        final arrive = percent - (next.alongKm - position) / kmPerPercent;
        final kw =
            math.min(next.station.powerKw.toDouble(), maxDcKw) *
            chargingEfficiency;
        stop = PlanStop(
          kind: StopKind.charger,
          station: next.station,
          alongKm: next.alongKm,
          arrivePercent: arrive,
          leavePercent: chargeToPercent,
          chargeTime: _chargeTime(arrive, batteryKwh, kw),
        );
      } else {
        // Nothing in reach: charge with your own charger where the
        // battery reaches the reserve.
        stop = PlanStop(
          kind: StopKind.portable,
          alongKm: math.max(reach, position + 1),
          arrivePercent: reservePercent,
          leavePercent: chargeToPercent,
          chargeTime: _chargeTime(reservePercent, batteryKwh, portableKw),
        );
      }
      stops.add(stop);
      position = stop.alongKm;
      percent = chargeToPercent;
    }

    return TripPlan(
      route: route,
      distanceKm: distanceKm,
      driveTime: driveTime,
      stops: stops,
      stationsOnRoute: onRoute,
      startPercent: startPercent,
      // Never below 0: an impossible trip can't "arrive with −1193%".
      arrivePercent: math.max(
        0,
        percent - (distanceKm - position) / kmPerPercent,
      ),
      leaveAt: leaveAt,
      approximate: approximate,
      startNote: startNote,
    );
  }

  /// Time to charge from [fromPercent] to [chargeToPercent] at [kw].
  static Duration _chargeTime(
    double fromPercent,
    double batteryKwh,
    double kw,
  ) {
    final kwh = (chargeToPercent - fromPercent) / 100 * batteryKwh;
    return Duration(minutes: (kwh / kw * 60).round());
  }

  /// The chargers within [nearRouteKm] of the route, with how far along
  /// the route each one is, in order. The route's own length is scaled to
  /// [distanceKm] (the road distance from the routing server).
  static List<StationOnRoute> stationsAlong(
    List<LatLng> route,
    double distanceKm,
    List<ChargingStation> stations,
  ) {
    if (route.length < 2) return const [];
    const distance = Distance(roundResult: false);
    double km(LatLng a, LatLng b) => distance.as(LengthUnit.Kilometer, a, b);

    // Cumulative km at each point of the route.
    final along = <double>[0];
    for (var i = 1; i < route.length; i++) {
      along.add(along.last + km(route[i - 1], route[i]));
    }
    final scale = along.last == 0 ? 1.0 : distanceKm / along.last;

    final found = <StationOnRoute>[];
    for (final station in stations) {
      final at = LatLng(station.latitude, station.longitude);
      var best = double.infinity;
      var bestAlong = 0.0;
      for (var i = 0; i < route.length; i++) {
        final d = km(at, route[i]);
        if (d < best) {
          best = d;
          bestAlong = along[i];
        }
      }
      if (best <= nearRouteKm) {
        found.add(StationOnRoute(station, bestAlong * scale));
      }
    }
    return found..sort((a, b) => a.alongKm.compareTo(b.alongKm));
  }
}
