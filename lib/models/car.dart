import 'package:material_ui/material_ui.dart';

/// The owner's car, as chosen in onboarding.
///
/// Immutable: to change a car, create a new one.
class Car {
  const Car({
    required this.brand,
    required this.model,
    required this.bodyType,
    required this.colourName,
    required this.colour,
    this.imagePath,
  });

  final String brand; // 'BYD'
  final String model; // 'Seal'
  final String bodyType; // 'Electric sedan'
  final String colourName; // 'Arctic Blue'
  final Color colour; // the app's accent is made from this
  final String? imagePath; // null = no image yet, show an icon

  String get displayName => '$brand $model';

  /// A second photo from another angle (three-quarter front), next to the
  /// side view: byd_seal.webp → byd_seal_3q.webp. May not exist yet;
  /// screens fall back to the side view.
  String? get angleImagePath => imagePath?.replaceFirst('.webp', '_3q.webp');

  /// Car → Map, so it can be saved as JSON text on the phone.
  Map<String, Object?> toJson() => {
    'brand': brand,
    'model': model,
    'bodyType': bodyType,
    'colourName': colourName,
    'colour': colour.toARGB32(), // colour as one number, e.g. 0xFF4E6A8C
    'imagePath': imagePath,
  };

  /// Map → Car, when reading the saved JSON back.
  factory Car.fromJson(Map<String, Object?> json) {
    return Car(
      brand: json['brand'] as String,
      model: json['model'] as String,
      bodyType: json['bodyType'] as String,
      colourName: json['colourName'] as String,
      colour: Color(json['colour'] as int),
      imagePath: json['imagePath'] as String?,
    );
  }
}
