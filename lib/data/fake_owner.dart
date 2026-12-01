import 'package:material_ui/material_ui.dart';

/// Fake owner data, used until onboarding (Phase 3) collects the real thing.
/// Replaced by proper models + Riverpod in Phase 3.
class FakeOwner {
  FakeOwner._();

  static const String firstName = 'Rahim';
  static const String fullName = 'Rahim Ahmed';
  static const String memberNumber = 'EVC 0001 2846';
  static const String memberSince = '2026';

  static const String carBrand = 'BYD';
  static const String carModel = 'Seal';
  static const String carType = 'Electric sedan';
  static const String carColourName = 'Arctic Blue';

  /// The colour the owner picked. The whole app's accent is made from it.
  static const Color carColour = Color(0xFF4E6A8C);

  static const String carImage = 'assets/cars/byd_seal.webp';
  static const String plate = 'ঢাকা মেট্রো-গ ১২-৩৪৫৬';
}
