/// A Bangladeshi number plate, e.g. "Dhaka Metro-GA 12-3456".
///
/// Three parts, like the real plate:
/// - [area]: where the car is registered ("Dhaka Metro")
/// - [series]: the vehicle class letters ("GA" = private car)
/// - [number]: two digits, a dash, four digits ("12-3456")
///
/// Stored in parts (not one string), so the backend can later search by
/// area or check the format without parsing text.
class NumberPlate {
  const NumberPlate({
    required this.area,
    required this.series,
    required this.number,
  });

  final String area;
  final String series;
  final String number;

  /// The registration areas owners can pick. Metro cities first.
  static const areas = [
    'Dhaka Metro',
    'Chatto Metro',
    'Khulna Metro',
    'Rajshahi Metro',
    'Sylhet Metro',
    'Barishal Metro',
    'Rangpur Metro',
    'Gazipur',
    'Narayanganj',
    'Cumilla',
  ];

  /// Class letters used on private cars and jeeps (Bangla letters
  /// written in English: ক = KA, খ = KHA, গ = GA…).
  static const seriesLetters = ['KA', 'KHA', 'GA', 'GHA', 'CHA', 'THA', 'HA'];

  /// True for "12-3456": 2 digits, a dash, 4 digits.
  /// `RegExp` is a regular expression, the same idea as in JavaScript.
  static bool isValidNumber(String number) =>
      RegExp(r'^\d{2}-\d{4}$').hasMatch(number);

  /// "Dhaka Metro-GA 12-3456", how it's written on the plate.
  @override
  String toString() => '$area-$series $number';

  Map<String, Object?> toJson() => {
    'area': area,
    'series': series,
    'number': number,
  };

  factory NumberPlate.fromJson(Map<String, Object?> json) {
    return NumberPlate(
      area: json['area'] as String,
      series: json['series'] as String,
      number: json['number'] as String,
    );
  }
}
