import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:ev_club/data/charging_stations.dart';
import 'package:ev_club/models/car.dart';
import 'package:ev_club/models/charging_session.dart';
import 'package:ev_club/models/charging_setup.dart';
import 'package:ev_club/models/trip.dart';
import 'package:ev_club/providers/charging_estimate_provider.dart';

final now = DateTime(2026, 12, 20, 9);

OdometerReading reading(double km, DateTime at) =>
    OdometerReading(km: km, readAt: at);

Trip trip(double km, DateTime start) => Trip(
  id: '$start',
  startedAt: start,
  endedAt: start.add(const Duration(hours: 1)),
  distanceKm: km,
  route: const [LatLng(23.8, 90.4)],
);

ChargingSession charge(double kWh, double cost, DateTime at) => ChargingSession(
  id: '$at',
  date: at,
  stationName: 'X',
  kWh: kWh,
  costBdt: cost,
);

void main() {
  group('kmDrivenSince', () {
    test('odometer rise since the date, plus trips after the last reading', () {
      final km = kmDrivenSince(
        DateTime(2026, 12, 1),
        readings: [
          reading(1000, DateTime(2026, 11, 25)),
          reading(1400, DateTime(2026, 12, 15)),
        ],
        trips: [
          trip(30, DateTime(2026, 12, 10)), // already in the odometer
          trip(20, DateTime(2026, 12, 18)), // after the last reading
        ],
      );
      expect(km, 420); // 1400 − 1000 + 20
    });

    test('no readings: just the trips after the date', () {
      final km = kmDrivenSince(
        DateTime(2026, 12, 1),
        readings: const [],
        trips: [
          trip(30, DateTime(2026, 11, 30)),
          trip(12, DateTime(2026, 12, 2)),
        ],
      );
      expect(km, 12);
    });
  });

  test('This month = logged + the rest estimated at home', () {
    final month = monthCharging(
      now: now,
      sessions: [charge(30, 540, DateTime(2026, 12, 5))], // a station
      readings: [
        reading(1000, DateTime(2026, 11, 30)),
        reading(1500, DateTime(2026, 12, 19)),
      ],
      trips: const [],
      consumption: 0.2, // 500 km × 0.2 = 100 kWh used
      setup: const ChargingSetup(homeRate: 10),
    );
    expect(month.kmDriven, 500);
    expect(month.loggedKwh, 30);
    expect(month.estimatedKwh, 70); // 100 − 30, from home
    expect(month.estimatedCost, 700);
    expect(month.totalCost, 1240);
  });

  test('No home charging set up: nothing is estimated', () {
    final month = monthCharging(
      now: now,
      sessions: const [],
      readings: const [],
      trips: [trip(100, DateTime(2026, 12, 10))],
      consumption: 0.2,
      setup: const ChargingSetup(hasWallbox: false, hasPortable: false),
    );
    expect(month.estimatedKwh, 0);
  });

  group('Home charge suggestion', () {
    HomeChargeSuggestion? suggest({
      List<ChargingSession> sessions = const [],
      DateTime? dismissedOn,
      double km = 100,
    }) => homeChargeSuggestion(
      now: now,
      sessions: sessions,
      readings: const [],
      trips: [trip(km, DateTime(2026, 12, 19))],
      consumption: 0.2,
      batteryKwh: 80,
      setup: const ChargingSetup(),
      dismissedOn: dismissedOn,
    );

    test('after driving: the energy used, at the home rate', () {
      final s = suggest()!;
      expect(s.kWh, 20);
      expect(s.costBdt, 200);
      expect(s.type, ChargeType.home);
    });

    test('not after "Not now" today, nor once something is logged today', () {
      expect(suggest(dismissedOn: now), isNull);
      expect(suggest(sessions: [charge(10, 100, now)]), isNull);
    });

    test('not for a tiny drive (under 3 kWh)', () {
      expect(suggest(km: 10), isNull);
    });
  });

  test('Station filters: Dhaka, outside, a city', () {
    final dhaka = ChargingStations.all.where(StationFilter.dhaka.matches);
    final outside = ChargingStations.all.where(
      StationFilter.outsideDhaka.matches,
    );
    expect(dhaka.length + outside.length, ChargingStations.all.length);
    expect(
      ChargingStations.all.where(StationFilter.khulna.matches),
      isNotEmpty,
    );
  });

  test('Old saved sessions load as station charges', () {
    final json = charge(10, 100, now).toJson()..remove('type');
    expect(ChargingSession.fromJson(json).type, ChargeType.station);
  });
}
