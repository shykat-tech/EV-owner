import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_spacing.dart';

/// Garage tab: documents, charging log, charging map, trips.
/// Placeholder for now (Phase 1b).
class GarageScreen extends StatelessWidget {
  const GarageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Garage')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Documents, charging log, charging map, trips'),
            const SizedBox(height: AppSpacing.md),
            FilledButton(
              onPressed: () => context.go('/garage/documents'),
              child: const Text('Open documents'),
            ),
          ],
        ),
      ),
    );
  }
}
