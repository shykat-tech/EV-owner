import 'package:material_ui/material_ui.dart';

/// Concierge tab: chat with our team, quick requests, request status.
/// Placeholder for now (Phase 1a).
class ConciergeScreen extends StatelessWidget {
  const ConciergeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Concierge')),
      body: const Center(child: Text('Chat, quick requests, request status')),
    );
  }
}
