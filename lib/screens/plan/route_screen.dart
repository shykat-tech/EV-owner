import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/destinations.dart';
import '../../models/trip_plan.dart';
import '../../providers/plan_provider.dart';
import '../../providers/trips_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../utils/number_format.dart';
import '../../widgets/motion.dart';
import '../../widgets/planned_route_map.dart';
import '../garage/live_trip_screen.dart';

/// Plan → the route: the map drawing itself on top, then distance, time
/// and stops, and a timeline from here to there with every charge.
class RouteScreen extends ConsumerWidget {
  const RouteScreen({super.key, required this.request});

  final PlanRequest request;

  static const path = '/plan/route';

  /// `/plan/route?to=coxs-bazar&battery=80`
  static String location(String destinationId, int batteryPercent) =>
      '$path?to=$destinationId&battery=$batteryPercent';

  Future<void> _start(BuildContext context, WidgetRef ref) async {
    HapticFeedback.mediumImpact();
    final started = await ref.read(liveTripProvider.notifier).start();
    if (!context.mounted) return;
    if (started) {
      context.go(LiveTripScreen.path);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Turn on location and allow EV Club to record trips.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final destination = Destinations.byId(request.destinationId);
    final plan = ref.watch(tripPlanProvider(request));
    final mapHeight = MediaQuery.sizeOf(context).height * 0.42;

    return Scaffold(
      extendBodyBehindAppBar: true, // the map runs under the back button
      appBar: AppBar(backgroundColor: Colors.transparent),
      // AsyncValue.when: one branch each for loading, error and data
      // (like React Query's isLoading / error / data).
      body: plan.when(
        loading: () => _Loading(to: destination?.name ?? ''),
        error: (error, _) =>
            _Failed(onRetry: () => ref.invalidate(tripPlanProvider(request))),
        data: (plan) => ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
          children: [
            SizedBox(
              height: mapHeight,
              child: PlannedRouteMap(plan: plan),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: staggered([
                  Text(
                    'To ${destination?.name ?? ''}',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _Summary(plan: plan),
                  if (plan.approximate) ...[
                    const SizedBox(height: AppSpacing.md),
                    const _Note(
                      icon: AppIcons.warning,
                      text:
                          'Offline: this is an estimate from a straight '
                          'line. Connect to the internet for the real road.',
                    ),
                  ],
                  if (plan.needsPortableCharger) ...[
                    const SizedBox(height: AppSpacing.md),
                    const _Note(
                      icon: AppIcons.warning,
                      text:
                          'No charger on part of this route. Bring your '
                          'portable charger: on a normal socket it takes '
                          'about 10 hours or more, so plan an overnight stop.',
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  _Timeline(plan: plan, destination: destination?.name ?? ''),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton.icon(
                    onPressed: () => _start(context, ref),
                    icon: const Icon(AppIcons.navigation),
                    label: const Text('Start this trip'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Range from your car’s real-world figure. We plan to '
                    'arrive at every charger with at least '
                    '${TripPlanner.reservePercent.round()}% and charge to '
                    '${TripPlanner.chargeToPercent.round()}%.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.textTertiary),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// While the route loads: a calm message on black.
class _Loading extends StatelessWidget {
  const _Loading({required this.to});

  final String to;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(strokeWidth: 2),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Finding the best route to $to…',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Couldn’t plan this route.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}

/// Four numbers: distance, drive time, stops, arrival.
class _Summary extends StatelessWidget {
  const _Summary({required this.plan});

  final TripPlan plan;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final stops = plan.stops.length;

    Widget stat(String value, String label) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w400),
          ),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: AppColors.textTertiary,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            stat(formatKm(plan.distanceKm), 'DISTANCE'),
            stat(formatDuration(plan.driveTime), 'DRIVING'),
            stat('$stops', stops == 1 ? 'CHARGE' : 'CHARGES'),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Leave now, arrive ${formatTime(plan.arriveAt)} with '
          '${plan.arrivePercent.round()}%'
          '${stops == 0 ? '' : ' (charging ${formatDuration(plan.chargeTime)})'}.',
          style: textTheme.bodyLarge,
        ),
      ],
    );
  }
}

/// A warning line with an icon.
class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: ShapeDecoration(
        color: AppColors.surfaceHigh,
        shape: AppShapes.continuous(AppRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textPrimary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

/// Start → each charge → destination, joined by a vertical line.
class _Timeline extends StatelessWidget {
  const _Timeline({required this.plan, required this.destination});

  final TripPlan plan;
  final String destination;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _TimelineRow(
          node: const _Node(icon: null),
          title: 'Start',
          detail: 'Leave with ${plan.startPercent.round()}%',
        ),
        for (final stop in plan.stops)
          stop.kind == StopKind.charger
              ? _TimelineRow(
                  node: const _Node(icon: AppIcons.chargingFill, bright: true),
                  title: stop.station!.name,
                  detail:
                      '${stop.station!.area} · km ${stop.alongKm.round()}\n'
                      'Arrive ${stop.arrivePercent.round()}% → charge to '
                      '${stop.leavePercent.round()}% · '
                      '~${formatDuration(stop.chargeTime)} at '
                      '${stop.station!.powerKw} kW',
                )
              : _TimelineRow(
                  node: const _Node(icon: AppIcons.warning, bright: true),
                  title: 'No charger in reach',
                  detail:
                      'Around km ${stop.alongKm.round()}: charge with your '
                      'portable charger to ${stop.leavePercent.round()}%, '
                      '~${formatDuration(stop.chargeTime)}',
                ),
        _TimelineRow(
          node: const _Node(icon: AppIcons.place),
          title: destination,
          detail:
              'Arrive ${formatTime(plan.arriveAt)} with '
              '${plan.arrivePercent.round()}%',
          last: true,
        ),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.node,
    required this.title,
    required this.detail,
    this.last = false,
  });

  final Widget node;
  final String title;
  final String detail;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // IntrinsicHeight: the line on the left is as tall as the text.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 32,
            child: Column(
              children: [
                node,
                if (!last)
                  Expanded(
                    child: Container(width: 1.5, color: AppColors.hairline),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A round node on the timeline: a dot (no icon) or an icon in a circle.
class _Node extends StatelessWidget {
  const _Node({required this.icon, this.bright = false});

  final IconData? icon;
  final bool bright;

  @override
  Widget build(BuildContext context) {
    final glyph = icon;
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bright ? AppColors.accent : AppColors.surfaceHighest,
      ),
      child: glyph == null
          ? Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accent,
              ),
            )
          : Icon(
              glyph,
              size: 16,
              color: bright ? AppColors.onAccent : AppColors.textPrimary,
            ),
    );
  }
}
