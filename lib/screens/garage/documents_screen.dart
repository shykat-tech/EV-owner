import 'package:material_ui/material_ui.dart';

/// Documents list: tax token, insurance, fitness, licence, registration.
/// Placeholder for now (Phase 1b). Opens on top of the Garage tab.
class DocumentsScreen extends StatelessWidget {
  const DocumentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Documents')),
      body: const Center(child: Text('Your car documents and expiry dates')),
    );
  }
}
