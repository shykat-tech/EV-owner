import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/vehicle_document.dart';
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

  Future<void> add(VehicleDocument document) => _save([...state, document]);

  Future<void> remove(String id) =>
      _save(state.where((document) => document.id != id).toList());

  Future<void> clearAll() => _save(const []);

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
