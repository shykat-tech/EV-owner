import 'package:material_ui/material_ui.dart';

import '../models/car.dart';
import '../models/number_plate.dart';
import '../models/owner.dart';

/// The member accounts our team "created in the admin panel": name, phone,
/// member number and the car (brand, model, colour) are all set there.
///
/// Fake until Phase 8. Then [byPhone] becomes a server call and this list
/// goes away. Nothing else in the app has to change.
class MemberAccounts {
  MemberAccounts._();

  static final List<Owner> all = [
    Owner(
      name: 'Rahim Ahmed',
      phone: '+8801712345678',
      memberNumber: 'EVC 0001 2846',
      joinedAt: DateTime(2025, 3, 12),
      // No plate yet: Rahim adds it in Profile → Car details.
      // 860 km and a car from March 2025: has 100 km, 500 km and 1 year,
      // and is 140 km from the Thousand Club.
      car: Car(
        brand: 'BYD',
        model: 'Seal',
        bodyType: 'Electric sedan',
        colourName: 'Arctic Blue',
        colour: const Color(0xFF4E6A8C),
        imagePath: 'assets/cars/byd_seal.webp',
        deliveredAt: DateTime(2025, 3, 12),
        odometer: OdometerReading(km: 860, readAt: DateTime(2026, 11, 28)),
      ),
    ),
    Owner(
      name: 'Nadia Islam',
      phone: '+8801812345678',
      memberNumber: 'EVC 0002 1173',
      joinedAt: DateTime(2024, 11, 2),
      // 12,400 km in two years: most badges unlocked.
      car: Car(
        brand: 'BYD',
        model: 'Seal',
        bodyType: 'Electric sedan',
        colourName: 'Aurora White',
        colour: const Color(0xFFE8E8E6),
        imagePath: 'assets/cars/byd_seal.webp',
        deliveredAt: DateTime(2024, 10, 20),
        odometer: OdometerReading(km: 12400, readAt: DateTime(2026, 11, 20)),
        plate: const NumberPlate(
          area: 'Dhaka Metro',
          series: 'GA',
          number: '21-4410',
        ),
      ),
    ),
    Owner(
      name: 'Tanvir Hossain',
      phone: '+8801912345678',
      memberNumber: 'EVC 0003 5520',
      joinedAt: DateTime(2026, 6, 20),
      // A new owner: no badges yet.
      car: Car(
        brand: 'MG',
        model: 'ZS EV',
        bodyType: 'Electric SUV',
        colourName: 'Battersea Blue',
        colour: const Color(0xFF2C5F8D),
        deliveredAt: DateTime(2026, 6, 15),
        odometer: OdometerReading(km: 40, readAt: DateTime(2026, 6, 20)),
      ),
    ),
  ];

  /// The account with this phone number ('+8801712345678'), or null if
  /// our team hasn't created one.
  static Owner? byPhone(String phone) {
    for (final account in all) {
      if (account.phone == phone) return account;
    }
    return null;
  }

  /// Demo only: the days each account "logged its drive", so the streak
  /// has a history. Written at sign-in. Counted back from [today]:
  /// - Rahim: a 12-day streak with one rest day (today not logged yet),
  ///   and a 21-day run last month (his best).
  /// - Nadia: 41 days with a rest day every 9 days, today logged.
  /// - Tanvir: nothing yet.
  static List<DateTime> demoActiveDays(String phone, DateTime today) {
    DateTime ago(int days) =>
        DateTime(today.year, today.month, today.day - days);
    return switch (phone) {
      '+8801712345678' => [
        for (var d = 1; d <= 13; d++)
          if (d != 6) ago(d),
        for (var d = 20; d <= 40; d++) ago(d),
      ],
      '+8801812345678' => [
        for (var d = 0; d <= 44; d++)
          if (d % 9 != 8) ago(d),
      ],
      _ => const [],
    };
  }

  /// The numbers to try in the demo, without +880: '1712345678'.
  static List<String> get demoNumbers => [
    for (final account in all) account.phone.replaceFirst('+880', ''),
  ];
}
