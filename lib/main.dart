import 'package:material_ui/material_ui.dart';

import 'app_shell.dart';

void main() {
  runApp(const EvClubApp());
}

/// The root widget. Sets up the app title, theme and first screen.
class EvClubApp extends StatelessWidget {
  const EvClubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EV Club',
      debugShowCheckedModeBanner: false,
      // Temporary theme. Phase 2 replaces this with our dark design system.
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const AppShell(),
    );
  }
}
