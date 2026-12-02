import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/charging_stations.dart';
import '../../providers/location_provider.dart';
import '../../theme/app_spacing.dart';
import '../../utils/number_format.dart';
import '../../widgets/dark_map.dart';
import '../../widgets/glass_panel.dart';
import '../../theme/app_icons.dart';

/// Garage → Charging map: every charger in Bangladesh, filtered by area
/// (All · Dhaka · Outside Dhaka · Chattogram · Cox’s Bazar…). The map
/// zooms to the filtered stations; the list below is sorted by distance
/// from you. Directions opens Google Maps. No live availability.
class ChargingMapScreen extends ConsumerStatefulWidget {
  const ChargingMapScreen({super.key});

  static const path = '/garage/map';

  @override
  ConsumerState<ChargingMapScreen> createState() => _ChargingMapScreenState();
}

class _ChargingMapScreenState extends ConsumerState<ChargingMapScreen> {
  StationFilter _filter = StationFilter.all;

  static LatLng _pointOf(ChargingStation station) =>
      LatLng(station.latitude, station.longitude);

  @override
  Widget build(BuildContext context) {
    // AsyncValue: loading / data / error. `.value` is null while loading
    // or on error, so the screen works with or without a location.
    final myLocation = ref.watch(currentLocationProvider).value;
    final textTheme = Theme.of(context).textTheme;

    final filtered = [
      for (final station in ChargingStations.all)
        if (_filter.matches(station)) station,
    ];
    // Each station + its distance (null if we don't know where you are),
    // closest first.
    final stations = [
      for (final station in filtered)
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
            height: 300,
            child: _StationMap(
              // A new key per filter: the map starts again, framing the
              // filtered stations.
              key: ValueKey(_filter),
              stations: filtered,
              myLocation: myLocation,
              onStationTap: (station, km) => _showStation(context, station, km),
            ),
          ),
          // The filter chips, in one scrolling row.
          SizedBox(
            height: 56,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              itemCount: StationFilter.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (context, index) {
                final filter = StationFilter.values[index];
                return ChoiceChip(
                  label: Text(filter.label),
                  selected: filter == _filter,
                  onSelected: (_) => setState(() => _filter = filter),
                );
              },
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.bottomClearance,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(
                    '${stations.length} '
                    '${stations.length == 1 ? 'station' : 'stations'}'
                    '${myLocation == null ? ' · turn on location to see distances' : ''}',
                    style: textTheme.bodySmall?.copyWith(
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

  /// A bottom sheet with the station's details and a Directions button.
  void _showStation(BuildContext context, ChargingStation station, double? km) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true, // above the tab bar, not under it
      builder: (sheetContext) => _StationSheet(station: station, km: km),
    );
  }
}

/// The map: OpenStreetMap tiles (darkened), a pin per station, and you.
class _StationMap extends StatelessWidget {
  const _StationMap({
    super.key,
    required this.stations,
    required this.myLocation,
    required this.onStationTap,
  });

  final List<ChargingStation> stations;
  final LatLng? myLocation;
  final void Function(ChargingStation station, double? km) onStationTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final me = myLocation;

    return FlutterMap(
      // Frame the stations shown (one station: zoom in on it).
      options: stations.length >= 2
          ? MapOptions(
              initialCameraFit: CameraFit.coordinates(
                coordinates: [
                  for (final s in stations) LatLng(s.latitude, s.longitude),
                ],
                padding: const EdgeInsets.all(AppSpacing.xl),
                maxZoom: 14,
              ),
            )
          : MapOptions(
              initialCenter: stations.isEmpty
                  ? const LatLng(23.8041, 90.4152)
                  : LatLng(stations.first.latitude, stations.first.longitude),
              initialZoom: 13,
            ),
      // Layers, drawn bottom to top (like a Stack).
      children: [
        const DarkTileLayer(),
        MarkerLayer(
          markers: [
            for (final station in stations)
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
                    AppIcons.chargingFill,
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
        const MapCredit(),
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
          Icon(AppIcons.charging, color: colors.primary),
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
                icon: const Icon(AppIcons.directions),
                label: const Text('Directions'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
