import 'car.dart';

/// A club member. Our team creates the account in the admin panel
/// (fake: `MemberAccounts`); the app saves it on the phone after sign-in.
class Owner {
  const Owner({
    required this.name,
    required this.phone,
    required this.memberNumber,
    required this.joinedAt,
    required this.car,
    this.photoPath,
  });

  final String name; // 'Rahim Ahmed'
  final String phone; // '+8801712345678'
  final String memberNumber; // 'EVC 4821 0937'
  final DateTime joinedAt;
  final Car car;

  /// The owner's own profile photo on the phone; null = show the initial.
  final String? photoPath;

  /// First word of the name, for greetings: 'Rahim Ahmed' → 'Rahim'.
  String get firstName => name.trim().split(' ').first;

  /// A copy of this owner with a different car (e.g. a plate added).
  Owner withCar(Car car) => Owner(
    name: name,
    phone: phone,
    memberNumber: memberNumber,
    joinedAt: joinedAt,
    car: car,
    photoPath: photoPath,
  );

  /// A copy with new profile details (Edit profile). [photoPath] is
  /// passed as it should end up: null removes the photo.
  Owner withProfile({
    required String name,
    required String phone,
    required String? photoPath,
  }) => Owner(
    name: name,
    phone: phone,
    memberNumber: memberNumber,
    joinedAt: joinedAt,
    car: car,
    photoPath: photoPath,
  );

  Map<String, Object?> toJson() => {
    'name': name,
    'phone': phone,
    'memberNumber': memberNumber,
    'joinedAt': joinedAt.toIso8601String(), // dates are saved as text
    'car': car.toJson(),
    'photoPath': photoPath,
  };

  factory Owner.fromJson(Map<String, Object?> json) {
    return Owner(
      name: json['name'] as String,
      phone: json['phone'] as String,
      memberNumber: json['memberNumber'] as String,
      joinedAt: DateTime.parse(json['joinedAt'] as String),
      car: Car.fromJson(json['car'] as Map<String, Object?>),
      photoPath: json['photoPath'] as String?, // missing in old saves
    );
  }
}
