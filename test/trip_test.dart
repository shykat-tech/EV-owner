import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:ev_club/models/trip.dart';
import 'package:ev_club/providers/location_provider.dart';
import 'package:ev_club/utils/date_format.dart';
import 'package:ev_club/utils/number_format.dart';

void main() {
  final trip = Trip(
    id: 't1',
    startedAt: DateTime(2026, 12, 1, 9, 0),
    endedAt: DateTime(2026, 12, 1, 9, 30),
    distanceKm: 12,
    route: const [LatLng(23.78, 90.40), LatLng(23.79, 90.41)],
  );

  test('Duration and average speed', () {
    expect(trip.duration, const Duration(minutes: 30));
    expect(trip.averageSpeedKmh, 24); // 12 km in half an hour
  });

  test('A trip survives a JSON round trip, route included', () {
    final copy = Trip.fromJson(trip.toJson());
    expect(copy.distanceKm, 12);
    expect(copy.route, trip.route);
    expect(copy.endedAt, trip.endedAt);
  });

  test('Formatting helpers', () {
    expect(formatClock(const Duration(seconds: 754)), '12:34');
    expect(formatClock(const Duration(seconds: 4354)), '1:12:34');
    expect(formatDuration(const Duration(seconds: 30)), '< 1 min');
    expect(formatDuration(const Duration(minutes: 65)), '1 h 05 min');
    expect(formatKm(12.44), '12.4 km');
    expect(formatKm(1240), '1,240 km');
  });

  test('distanceKm is not rounded (10 m steps must add up)', () {
    const a = LatLng(23.7800, 90.4000);
    const b = LatLng(23.7801, 90.4000); // ~11 m north
    expect(distanceKm(a, b), closeTo(0.011, 0.001));
  });
}
