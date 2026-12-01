import 'package:ev_club/models/vehicle_document.dart';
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

  @override
  Future<void> showTest() async {}
}
