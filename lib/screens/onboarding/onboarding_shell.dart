import 'package:material_ui/material_ui.dart';

import '../../theme/app_colors.dart';
import '../../widgets/cinematic_backdrop.dart';

/// The frame around Welcome → Name → Phone → Code.
///
/// go_router builds it once (a ShellRoute) and only swaps [child]
/// (the step's screen). So the video behind keeps playing between steps,
/// and only the "camera" ([CinematicBackdrop.stage]) moves.
class OnboardingShell extends StatelessWidget {
  const OnboardingShell({super.key, required this.path, required this.child});

  /// The current path, e.g. `/onboarding/phone`.
  final String path;
  final Widget child;

  /// Which camera position each step uses.
  static int stageFor(String path) => switch (path) {
    '/onboarding/name' => 1,
    '/onboarding/phone' => 2,
    '/onboarding/otp' => 3,
    _ => 0, // Welcome
  };

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CinematicBackdrop(stage: stageFor(path)),
          child, // the step's screen (with a transparent background)
        ],
      ),
    );
  }
}
