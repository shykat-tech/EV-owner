import 'package:material_ui/material_ui.dart';

/// Club tab: events and partner privileges.
/// Placeholder for now (Phase 1a).
class ClubScreen extends StatelessWidget {
  const ClubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Club')),
      body: const Center(child: Text('Events and partner privileges')),
    );
  }
}
