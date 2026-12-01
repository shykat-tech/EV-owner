import 'package:flutter_test/flutter_test.dart';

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

  test('Each onboarding step moves the camera one stage further', () {
    expect(OnboardingShell.stageFor('/onboarding'), 0);
    expect(OnboardingShell.stageFor('/onboarding/name'), 1);
    expect(OnboardingShell.stageFor('/onboarding/phone'), 2);
    expect(OnboardingShell.stageFor('/onboarding/otp'), 3);
  });

  test('Each step plays the next 3 s of the 10 s video', () {
    const length = Duration(seconds: 10);
    Duration s(int seconds) => Duration(seconds: seconds);

    expect(CinematicBackdrop.partFor(0, length), (start: s(0), end: s(3)));
    expect(CinematicBackdrop.partFor(1, length), (start: s(3), end: s(6)));
    expect(CinematicBackdrop.partFor(2, length), (start: s(6), end: s(9)));
    // The last step gets what's left: 9 s → 10 s.
    expect(CinematicBackdrop.partFor(3, length), (start: s(9), end: s(10)));
  });
}
