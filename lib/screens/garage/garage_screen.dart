import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/charging_stations.dart';
import '../../models/car.dart';
import '../../models/vehicle_document.dart';
import '../../providers/charging_provider.dart';
import '../../providers/documents_provider.dart';
import '../../providers/owner_provider.dart';
import '../../providers/trips_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/number_format.dart';
import '../../widgets/dark_map.dart';
import 'charging_log_screen.dart';
import 'charging_map_screen.dart';
import 'live_trip_screen.dart';
import 'trips_screen.dart';
import '../../theme/app_icons.dart';
import '../../widgets/motion.dart';

/// Garage tab (Configurator direction): a bento grid of tiles, each led
/// by its number. Car on a measured grid, documents, charging, trips, map.
class GarageScreen extends ConsumerWidget {
  const GarageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final car = ref.watch(ownerProvider)?.car;
    final documents = ref.watch(documentsProvider);
    final sessions = ref.watch(chargingProvider);
    final thisMonth = ref.watch(thisMonthChargingProvider);
    final tripTotals = ref.watch(tripTotalsProvider);
    final live = ref.watch(liveTripProvider);
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final today = DateTime.now();

    // How many documents need attention (due soon or expired).
    final attention = documents
        .where((d) => d.status(today) != DocumentStatus.valid)
        .length;

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.md,
          MediaQuery.paddingOf(context).top + AppSpacing.md,
          AppSpacing.md,
          AppSpacing.bottomClearance,
        ),
        children: staggered([
          Text(
            'GARAGE${car == null ? '' : ' / ${car.displayName}'}'.toUpperCase(),
            style: textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
              letterSpacing: 2,
            ),
          ),
          Text('Garage', style: textTheme.displaySmall),
          const SizedBox(height: AppSpacing.md),
          if (car != null) _CarTile(car: car),
          const SizedBox(height: AppSpacing.sm),
          _Tile(
            label: attention > 0
                ? 'DOCUMENTS · $attention NEED ATTENTION'
                : 'DOCUMENTS',
            highlight: attention > 0 ? AppColors.warning : null,
            onTap: () => context.go('/garage/documents'),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _BigNumber('${documents.length}'),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _TileText(
                    title: 'Documents',
                    subtitle: documents.isEmpty
                        ? 'Add your tax token, insurance and more'
                        : 'Next: ${documents.first.type.label}, '
                              '${documents.first.describe(today).toLowerCase()}',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          // Two tiles side by side. IntrinsicHeight: both as tall as the
          // taller one (like align-items: stretch in a flex row).
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _Tile(
                    label: 'CHARGING',
                    onTap: () => context.go(ChargingLogScreen.path),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _BigNumber(formatNumber(thisMonth.kWh), unit: 'kWh'),
                        const SizedBox(height: AppSpacing.sm),
                        _MiniBars(
                          values: [
                            for (final s in sessions.take(7).toList().reversed)
                              s.kWh,
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _TileText(
                          title: 'Charging log',
                          subtitle: formatTaka(thisMonth.costBdt),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _Tile(
                    label: live != null ? '● RECORDING' : 'TRIPS',
                    highlight: live != null ? colors.primary : null,
                    onTap: () => context.go(
                      live != null ? LiveTripScreen.path : TripsScreen.path,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _BigNumber(
                          formatNumber(
                            live?.distanceKm ?? tripTotals.km,
                            // One decimal only for short distances.
                            decimals: (live?.distanceKm ?? tripTotals.km) < 100
                                ? 1
                                : 0,
                          ),
                          unit: 'km',
                        ),
                        // Same space the charging tile uses for its bars,
                        // so both titles line up.
                        const SizedBox(
                          height: _MiniBars.height + AppSpacing.md,
                        ),
                        _TileText(
                          title: 'Trips',
                          subtitle: live != null
                              ? 'Trip in progress'
                              : '${tripTotals.trips} recorded',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _Tile(
            label: '${ChargingStations.all.length} STATIONS IN BANGLADESH',
            onTap: () => context.go(ChargingMapScreen.path),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRSuperellipse(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: const SizedBox(height: 110, child: _MiniMap()),
                ),
                const SizedBox(height: AppSpacing.sm),
                const _TileText(
                  title: 'Charging map',
                  subtitle: 'Distance, power, directions',
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

/// A bento tile: hairline border (or a coloured one to [highlight]),
/// a small caps label on top, then [child].
class _Tile extends StatelessWidget {
  const _Tile({
    required this.label,
    required this.child,
    required this.onTap,
    this.highlight,
  });

  final String label;
  final Widget child;
  final VoidCallback onTap;
  final Color? highlight;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      // Filled, no border: tiles stand out by tone, not by lines.
      color: colors.surfaceContainerHigh,
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        // No border, ever: a highlight only brightens the label.
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: highlight ?? colors.onSurfaceVariant,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// "186 kWh": a big number with a small unit.
class _BigNumber extends StatelessWidget {
  const _BigNumber(this.value, {this.unit});

  final String value;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    // Text.rich: one text with differently styled parts (like nested <span>s).
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text.rich(
        TextSpan(
          text: value,
          style: textTheme.headlineLarge?.copyWith(
            fontFamily: textTheme.titleLarge?.fontFamily, // sans numerals
            fontWeight: FontWeight.w600,
          ),
          children: [
            if (unit != null)
              TextSpan(
                text: ' $unit',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TileText extends StatelessWidget {
  const _TileText({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: textTheme.titleSmall),
        Text(
          subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Tiny bar chart of the last sessions' kWh (oldest → newest).
class _MiniBars extends StatelessWidget {
  const _MiniBars({required this.values});

  final List<double> values;

  static const double height = 28;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final max = values.isEmpty
        ? 1.0
        : values.reduce((a, b) => a > b ? a : b).clamp(1.0, double.infinity);

    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Always 7 slots; empty ones are flat grey stubs.
          for (var i = 0; i < 7; i++) ...[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              child: Container(
                height: i < values.length
                    ? 4 + (height - 4) * values[i] / max
                    : 4,
                decoration: BoxDecoration(
                  color: i < values.length
                      ? colors.primary
                      : colors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The car from a second angle, on a measured grid like a configurator.
class _CarTile extends StatelessWidget {
  const _CarTile({required this.car});

  final Car car;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final side = car.imagePath;
    final angle = car.angleImagePath;

    Widget image;
    if (side == null || angle == null) {
      image = Icon(AppIcons.car, size: 96, color: colors.primary);
    } else {
      image = Image.asset(
        angle,
        fit: BoxFit.contain,
        // No three-quarter photo yet: show the side view facing the
        // other way, so it still differs from Home.
        errorBuilder: (context, error, stack) => Transform.flip(
          flipX: true,
          child: Image.asset(side, fit: BoxFit.contain),
        ),
      );
    }

    return Container(
      height: 180,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh, // filled, no border
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      clipBehavior: Clip.antiAlias,
      // CustomPaint: draw the grid lines ourselves (like <canvas>).
      child: CustomPaint(
        painter: _GridPainter(color: colors.primary.withValues(alpha: 0.1)),
        child: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.lg,
                ),
                child: image,
              ),
            ),
            Positioned(
              left: AppSpacing.md,
              bottom: AppSpacing.sm,
              child: Text(
                '${car.displayName} · ${car.colourName}'.toUpperCase(),
                style: textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  letterSpacing: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Draws a square grid every 20 px.
class _GridPainter extends CustomPainter {
  const _GridPainter({required this.color});

  final Color color;

  static const double _step = 20;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = 0.0; x <= size.width; x += _step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y <= size.height; y += _step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  /// Only repaint if the colour changed.
  @override
  bool shouldRepaint(_GridPainter oldDelegate) => oldDelegate.color != color;
}

/// A small, non-interactive map with every station.
class _MiniMap extends StatelessWidget {
  const _MiniMap();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // IgnorePointer: taps go to the tile, not the map.
    return IgnorePointer(
      child: FlutterMap(
        options: const MapOptions(
          initialCenter: LatLng(23.8041, 90.4152),
          initialZoom: 10.5,
          interactionOptions: InteractionOptions(flags: InteractiveFlag.none),
        ),
        children: [
          const DarkTileLayer(),
          MarkerLayer(
            markers: [
              for (final station in DhakaStations.all)
                Marker(
                  point: LatLng(station.latitude, station.longitude),
                  width: 10,
                  height: 10,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,
                    ),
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
