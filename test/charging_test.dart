import 'package:flutter_test/flutter_test.dart';

import 'package:ev_club/models/charging_session.dart';
import 'package:ev_club/utils/number_format.dart';

void main() {
  ChargingSession session(DateTime date, double kWh, double cost) =>
      ChargingSession(
        id: '$date',
        date: date,
        stationName: 'Test station',
        kWh: kWh,
        costBdt: cost,
      );

  test('Formats numbers, taka and kWh', () {
    expect(formatNumber(2350), '2,350');
    expect(formatNumber(1234567), '1,234,567');
    expect(formatNumber(999), '999');
    expect(formatNumber(186.46, decimals: 1), '186.5');
    expect(formatTaka(2350), '৳2,350');
    expect(formatKwh(38), '38.0 kWh');
  });

  test('Summary adds up kWh, cost and sessions', () {
    final summary = ChargingSummary.of([
      session(DateTime(2026, 12, 1), 30, 450),
      session(DateTime(2026, 12, 5), 20, 250),
    ]);

    expect(summary.kWh, 50);
    expect(summary.costBdt, 700);
    expect(summary.sessions, 2);
    expect(summary.averageCostPerKwh, 14);
  });

  test('Empty summary has no average', () {
    final summary = ChargingSummary.of(const []);
    expect(summary.sessions, 0);
    expect(summary.averageCostPerKwh, isNull);
  });

  test('isInMonth compares year and month only', () {
    final december = session(DateTime(2026, 12, 31, 23, 59), 10, 100);
    expect(december.isInMonth(DateTime(2026, 12, 1)), isTrue);
    expect(december.isInMonth(DateTime(2027, 1, 1)), isFalse);
    expect(december.isInMonth(DateTime(2025, 12, 1)), isFalse);
  });

  test('Survives saving and loading (JSON round trip)', () {
    final original = session(DateTime(2026, 12, 3), 38.5, 520);
    final copy = ChargingSession.fromJson(original.toJson());

    expect(copy.kWh, 38.5);
    expect(copy.costBdt, 520);
    expect(copy.date, DateTime(2026, 12, 3));
  });
}
