import 'dart:async';

import 'package:ev_club/models/vehicle_document.dart';
import 'package:ev_club/providers/location_provider.dart';
import 'package:latlong2/latlong.dart';
import 'package:ev_club/services/notification_service.dart';

/// A stand-in for [NotificationService] in tests: no real notifications
/// (tests can't show them), it just remembers what was asked.
///
/// `implements`: it has the same methods as NotificationService, so it can
/// be plugged in wherever the real one is expected.
class FakeNotificationService implements NotificationService {
  final scheduled = <VehicleDocument>[];
  final cancelled = <VehicleDocument>[];
  int permissionRequests = 0;
  bool permissionGranted = true;

  @override
  Future<void> init() async {}

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return permissionGranted;
  }

  @override
  Future<void> scheduleDocumentReminders(VehicleDocument document) async {
    scheduled.add(document);
  }

  @override
  Future<void> cancelDocumentReminders(VehicleDocument document) async {
    cancelled.add(document);
  }

  @override
  Future<void> cancelAll() async {}

  /// The streak length of each reminder scheduled, in order.
  final streakReminders = <int>[];
  int streakReminderCancels = 0;

  @override
  Future<void> scheduleStreakReminder(
    int streakDays, {
    required bool todayDone,
  }) async {
    streakReminders.add(streakDays);
  }

  @override
  Future<void> cancelStreakReminder() async {
    streakReminderCancels++;
  }

  @override
  Future<void> showTest() async {}
}

/// A stand-in for [LocationService]: tests have no GPS. The test decides
/// where "the phone" is by calling [moveTo].
class FakeLocationService implements LocationService {
  bool permissionGranted = true;
  LatLng here = const LatLng(23.7925, 90.4078); // Gulshan, Dhaka

  // broadcast: several listeners allowed (one per started trip).
  final _positions = StreamController<LatLng>.broadcast();

  /// Pretend the phone moved to [point] (sends it to live trips).
  void moveTo(LatLng point) {
    here = point;
    _positions.add(point);
  }

  @override
  Future<bool> ensurePermission() async => permissionGranted;

  @override
  Future<LatLng?> current() async => permissionGranted ? here : null;

  @override
  Stream<LatLng> track() => _positions.stream;
}
