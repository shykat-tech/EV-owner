import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// The OpenStreetMap tile layer, darkened to match our theme.
/// Put it first in a `FlutterMap`'s children (layers draw bottom to top).
class DarkTileLayer extends StatelessWidget {
  const DarkTileLayer({super.key});

  @override
  Widget build(BuildContext context) {
    return TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      // OpenStreetMap asks every app to identify itself.
      userAgentPackageName: 'com.codesign.ev_club',
      // Inverts the light map tiles to match our dark theme.
      tileBuilder: darkModeTileBuilder,
    );
  }
}

/// Small "© OpenStreetMap contributors" label in the map's corner
/// (OpenStreetMap's licence requires it). Put it last in the children.
/// FittedBox: shrinks on narrow screens instead of overflowing.
class MapCredit extends StatelessWidget {
  const MapCredit({super.key, this.alignment = Alignment.bottomRight});

  /// Where the label sits (top right when a panel covers the bottom).
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Align(
      alignment: alignment,
      child: Container(
        margin: const EdgeInsets.all(AppSpacing.xs),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colors.surface.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: FittedBox(
          child: Text(
            '© OpenStreetMap contributors',
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ),
      ),
    );
  }
}
