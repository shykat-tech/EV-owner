import 'package:flutter_test/flutter_test.dart';

import 'package:ev_club/screens/onboarding/onboarding_shell.dart';
import 'package:ev_club/widgets/car_image.dart';

void main() {
  test('A colour photo is looked up next to the base photo', () {
    expect(
      CarImage.colourPath('assets/cars/byd_seal.webp', 'Arctic Blue'),
      'assets/cars/byd_seal_arctic_blue.webp',
    );
  });

  test('Each onboarding step moves the camera one stage further', () {
    expect(OnboardingShell.stageFor('/onboarding'), 0);
    expect(OnboardingShell.stageFor('/onboarding/name'), 1);
    expect(OnboardingShell.stageFor('/onboarding/phone'), 2);
    expect(OnboardingShell.stageFor('/onboarding/otp'), 3);
  });
}
