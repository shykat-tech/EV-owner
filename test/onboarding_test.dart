import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:ev_club/data/member_accounts.dart';
import 'package:ev_club/models/car.dart';
import 'package:ev_club/models/number_plate.dart';
import 'package:ev_club/screens/onboarding/onboarding_shell.dart';
import 'package:ev_club/widgets/car_image.dart';
import 'package:ev_club/widgets/cinematic_backdrop.dart';

void main() {
  test('A colour photo is looked up next to the base photo', () {
    expect(
      CarImage.colourPath('assets/cars/byd_seal.webp', 'Arctic Blue'),
      'assets/cars/byd_seal_arctic_blue.webp',
    );
  });

  test('Each sign-in step moves the camera one stage further', () {
    expect(OnboardingShell.stageFor('/onboarding'), 0);
    expect(OnboardingShell.stageFor('/onboarding/phone'), 1);
    expect(OnboardingShell.stageFor('/onboarding/otp'), 2);
  });

  test('Each step plays 3 s of the video; the last plays to the end', () {
    const length = Duration(seconds: 10);
    Duration s(int seconds) => Duration(seconds: seconds);

    expect(CinematicBackdrop.partFor(0, length), (start: s(0), end: s(3)));
    expect(CinematicBackdrop.partFor(1, length), (start: s(3), end: s(6)));
    expect(CinematicBackdrop.partFor(2, length), (start: s(6), end: s(10)));
  });

  group('Member accounts', () {
    test('An account is found by its phone number', () {
      expect(MemberAccounts.byPhone('+8801712345678')?.name, 'Rahim Ahmed');
      expect(MemberAccounts.byPhone('+8801555555555'), isNull);
    });

    test('Demo numbers are written without +880', () {
      expect(MemberAccounts.demoNumbers, contains('1712345678'));
    });
  });

  group('Number plate', () {
    const plate = NumberPlate(
      area: 'Dhaka Metro',
      series: 'GA',
      number: '12-3456',
    );

    test('is written like the real plate', () {
      expect(plate.toString(), 'Dhaka Metro-GA 12-3456');
    });

    test('number must be 2 digits, a dash, 4 digits', () {
      expect(NumberPlate.isValidNumber('12-3456'), isTrue);
      expect(NumberPlate.isValidNumber('12-345'), isFalse);
      expect(NumberPlate.isValidNumber('123456'), isFalse);
    });

    test('survives saving and loading with the car', () {
      const car = Car(
        brand: 'BYD',
        model: 'Seal',
        bodyType: 'Electric sedan',
        colourName: 'Arctic Blue',
        colour: Color(0xFF4E6A8C),
      );
      final loaded = Car.fromJson(car.copyWith(plate: plate).toJson());
      expect(loaded.plate.toString(), 'Dhaka Metro-GA 12-3456');

      // Cars saved before plates existed still load, without a plate.
      final old = car.toJson()..remove('plate');
      expect(Car.fromJson(old).plate, isNull);
    });
  });
}
