import 'package:material_ui/material_ui.dart';

/// Home tab: greeting, car, card shortcut, next reminder, next event.
/// Placeholder for now (Phase 1a).
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: const Center(
        child: Text('Greeting, your car, membership card, reminders'),
      ),
    );
  }
}
