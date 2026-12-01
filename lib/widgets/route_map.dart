import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'dark_map.dart';

/// A trip's route on the dark map: a line in the accent colour, a dot
/// where it started and a bigger dot where it ends (or where you are).
///
/// Finished trips: the camera fits the whole route.
/// Live trips: pass a [controller] so the screen can follow you.
class RouteMap extends StatelessWidget {
  const RouteMap({super.key, required this.route, this.controller});

  final List<LatLng> route;
  final MapController? controller;

  static const _dhakaCenter = LatLng(23.8041, 90.4152);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final start = route.isEmpty ? null : route.first;
    final end = route.isEmpty ? null : route.last;

    return FlutterMap(
      mapController: controller,
      options: route.length >= 2 && controller == null
          // Zoom so the whole route fits, with some room around it.
          ? MapOptions(
              initialCameraFit: CameraFit.coordinates(
                coordinates: route,
                padding: const EdgeInsets.all(40),
                maxZoom: 17,
              ),
            )
          : MapOptions(
              initialCenter: end ?? _dhakaCenter,
              initialZoom: end == null ? 11.5 : 16,
            ),
      children: [
        const DarkTileLayer(),
        if (route.length >= 2)
          PolylineLayer(
            polylines: [
              Polyline(points: route, color: colors.primary, strokeWidth: 5),
            ],
          ),
        MarkerLayer(
          markers: [
            if (start != null && route.length >= 2)
              Marker(
                point: start,
                width: 14,
                height: 14,
                child: _Dot(color: colors.onSurface, border: colors.primary),
              ),
            if (end != null)
              Marker(
                point: end,
                width: 22,
                height: 22,
                child: _Dot(color: colors.primary, border: colors.onSurface),
              ),
          ],
        ),
        const MapCredit(),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.border});

  final Color color;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: border, width: 3),
      ),
    );
  }
}
