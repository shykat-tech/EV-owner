import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'data/fake_owner.dart';
import 'router.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(EvClubApp(router: createRouter()));
}

/// The root widget. Sets up the app title, theme and router.
class EvClubApp extends StatelessWidget {
  const EvClubApp({super.key, required this.router});

  /// Decides which screen to show for each path (see router.dart).
  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'EV Club',
      debugShowCheckedModeBanner: false,
      // Our dark design system (lib/theme/). The accent colour comes from
      // the owner's car colour (fake for now; from onboarding in Phase 3).
      theme: AppTheme.dark(accentSource: FakeOwner.carColour),
      routerConfig: router,
    );
  }
}
