import 'package:material_ui/material_ui.dart';

import 'number_plate.dart';

/// The owner's car. Brand, model, colour, delivery date and the first
/// odometer reading are set by our team in the admin panel; the owner adds
/// the [plate] and updates the [odometer] (Profile → Car details).
///
/// Immutable: to change a car, create a new one ([copyWith]).
class Car {
  const Car({
    required this.brand,
    required this.model,
    required this.bodyType,
    required this.colourName,
    required this.colour,
    this.imagePath,
    this.plate,
    this.deliveredAt,
    this.odometer,
  });

  final String brand; // 'BYD'
  final String model; // 'Seal'
  final String bodyType; // 'Electric sedan'
  final String colourName; // 'Arctic Blue'
  final Color colour; // the app's accent is made from this
  final String? imagePath; // null = no image yet, show an icon
  final NumberPlate? plate; // null = the owner hasn't added it yet

  /// When the owner got the car: the "years with the car" badges count
  /// from here. Null = unknown (we fall back to the membership date).
  final DateTime? deliveredAt;

  /// The last odometer reading we know. Trips recorded after it are added
  /// on top (see `drivenKm`). Null = unknown, only recorded trips count.
  final OdometerReading? odometer;

  String get displayName => '$brand $model';

  /// A copy of this car with some fields changed: like `{...car, plate}`
  /// in JavaScript. Fields you don't pass keep their value (`??`).
  Car copyWith({NumberPlate? plate, OdometerReading? odometer}) => Car(
    brand: brand,
    model: model,
    bodyType: bodyType,
    colourName: colourName,
    colour: colour,
    imagePath: imagePath,
    plate: plate ?? this.plate,
    deliveredAt: deliveredAt,
    odometer: odometer ?? this.odometer,
  );

  /// A second photo from another angle (three-quarter front), next to the
  /// side view: byd_seal.webp → byd_seal_3q.webp. May not exist yet;
  /// screens fall back to the side view.
  String? get angleImagePath => imagePath?.replaceFirst('.webp', '_3q.webp');

  /// The side view for Home's hero card: byd_seal.webp →
  /// byd_seal_side.webp. May not exist yet; Home falls back to [imagePath].
  String? get sideImagePath => imagePath?.replaceFirst('.webp', '_side.webp');

  /// Car → Map, so it can be saved as JSON text on the phone.
  Map<String, Object?> toJson() => {
    'brand': brand,
    'model': model,
    'bodyType': bodyType,
    'colourName': colourName,
    'colour': colour.toARGB32(), // colour as one number, e.g. 0xFF4E6A8C
    'imagePath': imagePath,
    'plate': plate?.toJson(), // `?.`: null stays null
    'deliveredAt': deliveredAt?.toIso8601String(),
    'odometer': odometer?.toJson(),
  };

  /// Map → Car, when reading the saved JSON back. Fields added later
  /// (plate, deliveredAt, odometer) may be missing in old saves: null.
  factory Car.fromJson(Map<String, Object?> json) {
    final plate = json['plate'];
    final deliveredAt = json['deliveredAt'];
    final odometer = json['odometer'];
    return Car(
      brand: json['brand'] as String,
      model: json['model'] as String,
      bodyType: json['bodyType'] as String,
      colourName: json['colourName'] as String,
      colour: Color(json['colour'] as int),
      imagePath: json['imagePath'] as String?,
      plate: plate == null
          ? null
          : NumberPlate.fromJson(plate as Map<String, Object?>),
      deliveredAt: deliveredAt == null
          ? null
          : DateTime.parse(deliveredAt as String),
      odometer: odometer == null
          ? null
          : OdometerReading.fromJson(odometer as Map<String, Object?>),
    );
  }
}

/// "The odometer showed [km] on [readAt]".
class OdometerReading {
  const OdometerReading({required this.km, required this.readAt});

  final double km;
  final DateTime readAt;

  Map<String, Object?> toJson() => {
    'km': km,
    'readAt': readAt.toIso8601String(),
  };

  factory OdometerReading.fromJson(Map<String, Object?> json) {
    return OdometerReading(
      // `num`: JSON may give 860 (int) or 860.5 (double).
      km: (json['km'] as num).toDouble(),
      readAt: DateTime.parse(json['readAt'] as String),
    );
  }
}
