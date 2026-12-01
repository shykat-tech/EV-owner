import 'package:material_ui/material_ui.dart';

/// Profile tab: membership card, car details, emergency contacts, settings.
/// Placeholder for now (Phase 1a).
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: const Center(
        child: Text('Membership card, car, emergency contacts, settings'),
      ),
    );
  }
}
