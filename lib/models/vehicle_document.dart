import 'package:material_ui/material_ui.dart';

import '../utils/date_format.dart';

/// The kinds of car documents an owner can keep in the app.
///
/// An "enhanced enum": each value also carries a label and an icon.
enum DocumentType {
  taxToken('Tax token', Icons.receipt_long_outlined),
  insurance('Insurance', Icons.verified_user_outlined),
  fitness('Fitness certificate', Icons.fact_check_outlined),
  drivingLicence('Driving licence', Icons.badge_outlined),
  registration('Registration', Icons.description_outlined);

  const DocumentType(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// How urgent a document is.
enum DocumentStatus { valid, dueSoon, expired }

/// One car document: its type, when it expires, and an optional photo.
class VehicleDocument {
  const VehicleDocument({
    required this.id,
    required this.type,
    required this.expiryDate,
    this.photoPath,
  });

  /// "Due soon" means expiring within this many days.
  static const int dueSoonDays = 30;

  final String id; // unique, so we can find/delete this exact document
  final DocumentType type;
  final DateTime expiryDate;
  final String? photoPath; // file on the phone, or null if no photo

  /// Days from [today] until expiry. Negative = already expired.
  int daysLeft(DateTime today) =>
      dateOnly(expiryDate).difference(dateOnly(today)).inDays;

  DocumentStatus status(DateTime today) {
    final days = daysLeft(today);
    if (days < 0) return DocumentStatus.expired;
    if (days <= dueSoonDays) return DocumentStatus.dueSoon;
    return DocumentStatus.valid;
  }

  /// Short human text: "Due in 12 days", "Expired 3 days ago"...
  String describe(DateTime today) {
    final days = daysLeft(today);
    // `switch` expression: picks a value by matching patterns, top to bottom.
    return switch (days) {
      < -1 => 'Expired ${-days} days ago',
      -1 => 'Expired yesterday',
      0 => 'Expires today',
      1 => 'Expires tomorrow',
      <= dueSoonDays => 'Due in $days days',
      _ => 'Valid until ${formatDate(expiryDate)}',
    };
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'type': type.name, // enum → its name, e.g. 'insurance'
    'expiryDate': expiryDate.toIso8601String(),
    'photoPath': photoPath,
  };

  factory VehicleDocument.fromJson(Map<String, Object?> json) {
    return VehicleDocument(
      id: json['id'] as String,
      type: DocumentType.values.byName(json['type'] as String),
      expiryDate: DateTime.parse(json['expiryDate'] as String),
      photoPath: json['photoPath'] as String?,
    );
  }
}
