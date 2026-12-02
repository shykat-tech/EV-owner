import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:ev_club/data/car_catalog.dart';
import 'package:ev_club/data/charging_stations.dart';
import 'package:ev_club/models/trip_plan.dart';
import 'package:ev_club/providers/plan_provider.dart';
import 'package:ev_club/services/route_service.dart';

/// A straight test road going east along latitude 23°, [km] long.
/// On it, longitude grows by about 1° per 102.4 km.
const _kmPerDegree = 102.37;
List<LatLng> road(double km) => [
  for (var i = 0; i <= 200; i++) LatLng(23, 90 + km / _kmPerDegree * i / 200),
];

/// A charger right on the test road, [km] from the start.
ChargingStation chargerAt(double km, {int powerKw = 120}) => ChargingStation(
  name: 'Charger at $km',
  area: 'Test',
  latitude: 23,
  longitude: 90 + km / _kmPerDegree,
  powerKw: powerKw,
);

TripPlan planOn({
  required double km,
  required List<ChargingStation> stations,
  double startPercent = 80,
}) {
  return TripPlanner.plan(
    route: road(km),
    distanceKm: km,
    driveTime: const Duration(hours: 7),
    stations: stations,
    rangeKm: 460, // BYD Seal
    batteryKwh: 82.5,
    maxDcKw: 150,
    startPercent: startPercent,
    leaveAt: DateTime(2026, 12, 2, 8),
  );
}

void main() {
  test('a short trip needs no charge', () {
    final plan = planOn(km: 120, stations: [chargerAt(60)]);
    expect(plan.stops, isEmpty);
    // 120 km of a 460 km range ≈ 26%: 80 → ~54.
    expect(plan.arrivePercent, closeTo(53.9, 0.5));
  });

  test('stops at the LAST charger in safe reach', () {
    // From 80% with a 15% reserve: 65% × 4.6 km = 299 km of safe reach.
    final plan = planOn(
      km: 400,
      stations: [chargerAt(100), chargerAt(250), chargerAt(350)],
    );
    expect(plan.stops, hasLength(1));
    final stop = plan.stops.single;
    expect(stop.station!.name, 'Charger at 250.0');
    expect(stop.alongKm, closeTo(250, 2));
    expect(stop.arrivePercent, closeTo(25.7, 0.6)); // 80 − 250/4.6
    // 54.3% of 82.5 kWh ≈ 44.8 kWh at 120 kW × 0.8 ≈ 28 minutes.
    expect(stop.chargeTime.inMinutes, closeTo(28, 1));
    expect(plan.arrivePercent, closeTo(47.4, 0.6)); // 80 − 150/4.6
  });

  test('never plans to arrive below the reserve', () {
    final plan = planOn(
      km: 700,
      stations: [
        chargerAt(200),
        chargerAt(290),
        chargerAt(480),
        chargerAt(560),
      ],
    );
    for (final stop in plan.stops) {
      expect(
        stop.arrivePercent,
        greaterThanOrEqualTo(TripPlanner.reservePercent - 0.01),
      );
    }
    expect(plan.arrivePercent, greaterThanOrEqualTo(15));
  });

  test('no charger in reach: a slow portable stop', () {
    final plan = planOn(km: 400, stations: const []);
    expect(plan.stops.first.kind, StopKind.portable);
    expect(plan.needsPortableCharger, isTrue);
    // 15% → 80% of 82.5 kWh on 2.3 kW: about 23 hours.
    expect(plan.stops.first.chargeTime.inHours, greaterThan(20));
  });

  test('chargers far from the road are left out', () {
    final farAway = ChargingStation(
      name: 'Far',
      area: 'Test',
      latitude: 23.2, // ~22 km north of the road
      longitude: 91,
      powerKw: 60,
    );
    final found = TripPlanner.stationsAlong(road(300), 300, [
      chargerAt(150),
      farAway,
    ]);
    expect(found.map((s) => s.station.name), ['Charger at 150.0']);
  });

  test('a slow charger is limited by the car, too', () {
    // Seal takes 150 kW; a 60 kW charger is the limit here.
    final fast = planOn(km: 400, stations: [chargerAt(250)]);
    final slow = planOn(km: 400, stations: [chargerAt(250, powerKw: 60)]);
    expect(
      slow.stops.single.chargeTime,
      greaterThan(fast.stops.single.chargeTime),
    );
  });

  test('the offline estimate is a straight line made 30% longer', () {
    final route = RouteService.estimate(
      const LatLng(23, 90),
      const LatLng(23, 91),
    );
    expect(route.approximate, isTrue);
    expect(route.distanceKm, closeTo(_kmPerDegree * 1.3, 1));
  });

  test('every catalogue car has a range and a battery', () {
    for (final brand in CarCatalog.brands) {
      for (final model in brand.models) {
        expect(model.rangeKm, greaterThan(200), reason: model.name);
        expect(model.batteryKwh, greaterThan(40), reason: model.name);
      }
    }
    expect(CarCatalog.modelOf('BYD', 'Seal')?.rangeKm, 460);
  });

  test('Bangladesh box: Dhaka and Cox’s Bazar in, California out', () {
    expect(isInBangladesh(const LatLng(23.81, 90.41)), isTrue);
    expect(isInBangladesh(const LatLng(21.43, 92.01)), isTrue);
    expect(isInBangladesh(const LatLng(37.42, -122.08)), isFalse);
  });

  test('An impossible trip never arrives below 0%', () {
    final plan = planOn(km: 9000, stations: const []);
    expect(plan.arrivePercent, greaterThanOrEqualTo(0));
  });
}
