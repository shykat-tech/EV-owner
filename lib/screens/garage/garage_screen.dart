import 'package:material_ui/material_ui.dart';

/// Garage tab: documents, charging log, charging map, trips.
/// Placeholder for now (Phase 1a).
class GarageScreen extends StatelessWidget {
  const GarageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Garage')),
      body: const Center(
        child: Text('Documents, charging log, charging map, trips'),
      ),
    );
  }
}
