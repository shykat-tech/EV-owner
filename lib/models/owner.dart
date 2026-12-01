import 'car.dart';

/// A club member: created at the end of onboarding, saved on the phone.
class Owner {
  const Owner({
    required this.name,
    required this.phone,
    required this.memberNumber,
    required this.joinedAt,
    required this.car,
  });

  final String name; // 'Rahim Ahmed'
  final String phone; // '+8801712345678'
  final String memberNumber; // 'EVC 4821 0937'
  final DateTime joinedAt;
  final Car car;

  /// First word of the name, for greetings: 'Rahim Ahmed' → 'Rahim'.
  String get firstName => name.trim().split(' ').first;

  Map<String, Object?> toJson() => {
    'name': name,
    'phone': phone,
    'memberNumber': memberNumber,
    'joinedAt': joinedAt.toIso8601String(), // dates are saved as text
    'car': car.toJson(),
  };

  factory Owner.fromJson(Map<String, Object?> json) {
    return Owner(
      name: json['name'] as String,
      phone: json['phone'] as String,
      memberNumber: json['memberNumber'] as String,
      joinedAt: DateTime.parse(json['joinedAt'] as String),
      car: Car.fromJson(json['car'] as Map<String, Object?>),
    );
  }
}
