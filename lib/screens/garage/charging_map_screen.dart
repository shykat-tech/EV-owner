import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/charging_stations.dart';
import '../../providers/location_provider.dart';
import '../../theme/app_spacing.dart';
import '../../utils/number_format.dart';
import '../../widgets/glass_panel.dart';

/// Garage → Charging map: Dhaka stations on an OpenStreetMap map, plus a
/// list sorted by distance from you. Directions opens Google Maps.
/// No live availability (fixed list): CLAUDE.md flow 4.
class ChargingMapScreen extends ConsumerWidget {
  const ChargingMapScreen({super.key});

  static const path = '/garage/map';
  static const _dhakaCenter = LatLng(23.8041, 90.4152);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // AsyncValue: loading / data / error. `.value` is null while loading
    // or on error, so the screen works with or without a location.
    final myLocation = ref.watch(currentLocationProvider).value;

    // Each station + its distance (null if we don't know where you are),
    // closest first.
    final stations = [
      for (final station in DhakaStations.all)
        (
          station: station,
          km: myLocation == null
              ? null
              : distanceKm(myLocation, _pointOf(station)),
        ),
    ]..sort((a, b) => (a.km ?? 0).compareTo(b.km ?? 0));

    return Scaffold(
      appBar: AppBar(title: const Text('Charging map')),
      body: Column(
        children: [
          SizedBox(
            height: 280,
            child: _StationMap(
              center: myLocation ?? _dhakaCenter,
              myLocation: myLocation,
              onStationTap: (station, km) => _showStation(context, station, km),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.bottomClearance,
              ),
              children: [
                if (myLocation == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Text(
                      'Turn on location to see distances.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                for (final item in stations)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _StationRow(
                      station: item.station,
                      km: item.km,
                      onTap: () => _showStation(context, item.station, item.km),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static LatLng _pointOf(ChargingStation station) =>
      LatLng(station.latitude, station.longitude);

  /// A bottom sheet with the station's details and a Directions button.
  void _showStation(BuildContext context, ChargingStation station, double? km) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => _StationSheet(station: station, km: km),
    );
  }
}

/// The map: OpenStreetMap tiles (darkened), a pin per station, and you.
class _StationMap extends StatelessWidget {
  const _StationMap({
    required this.center,
    required this.myLocation,
    required this.onStationTap,
  });

  final LatLng center;
  final LatLng? myLocation;
  final void Function(ChargingStation station, double? km) onStationTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final me = myLocation;

    return FlutterMap(
      options: MapOptions(initialCenter: center, initialZoom: 11.5),
      // Layers, drawn bottom to top (like a Stack).
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          // OpenStreetMap asks every app to identify itself.
          userAgentPackageName: 'com.codesign.ev_club',
          // Inverts the light map tiles to match our dark theme.
          tileBuilder: darkModeTileBuilder,
        ),
        MarkerLayer(
          markers: [
            for (final station in DhakaStations.all)
              Marker(
                point: LatLng(station.latitude, station.longitude),
                width: 40,
                height: 40,
                child: GestureDetector(
                  onTap: () => onStationTap(
                    station,
                    me == null
                        ? null
                        : distanceKm(
                            me,
                            LatLng(station.latitude, station.longitude),
                          ),
                  ),
                  child: Icon(
                    Icons.ev_station,
                    color: colors.primary,
                    size: 32,
                  ),
                ),
              ),
            if (me != null)
              Marker(
                point: me,
                width: 20,
                height: 20,
                child: Container(
                  decoration: BoxDecoration(
                    color: colors.onSurface,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.primary, width: 3),
                  ),
                ),
              ),
          ],
        ),
        // OpenStreetMap's licence requires showing this credit.
        const _MapCredit(),
      ],
    );
  }
}

class _StationRow extends StatelessWidget {
  const _StationRow({required this.station, required this.km, this.onTap});

  final ChargingStation station;
  final double? km;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final distance = km;

    return GlassPanel(
      onTap: onTap,
      child: Row(
        children: [
          Icon(Icons.ev_station_outlined, color: colors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(station.name, style: textTheme.titleSmall),
                Text(
                  '${station.area} · ${station.powerKw} kW',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (distance != null)
            Text(
              '${formatNumber(distance, decimals: 1)} km',
              style: textTheme.labelLarge,
            ),
        ],
      ),
    );
  }
}

class _StationSheet extends StatelessWidget {
  const _StationSheet({required this.station, required this.km});

  final ChargingStation station;
  final double? km;

  /// Opens Google Maps (app or website) with directions to the station.
  Future<void> _openDirections(BuildContext context) async {
    final url = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '${station.latitude},${station.longitude}',
    });
    final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Couldn't open Google Maps")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final distance = km;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(station.name, style: textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.xs),
            Text(
              [
                station.area,
                '${station.powerKw} kW',
                if (distance != null)
                  '${formatNumber(distance, decimals: 1)} km away',
              ].join(' · '),
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _openDirections(context),
                icon: const Icon(Icons.directions),
                label: const Text('Directions'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small "© OpenStreetMap contributors" label in the map's corner.
/// FittedBox: shrinks on narrow screens instead of overflowing.
class _MapCredit extends StatelessWidget {
  const _MapCredit();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Align(
      alignment: Alignment.bottomRight,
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
