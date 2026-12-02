import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import 'circuit_view.dart';
import 'dark_map.dart';

/// A trip's route as a map thumbnail (Shykat's reference): real map tiles,
/// the route as a bold white line with a dark outline, a dot where it
/// started and a pin where it ended, framed to fit.
///
/// Not interactive (no pan/zoom): taps go to the card around it. A trip
/// that never moved shows a "No route recorded" placeholder instead.
class RouteThumbnail extends StatelessWidget {
  const RouteThumbnail({super.key, required this.route});

  final List<LatLng> route;

  @override
  Widget build(BuildContext context) {
    if (!CircuitGeometry.isDrawable(route)) return const NoRouteRecorded();

    return IgnorePointer(
      child: FlutterMap(
        options: MapOptions(
          initialCameraFit: CameraFit.coordinates(
            coordinates: route,
            padding: const EdgeInsets.all(AppSpacing.lg),
            maxZoom: 16,
          ),
          // A picture, not a map to play with.
          interactionOptions: const InteractionOptions(
            flags: InteractiveFlag.none,
          ),
        ),
        children: [
          const DarkTileLayer(),
          PolylineLayer(
            polylines: [
              Polyline(
                points: route,
                strokeWidth: 3.5,
                color: AppColors.pill,
                // A dark outline keeps the line clear on any tile.
                borderStrokeWidth: 2,
                borderColor: AppColors.background.withValues(alpha: 0.8),
              ),
            ],
          ),
          MarkerLayer(
            markers: [
              Marker(
                point: route.first,
                width: 14,
                height: 14,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.pill,
                    border: Border.all(color: AppColors.background, width: 3),
                  ),
                ),
              ),
              Marker(
                point: route.last,
                width: 28,
                height: 28,
                // The pin's tip sits on the point.
                alignment: Alignment.topCenter,
                child: const Icon(
                  AppIcons.place,
                  size: 26,
                  color: AppColors.pill,
                ),
              ),
            ],
          ),
          const MapCredit(),
        ],
      ),
    );
  }
}
