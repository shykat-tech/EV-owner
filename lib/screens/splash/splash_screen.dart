import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/car_catalog.dart';
import '../../providers/owner_provider.dart';
import '../../widgets/ev_club_logo.dart';

/// First screen on every launch: an animated logo, then Home or onboarding.
///
/// - First launch (no owner yet): EV Club logo.
/// - After onboarding: the owner's car brand, if that brand is enabled;
///   otherwise the EV Club logo.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  static const _duration = Duration(milliseconds: 1800);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(ownerProvider);
    final brand = owner == null ? null : CarCatalog.brandNamed(owner.car.brand);
    final showBrand = brand != null && brand.isEnabled;

    final Widget logo = showBrand
        ? BrandWordmark(brand: brand.name)
        : const EvClubLogo(size: 88);

    return Scaffold(
      body: Center(
        // TweenAnimationBuilder: animates a value from `begin` to `end`
        // once, and rebuilds `builder` on every frame with the current value.
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: _duration,
          // When the animation is done, leave the splash.
          onEnd: () => context.go(owner == null ? '/onboarding' : '/home'),
          // `child` is built once and passed into builder every frame:
          // only the Opacity/Transform around it are rebuilt (cheaper).
          child: logo,
          builder: (context, t, child) {
            // Appear during the first 60% of the time, then hold still.
            final appear = Curves.easeOutCubic.transform(
              (t / 0.6).clamp(0.0, 1.0),
            );
            return Opacity(
              opacity: appear,
              child: Transform.scale(scale: 0.85 + 0.15 * appear, child: child),
            );
          },
        ),
      ),
    );
  }
}
