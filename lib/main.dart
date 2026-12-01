import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'router.dart';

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
      // Temporary theme. Phase 2 replaces this with our dark design system.
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      routerConfig: router,
    );
  }
}
