import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/vehicle_document.dart';
import '../utils/date_format.dart';

/// Phone notifications, scheduled by the phone itself (no server needed).
///
/// The rest of the app only talks to this class, never to the plugin
/// directly. That keeps the plugin details in one file, and lets tests
/// swap in a fake (see test/fakes.dart).
class NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();

  /// Reminders go out this many days before a document expires.
  static const reminderDaysBefore = [30, 7];

  /// Reminders are shown at this hour (9 AM Dhaka time).
  static const reminderHour = 9;

  /// Android groups notifications into "channels" the user can mute
  /// separately in the phone's settings.
  static const _documentChannel = AndroidNotificationDetails(
    'document_reminders',
    'Document reminders',
    channelDescription: 'Reminders before your car documents expire',
    importance: Importance.high,
    priority: Priority.high,
  );

  /// The streak reminder: 8 PM, if today isn't logged yet.
  static const streakReminderHour = 20;

  /// One fixed id: scheduling again replaces the old reminder.
  /// (Document ids stay far below this number.)
  static const _streakReminderId = 900000001;

  static const _streakChannel = AndroidNotificationDetails(
    'streak_reminders',
    'Streak reminders',
    channelDescription: 'An evening nudge when today is not logged yet',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
  );

  /// Call once at startup, before scheduling anything.
  Future<void> init() async {
    // Load the world's time zones, then say we live in Dhaka.
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Dhaka'));

    await _plugin.initialize(
      settings: const InitializationSettings(
        // The small icon in the status bar: the app's launcher icon.
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
  }

  /// Shows Android's "Allow notifications?" dialog (Android 13+).
  /// Returns true if allowed.
  Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.requestNotificationsPermission() ?? false;
  }

  /// When to remind about [document]: 9 AM Dhaka time, 30 and 7 days
  /// before expiry. Times already before [now] are left out.
  ///
  /// Returns "records": small unnamed bundles of values, like
  /// a TypeScript tuple/object type `{ index, daysBefore, at }`.
  static List<({int index, int daysBefore, tz.TZDateTime at})> reminderTimes(
    VehicleDocument document,
    tz.TZDateTime now,
  ) {
    final expiry = dateOnly(document.expiryDate);
    return [
      for (final (index, days) in reminderDaysBefore.indexed)
        (
          index: index,
          daysBefore: days,
          at: tz.TZDateTime(
            tz.local,
            expiry.year,
            expiry.month,
            expiry.day - days, // Dart rolls "day -7" into the month before
            reminderHour,
          ),
        ),
    ].where((reminder) => reminder.at.isAfter(now)).toList();
  }

  /// Schedules the 30- and 7-day reminders for [document].
  Future<void> scheduleDocumentReminders(VehicleDocument document) async {
    final now = tz.TZDateTime.now(tz.local);

    for (final reminder in reminderTimes(document, now)) {
      await _plugin.zonedSchedule(
        id: _reminderId(document, reminder.index),
        title: '${document.type.label} expires in ${reminder.daysBefore} days',
        body: 'Renew before ${formatDate(document.expiryDate)}.',
        scheduledDate: reminder.at,
        notificationDetails: const NotificationDetails(
          android: _documentChannel,
        ),
        // "Inexact": Android may delay it a few minutes to save battery.
        // Fine for reminders, and needs no special alarm permission.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  /// Cancels the reminders of a deleted document.
  Future<void> cancelDocumentReminders(VehicleDocument document) async {
    for (var index = 0; index < reminderDaysBefore.length; index++) {
      await _plugin.cancel(id: _reminderId(document, index));
    }
  }

  Future<void> cancelAll() => _plugin.cancelAll();

  /// When the next streak reminder goes out: today at 8 PM if today isn't
  /// logged and it's not 8 PM yet; otherwise tomorrow at 8 PM (today is
  /// done, or it's too late to nag about today).
  static tz.TZDateTime streakReminderTime(
    tz.TZDateTime now, {
    required bool todayDone,
  }) {
    final tonight = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day,
      streakReminderHour,
    );
    if (!todayDone && now.isBefore(tonight)) return tonight;
    return tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day + 1,
      streakReminderHour,
    );
  }

  /// Schedules (or moves) the one streak reminder.
  Future<void> scheduleStreakReminder(
    int streakDays, {
    required bool todayDone,
  }) {
    final now = tz.TZDateTime.now(tz.local);
    return _plugin.zonedSchedule(
      id: _streakReminderId,
      title: 'Keep your $streakDays-day streak',
      body: 'Log today’s drive, a trip or a charge before midnight.',
      scheduledDate: streakReminderTime(now, todayDone: todayDone),
      notificationDetails: const NotificationDetails(android: _streakChannel),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> cancelStreakReminder() => _plugin.cancel(id: _streakReminderId);

  /// Shows a notification right now (Profile → "Test notification").
  Future<void> showTest() {
    return _plugin.show(
      id: 0,
      title: 'EV Club reminders are on',
      body: "We'll remind you 30 and 7 days before documents expire.",
      notificationDetails: const NotificationDetails(android: _documentChannel),
    );
  }

  /// Each notification needs a whole-number id, the same every time for
  /// the same document + reminder (so we can cancel it later).
  /// Made from the document's id: a simple, repeatable "hash".
  int _reminderId(VehicleDocument document, int reminderIndex) {
    var hash = 0;
    for (final code in document.id.codeUnits) {
      hash = (hash * 31 + code) & 0x3FFFFFF; // keep it small (26 bits)
    }
    return hash * 10 + reminderIndex + 1; // +1: id 0 is the test one
  }
}

/// The app's single NotificationService.
///
/// Like sharedPreferencesProvider: main.dart creates and initialises it,
/// then plugs it in with `overrideWithValue`. Tests plug in a fake.
final notificationServiceProvider = Provider<NotificationService>((ref) {
  throw UnimplementedError(
    'notificationServiceProvider must be overridden in main.dart.',
  );
});
