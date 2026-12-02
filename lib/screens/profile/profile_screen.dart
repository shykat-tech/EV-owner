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
import '../../theme/app_icons.dart';
import '../../widgets/motion.dart';
import '../../widgets/sos_button.dart';
import '../sos/sos_screen.dart';

/// "My Profile" (opened from the avatar on Home, over the tabs), laid out
/// like Shykat's reference: a round glass back button, a header card
/// (avatar, name, number; opens the member pass), grouped glass menus,
/// the SOS card, and Sign out in red.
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

    return Scaffold(
      appBar: AppBar(
        // Our own round glass back button instead of the plain chevron.
        automaticallyImplyLeading: false,
        leadingWidth: AppSpacing.md + 40,
        leading: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.md),
          child: Center(child: _BackButton(onPressed: () => context.pop())),
        ),
        title: Text('My Profile', style: textTheme.titleLarge),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.xxl, // no tab bar on this page
        ),
        children: staggered([
          _ProfileHeader(
            name: owner.name,
            phone: _prettyPhone(owner.phone),
            detail:
                '${owner.memberNumber} · since '
                '${formatMonthShort(owner.joinedAt)} ${owner.joinedAt.year}',
            onTap: () => context.push('/profile/pass'),
          ),
          const SizedBox(height: AppSpacing.md),
          _MenuGroup(
            rows: [
              _MenuRow(
                icon: AppIcons.car,
                label: 'My Vehicle',
                // `?.toString()`: the plate as text, or null → a nudge.
                value: owner.car.plate?.toString() ?? 'Add number plate',
                onTap: () => context.push('/profile/car'),
              ),
              _MenuRow(
                icon: AppIcons.badge,
                label: 'Rewards & badges',
                onTap: () => context.go('/rewards'),
              ),
              const _MenuRow(
                icon: AppIcons.people,
                label: 'Emergency contacts',
                value: 'Coming soon',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          // Emergency SOS: hold the red button for 3 seconds.
          const _SosPanel(),
          const SizedBox(height: AppSpacing.md),
          _MenuGroup(
            rows: [
              const _MenuRow(
                icon: AppIcons.globe,
                label: 'Language',
                value: 'English',
              ),
              _MenuRow(
                icon: AppIcons.bell,
                label: 'Notifications',
                value: 'Send a test',
                onTap: () => _testNotification(context, ref),
              ),
              _MenuRow(
                icon: AppIcons.headset,
                label: 'Contact us',
                onTap: () => context.go('/home/concierge'),
              ),
              _MenuRow(
                icon: AppIcons.signOut,
                label: 'Sign out',
                destructive: true,
                onTap: () => _signOut(ref),
              ),
            ],
          ),
        ]),
      ),
    );
  }

  /// '+8801712345678' → '+880 1712-345678' (easier to read).
  static String _prettyPhone(String phone) {
    if (!phone.startsWith('+880') || phone.length != 14) return phone;
    return '+880 ${phone.substring(4, 8)}-${phone.substring(8)}';
  }
}

/// The top card: avatar in a silver ring, name, number and member
/// details, and a chevron. Opens the member pass (QR).
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.name,
    required this.phone,
    required this.detail,
    required this.onTap,
  });

  final String name;
  final String phone;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final accent = AppAccent.of(context);
    final initial = name.trim().isEmpty ? '' : name.trim()[0];

    return Pressable(
      onTap: onTap,
      pressedScale: 0.98,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: AppShapes.frostedCard(),
        child: Row(
          children: [
            // The ring: a silver gradient circle with the avatar inset.
            Container(
              width: 56,
              height: 56,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: accent.gradient,
              ),
              child: Container(
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surface,
                ),
                child: Text(initial, style: textTheme.titleLarge),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium,
                  ),
                  Text(
                    phone,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary.withValues(alpha: 0.85),
                    ),
                  ),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              AppIcons.chevronRight,
              size: 16,
              color: AppColors.textPrimary,
            ),
          ],
        ),
      ),
    );
  }
}

/// A glass card holding menu rows, with hairlines between them that
/// start after the icon (inset), like iOS settings.
class _MenuGroup extends StatelessWidget {
  const _MenuGroup({required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      decoration: AppShapes.frostedCard(),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              const Divider(
                // Icon column (md + 18 + md) → the line starts at the text.
                indent: AppSpacing.md * 2 + 18,
                endIndent: AppSpacing.md,
              ),
            rows[i],
          ],
        ],
      ),
    );
  }
}

/// One menu row: icon, label, an optional value, and a chevron when it
/// does something. [destructive] (Sign out) is red, like the reference.
class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    this.value,
    this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colour = destructive ? AppColors.destructive : AppColors.textPrimary;
    final text = value;

    return Pressable(
      onTap: onTap,
      pressedScale: 0.99,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 5, // ~44 px rows, like the reference
        ),
        // LayoutBuilder: the row's width. The label comes first (up to
        // 60% of it); the value takes what's left, aligned right, and ends
        // in "…" if it's too long (a long plate, or large text).
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              Icon(icon, size: 18, color: colour),
              const SizedBox(width: AppSpacing.md),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * 0.6,
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(color: colour),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: text == null
                    ? const SizedBox.shrink()
                    : Text(
                        text,
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          // Values in soft white, like the reference.
                          color: AppColors.textPrimary.withValues(alpha: 0.85),
                        ),
                      ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Icon(
                  AppIcons.chevronRight,
                  size: 16,
                  color: destructive
                      ? AppColors.destructive
                      : AppColors.textPrimary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The emergency panel: the SOS button (hold 3 s) and what it does.
/// A glass card like the menu groups; the button is the red.
class _SosPanel extends StatelessWidget {
  const _SosPanel();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppShapes.frostedCard(),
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

/// The round glass back button of the reference: 40 px, a frosted fill,
/// a faint rim and a small chevron.
class _BackButton extends StatelessWidget {
  const _BackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Back',
      child: Pressable(
        onTap: onPressed,
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surfaceHigh,
            border: Border.fromBorderSide(
              BorderSide(color: AppColors.cardEdge, width: 0.8),
            ),
          ),
          child: const Icon(
            AppIcons.chevronLeft,
            size: 20,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
