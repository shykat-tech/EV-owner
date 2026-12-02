import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/badges_provider.dart';
import '../../providers/charging_provider.dart';
import '../../providers/concierge_provider.dart';
import '../../providers/documents_provider.dart';
import '../../providers/owner_provider.dart';
import '../../providers/rsvp_provider.dart';
import '../../providers/sign_in_provider.dart';
import '../../providers/streak_provider.dart';
import '../../providers/trips_provider.dart';
import '../../services/notification_service.dart';
import '../../theme/app_accent.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../widgets/badge_medal.dart';
import '../../theme/app_icons.dart';
import '../../widgets/motion.dart';
import '../../widgets/sos_button.dart';
import '../sos/sos_screen.dart';

/// Profile (opened from the avatar on Home, over the tabs): the owner's
/// name, earned medals, QR pass, SOS and details.
/// Emergency contacts and language come later.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  /// Signs out: forgets this owner and their data on the phone, back to
  /// Welcome. (Phase 8: the data stays on the server and comes back on
  /// the next sign-in.)
  Future<void> _signOut(WidgetRef ref) async {
    // Clear the owner's data and the sign-in step first...
    await ref.read(documentsProvider.notifier).clearAll();
    await ref.read(chargingProvider.notifier).clearAll();
    await ref.read(rsvpProvider.notifier).clearAll();
    ref.read(conciergeProvider.notifier).clearAll();
    ref.read(liveTripProvider.notifier).discard();
    await ref.read(tripsProvider.notifier).clearAll();
    ref.invalidate(signInProvider);
    await ref.read(seenBadgesProvider.notifier).clear();
    await ref.read(checkInsProvider.notifier).clear();
    // ...and the owner LAST: once the owner is gone, the router's redirect
    // closes this screen, and `ref` can't be used any more.
    await ref.read(ownerProvider.notifier).clear();
  }

  /// Asks for permission if needed, then shows a notification right away,
  /// so you can check reminders work without waiting 30 days.
  Future<void> _testNotification(BuildContext context, WidgetRef ref) async {
    final notifications = ref.read(notificationServiceProvider);
    final allowed = await notifications.requestPermission();
    if (allowed) {
      await notifications.showTest();
      return;
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Notifications are off. Turn them on in Settings → Apps → EV Club.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(ownerProvider);
    if (owner == null) return const SizedBox.shrink();

    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    final accent = AppAccent.of(context);

    return Scaffold(
      // The back chevron floats over the glow (no bar background).
      extendBodyBehindAppBar: true,
      appBar: AppBar(backgroundColor: Colors.transparent),
      body: DecoratedBox(
        // A soft silver glow behind the card, like a product shot.
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.55),
            radius: 0.9,
            colors: [
              accent.base.withValues(alpha: 0.35),
              colors.surface.withValues(alpha: 0),
            ],
          ),
        ),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            MediaQuery.paddingOf(context).top + AppSpacing.xxl,
            AppSpacing.lg,
            AppSpacing.xxl, // no tab bar on this page
          ),
          children: staggered([
            // The big name, the owner's medals, then the QR pass.
            Text(
              owner.name,
              textAlign: TextAlign.center,
              style: textTheme.headlineLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Member since ${formatMonthShort(owner.joinedAt)} '
              '${owner.joinedAt.year} · ${owner.car.displayName}',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const _EarnedMedals(),
            const SizedBox(height: AppSpacing.lg),
            Center(
              child: FilledButton.icon(
                onPressed: () => context.push('/profile/pass'),
                icon: const Icon(AppIcons.qrCode),
                label: const Text('Show my QR'),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            // Emergency SOS: hold the red button for 3 seconds.
            const _SosPanel(),
            const SizedBox(height: AppSpacing.lg),
            // A quiet list with hairlines between rows (no panels).
            _ListRow(label: 'Mobile', value: owner.phone),
            _ListRow(
              label: 'Car details',
              // `?.toString()`: the plate as text, or null → "Add plate".
              value: owner.car.plate?.toString() ?? 'Add number plate',
              onTap: () => context.push('/profile/car'),
            ),
            _ListRow(
              label: 'Notifications',
              value: 'Send a test',
              onTap: () => _testNotification(context, ref),
            ),
            const _ListRow(label: 'Language', value: 'English'),
            const _ListRow(label: 'Emergency contacts', value: 'Coming soon'),
            const SizedBox(height: AppSpacing.lg),
            Center(
              child: TextButton(
                onPressed: () => _signOut(ref),
                style: TextButton.styleFrom(
                  foregroundColor: colors.onSurfaceVariant,
                  textStyle: textTheme.labelLarge,
                ),
                child: const Text('Sign out'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// The owner's earned medals in a row (newest first), or a hint about
/// the first one. Tapping opens Rewards (on the Home tab).
class _EarnedMedals extends ConsumerWidget {
  const _EarnedMedals();

  /// How many medals fit in the row; the rest show as "+3".
  static const _shown = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final earned = ref.watch(earnedBadgesProvider);
    final next = ref.watch(nextBadgeProvider);

    if (earned.isEmpty) {
      return Text(
        next == null
            ? ''
            : 'Your first badge: ${next.badge.title}, ${next.describe()}.',
        textAlign: TextAlign.center,
        style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
      );
    }

    final extra = earned.length - _shown;
    return Pressable(
      onTap: () => context.go('/rewards'),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final badge in earned.take(_shown))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: BadgeMedal(badge: badge.badge, unlocked: true, size: 52),
            ),
          if (extra > 0)
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.sm),
              child: Text(
                '+$extra',
                style: textTheme.titleSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The emergency panel: the SOS button (hold 3 s) and what it does.
/// The only red in the whole app.
class _SosPanel extends StatelessWidget {
  const _SosPanel();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: ShapeDecoration(
        color: AppColors.surfaceHigh,
        shape: AppShapes.continuous(AppRadius.lg),
      ),
      child: Row(
        children: [
          SosButton(onTriggered: () => context.push(SosScreen.path)),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Emergency SOS', style: textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  'Hold for 3 seconds. We share your location and help you '
                  'call 999 or a flatbed tow.',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One row of the profile list: label left, value right, hairline below.
/// With [onTap] it shows a chevron and is tappable.
class _ListRow extends StatelessWidget {
  const _ListRow({required this.label, required this.value, this.onTap});

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: colors.outline)),
        ),
        child: Row(
          children: [
            Text(label, style: textTheme.bodyLarge),
            const SizedBox(width: AppSpacing.md),
            // Expanded: the value takes the space the label leaves,
            // and a long one ends in "…" instead of overflowing.
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: AppSpacing.xs),
              Icon(AppIcons.chevronRight, color: colors.onSurfaceVariant),
            ],
          ],
        ),
      ),
    );
  }
}
