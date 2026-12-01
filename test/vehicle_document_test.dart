import 'package:flutter_test/flutter_test.dart';

import 'package:ev_club/models/vehicle_document.dart';

void main() {
  final today = DateTime(2026, 12, 1, 15, 30); // time of day shouldn't matter

  VehicleDocument expiringOn(DateTime date) =>
      VehicleDocument(id: '1', type: DocumentType.insurance, expiryDate: date);

  test('Status: expired, due soon (≤ 30 days) or valid', () {
    expect(
      expiringOn(DateTime(2026, 11, 30)).status(today),
      DocumentStatus.expired,
    );
    expect(
      expiringOn(DateTime(2026, 12, 1)).status(today),
      DocumentStatus.dueSoon,
    );
    expect(
      expiringOn(DateTime(2026, 12, 31)).status(today),
      DocumentStatus.dueSoon,
    );
    expect(
      expiringOn(DateTime(2027, 1, 1)).status(today),
      DocumentStatus.valid,
    );
  });

  test('Describes the expiry in words', () {
    expect(
      expiringOn(DateTime(2026, 11, 28)).describe(today),
      'Expired 3 days ago',
    );
    expect(
      expiringOn(DateTime(2026, 11, 30)).describe(today),
      'Expired yesterday',
    );
    expect(expiringOn(DateTime(2026, 12, 1)).describe(today), 'Expires today');
    expect(
      expiringOn(DateTime(2026, 12, 2)).describe(today),
      'Expires tomorrow',
    );
    expect(
      expiringOn(DateTime(2026, 12, 13)).describe(today),
      'Due in 12 days',
    );
    expect(
      expiringOn(DateTime(2027, 6, 1)).describe(today),
      'Valid until 1 Jun 2027',
    );
  });

  test('Survives saving and loading (JSON round trip)', () {
    final original = VehicleDocument(
      id: 'abc',
      type: DocumentType.taxToken,
      expiryDate: DateTime(2027, 3, 15),
      photoPath: '/data/photo.jpg',
    );

    final copy = VehicleDocument.fromJson(original.toJson());

    expect(copy.id, 'abc');
    expect(copy.type, DocumentType.taxToken);
    expect(copy.expiryDate, DateTime(2027, 3, 15));
    expect(copy.photoPath, '/data/photo.jpg');
  });
}
