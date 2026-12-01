import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'package:ev_club/models/vehicle_document.dart';
import 'package:ev_club/services/notification_service.dart';

void main() {
  // Runs once before all tests: load time zones, like the app does.
  setUpAll(() {
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Dhaka'));
  });

  VehicleDocument expiringOn(DateTime date) => VehicleDocument(
    id: 'doc-1',
    type: DocumentType.insurance,
    expiryDate: date,
  );

  test('Reminds 30 and 7 days before, at 9 AM Dhaka time', () {
    final now = tz.TZDateTime(tz.local, 2026, 12, 1, 12);
    final reminders = NotificationService.reminderTimes(
      expiringOn(DateTime(2027, 3, 15)),
      now,
    );

    expect(reminders.map((r) => r.daysBefore), [30, 7]);
    expect(reminders[0].at, tz.TZDateTime(tz.local, 2027, 2, 13, 9));
    expect(reminders[1].at, tz.TZDateTime(tz.local, 2027, 3, 8, 9));
  });

  test('Skips reminders whose time has already passed', () {
    final now = tz.TZDateTime(tz.local, 2026, 12, 1, 12);

    // Expires in 10 days: the 30-day reminder is already too late.
    final soon = NotificationService.reminderTimes(
      expiringOn(DateTime(2026, 12, 11)),
      now,
    );
    expect(soon.map((r) => r.daysBefore), [7]);

    // Expires in 3 days: both are too late.
    final verySoon = NotificationService.reminderTimes(
      expiringOn(DateTime(2026, 12, 4)),
      now,
    );
    expect(verySoon, isEmpty);
  });
}
