import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'package:ev_club/data/demo_trips.dart';
import 'package:ev_club/models/trip.dart';
import 'package:ev_club/models/trip_telemetry.dart';
import 'package:ev_club/widgets/circuit_view.dart';

/// A straight drive north: [points] points 0.01° apart (≈ 1.1 km each),
/// one every [secondsApart] seconds.
Trip straightNorth({int points = 10, int secondsApart = 66}) {
  final start = DateTime(2026, 12, 1, 18, 30);
  return Trip(
    id: 't',
    startedAt: start,
    endedAt: start.add(Duration(seconds: secondsApart * (points - 1))),
    distanceKm: 0.0,
    route: [for (var i = 0; i < points; i++) LatLng(23.70 + i * 0.01, 90.40)],
    times: [
      for (var i = 0; i < points; i++)
        start.add(Duration(seconds: secondsApart * i)),
    ],
  );
}

void main() {
  group('Trip', () {
    test('times survive saving and loading', () {
      final trip = straightNorth(points: 3);
      final loaded = Trip.fromJson(trip.toJson());
      expect(loaded.times, trip.times);
    });

    test('trips saved before times existed still load', () {
      final json = straightNorth(points: 3).toJson()..remove('times');
      expect(Trip.fromJson(json).times, isNull);
    });

    test('is named after the time of day, or "Road trip" when long', () {
      expect(straightNorth().title, 'Evening drive');
      final long = Trip(
        id: 'l',
        startedAt: DateTime(2026, 12, 1, 7),
        endedAt: DateTime(2026, 12, 1, 13),
        distanceKm: 400,
        route: const [],
      );
      expect(long.title, 'Road trip');
    });
  });

  group('TripTelemetry', () {
    test('needs a time for every point', () {
      final noTimes = Trip(
        id: 'x',
        startedAt: DateTime(2026),
        endedAt: DateTime(2026),
        distanceKm: 1,
        route: straightNorth().route,
      );
      expect(TripTelemetry.of(noTimes), isNull);
    });

    test('a steady drive: equal sectors and a steady speed', () {
      // ≈ 1.11 km every 66 s ≈ 60.6 km/h.
      final telemetry = TripTelemetry.of(straightNorth())!;
      expect(telemetry.topSpeedKmh, closeTo(60.6, 0.5));
      expect(telemetry.sectors, hasLength(3));
      final seconds = [for (final s in telemetry.sectors) s.duration.inSeconds];
      expect(seconds[0], closeTo(seconds[1], 1));
      expect(seconds[1], closeTo(seconds[2], 1));
      expect(telemetry.sectors.first.averageSpeedKmh, closeTo(60.6, 0.5));
    });
  });

  test('A route that never moved is not drawable', () {
    const spot = LatLng(23.79, 90.40);
    expect(CircuitGeometry.isDrawable(const []), isFalse);
    expect(CircuitGeometry.isDrawable(const [spot, spot, spot]), isFalse);
    // ~11 m of GPS jitter: still "didn't move".
    expect(
      CircuitGeometry.isDrawable(const [spot, LatLng(23.7901, 90.40)]),
      isFalse,
    );
    expect(CircuitGeometry.isDrawable(straightNorth().route), isTrue);
  });

  group('CircuitGeometry.fit', () {
    const size = Size(300, 150);

    test('stays inside the box, padding included', () {
      final points = CircuitGeometry.fit(straightNorth().route, size);
      for (final p in points) {
        expect(p.dx, inInclusiveRange(16 - 0.001, 284 + 0.001));
        expect(p.dy, inInclusiveRange(16 - 0.001, 134 + 0.001));
      }
    });

    test('a drive north is turned to run left → right, start on the left', () {
      final points = CircuitGeometry.fit(straightNorth().route, size);
      expect(points.first.dx, lessThan(points.last.dx));
      // Lying flat: it uses the box's width, not its height.
      expect((points.last.dx - points.first.dx).abs(), greaterThan(200));
    });
  });

  test('Demo trips have routes, times and telemetry', () {
    final trips = DemoTrips.forAccount('+8801712345678', DateTime(2026, 12, 2));
    expect(trips, hasLength(4));
    for (final trip in trips) {
      expect(trip.times, hasLength(trip.route.length));
      expect(TripTelemetry.of(trip), isNotNull);
      expect(trip.endedAt.isAfter(trip.startedAt), isTrue);
    }
    // Dhaka → Padma Bridge is a proper run.
    expect(trips.last.distanceKm, greaterThan(30));
  });
}
