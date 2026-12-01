import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/vehicle_document.dart';
import '../services/notification_service.dart';
import 'storage_provider.dart';

/// The owner's car documents, soonest expiry first. Saved on the phone.
final documentsProvider =
    NotifierProvider<DocumentsNotifier, List<VehicleDocument>>(
      DocumentsNotifier.new,
    );

class DocumentsNotifier extends Notifier<List<VehicleDocument>> {
  static const _storageKey = 'documents';

  @override
  List<VehicleDocument> build() {
    final saved = ref.watch(sharedPreferencesProvider).getString(_storageKey);
    if (saved == null) return const [];

    final list = jsonDecode(saved) as List<Object?>;
    final documents = list
        .map((item) => VehicleDocument.fromJson(item as Map<String, Object?>))
        .toList();
    return _sortedByExpiry(documents);
  }

  NotificationService get _notifications =>
      ref.read(notificationServiceProvider);

  /// Adds a document and schedules its expiry reminders.
  Future<void> add(VehicleDocument document) async {
    await _save([...state, document]);
    await _notifications.scheduleDocumentReminders(document);
  }

  /// Deletes a document and cancels its reminders.
  Future<void> remove(String id) async {
    // .toList() runs the search NOW, before `state` is replaced below.
    // (.where alone is lazy: it would search the NEW list later.)
    final removed = state.where((document) => document.id == id).toList();
    await _save(state.where((document) => document.id != id).toList());
    for (final document in removed) {
      await _notifications.cancelDocumentReminders(document);
    }
  }

  Future<void> clearAll() async {
    await _save(const []);
    await _notifications.cancelAll();
  }

  /// Sets the new list (UI updates at once), then writes it to the phone.
  Future<void> _save(List<VehicleDocument> documents) async {
    state = _sortedByExpiry(documents);
    final json = jsonEncode(
      state.map((document) => document.toJson()).toList(),
    );
    await ref.read(sharedPreferencesProvider).setString(_storageKey, json);
  }

  /// A sorted copy (soonest expiry first); the original list is untouched.
  List<VehicleDocument> _sortedByExpiry(List<VehicleDocument> documents) {
    return [...documents]..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
  }
}
