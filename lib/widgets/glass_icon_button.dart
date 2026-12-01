import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';
import 'glass_panel.dart';

/// A round frosted-glass button with one icon (e.g. notifications, back).
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip; // read by screen readers, shown on long-press
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GlassPanel(
        radius: AppRadius.pill,
        padding: const EdgeInsets.all(AppSpacing.sm + AppSpacing.xs),
        onTap: onPressed,
        child: Icon(icon, color: Theme.of(context).colorScheme.onSurface),
      ),
    );
  }
}
