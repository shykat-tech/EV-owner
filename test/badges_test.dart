import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:ev_club/models/car.dart';
import 'package:ev_club/models/club_badge.dart';
import 'package:ev_club/models/trip.dart';
import 'package:ev_club/providers/badges_provider.dart';
import 'package:ev_club/utils/date_format.dart';

/// A car with only what the badges need.
Car car({DateTime? deliveredAt, OdometerReading? odometer}) => Car(
  brand: 'BYD',
  model: 'Seal',
  bodyType: 'Electric sedan',
  colourName: 'Arctic Blue',
  colour: const Color(0xFF4E6A8C),
  deliveredAt: deliveredAt,
  odometer: odometer,
);

/// A trip of [km] that ended on [day].
Trip trip(double km, DateTime day) => Trip(
  id: '$day',
  startedAt: day,
  endedAt: day.add(const Duration(hours: 1)),
  distanceKm: km,
  route: const [],
);

/// The progress of badge [id] in [badges].
BadgeProgress find(List<BadgeProgress> badges, String id) =>
    badges.firstWhere((b) => b.badge.id == id);

void main() {
  final joined = DateTime(2025, 1, 1);

  group('drivenKm', () {
    test('without an odometer reading, all trips count', () {
      final trips = [
        trip(10, DateTime(2026, 1, 1)),
        trip(5, DateTime(2026, 2, 1)),
      ];
      expect(drivenKm(car(), trips), 15);
    });

    test('with a reading, only trips after it are added', () {
      final reading = OdometerReading(km: 800, readAt: DateTime(2026, 1, 15));
      final trips = [
        trip(10, DateTime(2026, 1, 1)), // before: already in the reading
        trip(5, DateTime(2026, 2, 1)), // after: added
      ];
      expect(drivenKm(car(odometer: reading), trips), 805);
    });
  });

  group('distance badges', () {
    test('a trip that passes the threshold unlocks it on that trip', () {
      final reading = OdometerReading(km: 990, readAt: DateTime(2026, 1, 1));
      final day = DateTime(2026, 3, 5);
      final badges = computeBadges(
        car: car(odometer: reading),
        joinedAt: joined,
        trips: [trip(20, day)],
        today: DateTime(2026, 4, 1),
      );
      expect(
        find(badges, 'km-1000').unlockedAt,
        day.add(const Duration(hours: 1)),
      );
      expect(find(badges, 'km-2500').isUnlocked, isFalse);
    });

    test('before the reading, the day is estimated evenly', () {
      // 1,000 km in exactly 100 days → 500 km after 50 days.
      final start = DateTime(2025, 1, 1);
      final reading = OdometerReading(
        km: 1000,
        readAt: start.add(const Duration(days: 100)),
      );
      final badges = computeBadges(
        car: car(deliveredAt: start, odometer: reading),
        joinedAt: joined,
        trips: const [],
        today: DateTime(2025, 6, 1),
      );
      expect(
        find(badges, 'km-500').unlockedAt,
        start.add(const Duration(days: 50)),
      );
    });

    test('a locked badge says how far to go', () {
      final reading = OdometerReading(km: 860, readAt: DateTime(2026, 1, 1));
      final badges = computeBadges(
        car: car(odometer: reading),
        joinedAt: joined,
        trips: const [],
        today: DateTime(2026, 2, 1),
      );
      final thousand = find(badges, 'km-1000');
      expect(thousand.progress, closeTo(0.86, 0.001));
      expect(thousand.describe(), '140 km to go');
    });
  });

  group('year badges', () {
    test('unlock on the anniversary of the delivery', () {
      final badges = computeBadges(
        car: car(deliveredAt: DateTime(2024, 12, 2)),
        joinedAt: joined,
        trips: const [],
        today: DateTime(2026, 12, 2),
      );
      expect(find(badges, 'year-2').unlockedAt, DateTime(2026, 12, 2));
      expect(find(badges, 'year-2').describe(), 'Earned Dec 2026');
      expect(find(badges, 'year-3').isUnlocked, isFalse);
      expect(find(badges, 'year-3').describe(), 'Unlocks Dec 2027');
    });

    test('count from joining when the delivery date is unknown', () {
      final badges = computeBadges(
        car: car(),
        joinedAt: DateTime(2025, 6, 1),
        trips: const [],
        today: DateTime(2026, 6, 1),
      );
      expect(find(badges, 'year-1').isUnlocked, isTrue);
    });
  });

  test('the odometer survives saving and loading', () {
    final reading = OdometerReading(km: 860, readAt: DateTime(2026, 11, 28));
    final loaded = Car.fromJson(
      car(deliveredAt: DateTime(2025, 3, 12), odometer: reading).toJson(),
    );
    expect(loaded.odometer?.km, 860);
    expect(loaded.deliveredAt, DateTime(2025, 3, 12));
  });

  group('Greeting', () {
    test('follows the time of day', () {
      expect(greetingFor(DateTime(2026, 12, 2, 6)), 'Good morning');
      expect(greetingFor(DateTime(2026, 12, 2, 13)), 'Good afternoon');
      expect(greetingFor(DateTime(2026, 12, 2, 19)), 'Good evening');
      expect(greetingFor(DateTime(2026, 12, 2, 2)), 'Good evening');
    });

    test('knows when it changes next', () {
      expect(
        nextGreetingChange(DateTime(2026, 12, 2, 10, 30)),
        DateTime(2026, 12, 2, 12),
      );
      expect(
        nextGreetingChange(DateTime(2026, 12, 2, 22)),
        DateTime(2026, 12, 3, 5), // tomorrow morning
      );
    });
  });
}
