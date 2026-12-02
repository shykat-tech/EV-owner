import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import '../models/trip.dart';

/// Past trips for the demo accounts, written at sign-in, so the trip list
/// has something to show. The routes are hand-drawn approximations of real
/// roads around Dhaka (fine for a prototype); the timings are generated:
/// slow at the start and end, the speed rising and falling on the way.
class DemoTrips {
  DemoTrips._();

  // --- Routes (waypoints; the generator fills in the points between) ---

  static const _hatirjheelLap = [
    LatLng(23.7488, 90.4069),
    LatLng(23.7522, 90.4021),
    LatLng(23.7566, 90.3999),
    LatLng(23.7610, 90.4012),
    LatLng(23.7648, 90.4053),
    LatLng(23.7672, 90.4108),
    LatLng(23.7655, 90.4160),
    LatLng(23.7612, 90.4182),
    LatLng(23.7566, 90.4170),
    LatLng(23.7530, 90.4138),
    LatLng(23.7499, 90.4105),
    LatLng(23.7488, 90.4069),
  ];

  static const _gulshanToUttara = [
    LatLng(23.7925, 90.4078),
    LatLng(23.7990, 90.4110),
    LatLng(23.8090, 90.4130),
    LatLng(23.8220, 90.4120),
    LatLng(23.8350, 90.4100),
    LatLng(23.8510, 90.4080),
    LatLng(23.8640, 90.4000),
    LatLng(23.8740, 90.3980),
  ];

  static const _uttaraToGazipur = [
    LatLng(23.8740, 90.3980),
    LatLng(23.8900, 90.3990),
    LatLng(23.9100, 90.4000),
    LatLng(23.9300, 90.4060),
    LatLng(23.9550, 90.4150),
    LatLng(23.9800, 90.4220),
    LatLng(23.9999, 90.4203),
  ];

  static const _dhakaToPadma = [
    LatLng(23.7105, 90.4345),
    LatLng(23.6800, 90.4300),
    LatLng(23.6400, 90.4150),
    LatLng(23.6000, 90.3950),
    LatLng(23.5500, 90.3700),
    LatLng(23.5000, 90.3400),
    LatLng(23.4700, 90.3200),
    LatLng(23.4450, 90.2650),
  ];

  static const _dhakaToCoxsBazar = [
    LatLng(23.7105, 90.4345),
    LatLng(23.6200, 90.5600),
    LatLng(23.4607, 91.1809),
    LatLng(23.2500, 91.3100),
    LatLng(23.0159, 91.3976),
    LatLng(22.7500, 91.5400),
    LatLng(22.3569, 91.7832),
    LatLng(22.1500, 91.9700),
    LatLng(21.9800, 92.1000),
    LatLng(21.7700, 92.0800),
    LatLng(21.4272, 92.0058),
  ];

  /// The demo trips of the account with this [phone], dated back from
  /// [now]. Days chosen to fall on each account's streak days.
  static List<Trip> forAccount(String phone, DateTime now) {
    DateTime at(int daysAgo, int hour, int minute) =>
        DateTime(now.year, now.month, now.day - daysAgo, hour, minute);

    return switch (phone) {
      '+8801712345678' => [
        _trip('r1', [..._hatirjheelLap, ..._hatirjheelLap], at(1, 18, 40), 32),
        _trip('r2', _gulshanToUttara, at(3, 8, 15), 30),
        _trip(
          'r3',
          [..._gulshanToUttara, ..._uttaraToGazipur],
          at(9, 16, 30),
          42,
        ),
        _trip('r4', _dhakaToPadma, at(12, 7, 10), 68),
      ],
      '+8801812345678' => [
        _trip('n1', _hatirjheelLap, at(1, 19, 5), 30),
        _trip('n2', _gulshanToUttara, at(4, 8, 30), 28),
        _trip('n3', _dhakaToCoxsBazar, at(20, 6, 0), 64),
      ],
      '+8801912345678' => [_trip('t1', _hatirjheelLap, at(2, 17, 50), 30)],
      _ => samples(now), // any other account
    };
  }

  /// Five sample drives for any account (Trips → "Add sample trips"):
  /// a lake loop, a city run, a suburb run, the Padma Bridge road and a
  /// long road trip to Cox's Bazar, all with full telemetry.
  static List<Trip> samples(DateTime now) {
    DateTime at(int daysAgo, int hour, int minute) =>
        DateTime(now.year, now.month, now.day - daysAgo, hour, minute);
    return [
      _trip('s1', [..._hatirjheelLap, ..._hatirjheelLap], at(1, 18, 40), 32),
      _trip('s2', _gulshanToUttara, at(2, 8, 15), 30),
      _trip(
        's3',
        [..._gulshanToUttara, ..._uttaraToGazipur],
        at(4, 16, 30),
        42,
      ),
      _trip('s4', _dhakaToPadma, at(6, 7, 10), 68),
      _trip('s5', _dhakaToCoxsBazar, at(12, 6, 0), 64),
    ];
  }

  /// Builds a trip along [waypoints] starting at [start], cruising at
  /// about [cruiseKmh].
  static Trip _trip(
    String id,
    List<LatLng> waypoints,
    DateTime start,
    double cruiseKmh,
  ) {
    const distance = Distance(roundResult: false);
    double km(LatLng a, LatLng b) => distance.as(LengthUnit.Meter, a, b) / 1000;

    var total = 0.0;
    for (var i = 1; i < waypoints.length; i++) {
      total += km(waypoints[i - 1], waypoints[i]);
    }

    // 1. Fill in points every [step] km along the waypoints (~160 points).
    final step = total / 160;
    final route = <LatLng>[waypoints.first];
    for (var i = 1; i < waypoints.length; i++) {
      final a = waypoints[i - 1], b = waypoints[i];
      final parts = math.max(1, (km(a, b) / step).round());
      for (var p = 1; p <= parts; p++) {
        final t = p / parts;
        route.add(
          LatLng(
            a.latitude + (b.latitude - a.latitude) * t,
            a.longitude + (b.longitude - a.longitude) * t,
          ),
        );
      }
    }

    // 2. A time for every point: speed varies like real traffic, and
    //    ramps up after the start and down before the end.
    final times = <DateTime>[start];
    var along = 0.0;
    var clock = start;
    for (var i = 1; i < route.length; i++) {
      final stepKm = km(route[i - 1], route[i]);
      along += stepKm;
      final f = along / total; // 0 → 1 through the trip
      final traffic = 0.72 + 0.28 * math.sin(f * math.pi * 6 + 1);
      final ramp = (math.min(f, 1 - f) * 10).clamp(0.3, 1.0);
      final kmh = cruiseKmh * traffic * ramp;
      clock = clock.add(
        Duration(milliseconds: (stepKm / kmh * 3600000).round()),
      );
      times.add(clock);
    }

    return Trip(
      id: 'demo-$id',
      startedAt: start,
      endedAt: clock,
      distanceKm: total,
      route: route,
      times: times,
    );
  }
}
