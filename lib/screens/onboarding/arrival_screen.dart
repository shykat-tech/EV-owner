import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/owner.dart';
import '../../providers/owner_provider.dart';
import '../../data/demo_trips.dart';
import '../../data/member_accounts.dart';
import '../../providers/sign_in_provider.dart';
import '../../providers/streak_provider.dart';
import '../../providers/trips_provider.dart';
import '../../services/notification_service.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/car_image.dart';

/// The last sign-in scene, about 2.6 s: "Welcome, Rahim." and the owner's
/// own car glides in from the right, in its colour. Then Home opens by
/// itself, with no button to press.
///
/// One AnimationController (a 0 → 1 timeline) drives everything; each
/// element moves during its own [Interval] of it.
class ArrivalScreen extends ConsumerStatefulWidget {
  const ArrivalScreen({super.key});

  /// How long the scene plays before Home.
  static const duration = Duration(milliseconds: 2600);

  @override
  ConsumerState<ArrivalScreen> createState() => _ArrivalScreenState();
}

class _ArrivalScreenState extends ConsumerState<ArrivalScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  // Each is a 0 → 1 value that moves during part of the timeline.
  late final Animation<double> _greeting; // 0–30%: "Welcome,"
  late final Animation<double> _name; // 10–45%: the name
  late final Animation<double> _car; // 25–80%: the car glides in
  late final Animation<double> _caption; // 55–85%: "Your BYD Seal…"

  /// Read once: the account found on the Phone step.
  late final Owner? _owner = ref.read(signInProvider);

  Animation<double> _part(double begin, double end, Curve curve) =>
      CurvedAnimation(
        parent: _controller,
        curve: Interval(begin, end, curve: curve),
      );

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: ArrivalScreen.duration,
    );
    _greeting = _part(0.0, 0.3, Curves.easeOutCubic);
    _name = _part(0.1, 0.45, Curves.easeOutCubic);
    // easeOutQuart: fast at first, then a long, soft stop, like a car
    // coasting to a halt.
    _car = _part(0.25, 0.8, Curves.easeOutQuart);
    _caption = _part(0.55, 0.85, Curves.easeOut);

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) _enterClub();
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _enterClub() async {
    final owner = _owner;
    if (owner == null) return;
    HapticFeedback.mediumImpact(); // a soft "you're in"
    // Signed in: now is the moment to ask for notification permission
    // (not on first launch), for document reminders.
    await ref.read(notificationServiceProvider).requestPermission();
    if (!mounted) return; // the screen may be gone after the dialog
    // Demo: give the account its streak history (before the owner is
    // saved, so those days' badges count as already seen).
    final now = DateTime.now();
    await ref
        .read(checkInsProvider.notifier)
        .addAll(MemberAccounts.demoActiveDays(owner.phone, now));
    // …and its past trips, for the trip list.
    await ref
        .read(tripsProvider.notifier)
        .addAll(DemoTrips.forAccount(owner.phone, now));
    if (!mounted) return;
    // Saving the owner makes the router's redirect open Home.
    await ref.read(ownerProvider.notifier).save(owner);
  }

  @override
  Widget build(BuildContext context) {
    final owner = _owner;
    // No account (e.g. after a hot restart): the router sends us back.
    if (owner == null) return const Scaffold();

    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: DecoratedBox(
        // Soft studio light from the top right, like on Home.
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(1, -1),
            radius: 1.3,
            colors: [
              colors.onSurface.withValues(alpha: 0.10),
              colors.onSurface.withValues(alpha: 0),
            ],
          ),
        ),
        child: SafeArea(
          // AnimatedBuilder: rebuilds `builder` on every frame of _controller.
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Spacer(flex: 3),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Rise(
                          t: _greeting.value,
                          child: Text(
                            'Welcome,',
                            style: textTheme.displaySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        _Rise(
                          t: _name.value,
                          child: Text(
                            '${owner.firstName}.',
                            style: textTheme.displaySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  // The car: from 40% of the screen to the right, into place,
                  // growing from 92% to full size.
                  Opacity(
                    opacity: _car.value,
                    child: FractionalTranslation(
                      translation: Offset(0.4 * (1 - _car.value), 0),
                      child: Transform.scale(
                        scale: 0.92 + 0.08 * _car.value,
                        child: SizedBox(
                          height: 200,
                          width: double.infinity,
                          child: CarImage(
                            imagePath: owner.car.imagePath,
                            colour: owner.car.colour,
                            colourName: owner.car.colourName,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Center(
                    child: _Rise(
                      t: _caption.value,
                      child: Text(
                        'Your ${owner.car.displayName} is ready.',
                        style: textTheme.bodyLarge?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(flex: 3),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Fades [child] in and lifts it 12 px as [t] goes 0 → 1.
class _Rise extends StatelessWidget {
  const _Rise({required this.t, required this.child});

  final double t;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: t.clamp(0.0, 1.0),
      child: Transform.translate(offset: Offset(0, 12 * (1 - t)), child: child),
    );
  }
}
