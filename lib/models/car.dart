import 'package:material_ui/material_ui.dart';

import 'number_plate.dart';

/// The owner's car. Brand, model and colour are set by our team in the
/// admin panel; the owner can only add the [plate] (Profile → Car details).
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
    this.plate,
  });

  final String brand; // 'BYD'
  final String model; // 'Seal'
  final String bodyType; // 'Electric sedan'
  final String colourName; // 'Arctic Blue'
  final Color colour; // the app's accent is made from this
  final String? imagePath; // null = no image yet, show an icon
  final NumberPlate? plate; // null = the owner hasn't added it yet

  String get displayName => '$brand $model';

  /// A copy of this car with a new number plate. The car itself never
  /// changes (it's immutable), we make a new one: like `{...car, plate}`
  /// in JavaScript.
  Car withPlate(NumberPlate plate) => Car(
    brand: brand,
    model: model,
    bodyType: bodyType,
    colourName: colourName,
    colour: colour,
    imagePath: imagePath,
    plate: plate,
  );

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
    'plate': plate?.toJson(), // `?.`: null stays null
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
      // Cars saved before plates existed have no 'plate' key: null.
      plate: json['plate'] == null
          ? null
          : NumberPlate.fromJson(json['plate'] as Map<String, Object?>),
    );
  }
}
