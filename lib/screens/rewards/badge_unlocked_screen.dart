import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/badge_catalog.dart';
import '../../providers/owner_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/badge_medal.dart';
import 'share_badge.dart';

/// The moment a badge unlocks, full screen, once: the medal spins in from
/// far away, lands with a thud (haptic), light sweeps across it, then the
/// title, the reward, Share and Done.
///
/// Opened by AppShell when `newBadgesProvider` has something.
class BadgeUnlockedScreen extends ConsumerStatefulWidget {
  const BadgeUnlockedScreen({super.key, required this.badgeId, this.more = 0});

  static String location(String badgeId, {int more = 0}) =>
      '/badge-unlocked/$badgeId${more > 0 ? '?more=$more' : ''}';

  final String badgeId;

  /// Other badges unlocked at the same time (shown as "+ 2 more").
  final int more;

  @override
  ConsumerState<BadgeUnlockedScreen> createState() =>
      _BadgeUnlockedScreenState();
}

class _BadgeUnlockedScreenState extends ConsumerState<BadgeUnlockedScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  Animation<double> _part(double begin, double end, Curve curve) =>
      CurvedAnimation(
        parent: _controller,
        curve: Interval(begin, end, curve: curve),
      );

  late final _flyIn = _part(0, 0.55, Curves.easeOutCubic); // spin + grow
  late final _land = _part(0, 0.55, Curves.easeOutBack); // size, overshoot
  late final _glow = _part(0.3, 0.7, Curves.easeOut);
  late final _sweep = _part(0.55, 0.9, Curves.easeInOut); // light across
  late final _text = _part(0.55, 0.85, Curves.easeOutCubic);
  late final _buttons = _part(0.75, 1, Curves.easeOut);

  bool _landed = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      // The thud: once, the moment the medal lands.
      if (!_landed && _controller.value >= 0.55) {
        _landed = true;
        HapticFeedback.heavyImpact();
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final badge = BadgeCatalog.byId(widget.badgeId);
    final owner = ref.watch(ownerProvider);
    if (badge == null || owner == null) return const Scaffold();

    final reward = badge.reward;
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final rise = _text.value;
          return Stack(
            fit: StackFit.expand,
            children: [
              // A soft white glow behind the medal.
              Opacity(
                opacity: _glow.value,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0, -0.35),
                      radius: 0.75,
                      colors: [AppColors.studioLight, AppColors.background],
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      const Spacer(),
                      // Two full turns while it flies in, then still.
                      Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0015)
                          ..rotateY((1 - _flyIn.value) * math.pi * 4)
                          ..scaleByDouble(
                            0.2 + 0.8 * _land.value,
                            0.2 + 0.8 * _land.value,
                            1,
                            1,
                          ),
                        child: Opacity(
                          opacity: _flyIn.value.clamp(0.0, 1.0),
                          child: BadgeMedal(
                            badge: badge,
                            unlocked: true,
                            size: 200,
                            // -0.3 → 1.3: the light band crosses once.
                            sheen: -0.3 + 1.6 * _sweep.value,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Opacity(
                        opacity: rise,
                        child: Transform.translate(
                          offset: Offset(0, 16 * (1 - rise)),
                          child: Column(
                            children: [
                              Text(
                                'NEW BADGE',
                                style: textTheme.labelSmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                  letterSpacing: 2.5,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                badge.title,
                                textAlign: TextAlign.center,
                                style: textTheme.displaySmall,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                badge.description,
                                textAlign: TextAlign.center,
                                style: textTheme.bodyLarge?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              if (reward != null) ...[
                                const SizedBox(height: AppSpacing.md),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(AppIcons.gift, size: 18),
                                    const SizedBox(width: AppSpacing.sm),
                                    Flexible(
                                      child: Text(
                                        '${reward.offer} · ${reward.partnerName}',
                                        style: textTheme.titleSmall,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              if (widget.more > 0) ...[
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  '+ ${widget.more} more '
                                  '${widget.more == 1 ? 'badge' : 'badges'} '
                                  'in Rewards',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const Spacer(),
                      Opacity(
                        opacity: _buttons.value,
                        child: Column(
                          children: [
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: () => context.pop(),
                                child: const Text('Done'),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () =>
                                  shareBadge(badge, owner.car.displayName),
                              icon: const Icon(AppIcons.share),
                              label: const Text('Share'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
