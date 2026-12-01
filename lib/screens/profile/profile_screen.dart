import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/charging_provider.dart';
import '../../providers/concierge_provider.dart';
import '../../providers/documents_provider.dart';
import '../../providers/onboarding_provider.dart';
import '../../providers/owner_provider.dart';
import '../../providers/rsvp_provider.dart';
import '../../providers/trips_provider.dart';
import '../../services/notification_service.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/glass_panel.dart';
import '../../widgets/member_card.dart';

/// Profile tab: membership card and the owner's details.
/// Emergency contacts and language come later.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _restartOnboarding(WidgetRef ref) async {
    // Clear the documents and the onboarding draft first...
    await ref.read(documentsProvider.notifier).clearAll();
    await ref.read(chargingProvider.notifier).clearAll();
    await ref.read(rsvpProvider.notifier).clearAll();
    ref.read(conciergeProvider.notifier).clearAll();
    ref.read(liveTripProvider.notifier).discard();
    await ref.read(tripsProvider.notifier).clearAll();
    ref.invalidate(onboardingProvider);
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

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.bottomClearance,
        ),
        children: [
          MemberCard(
            memberName: owner.name,
            memberNumber: owner.memberNumber,
            carName: owner.car.displayName,
            memberSince: owner.joinedAt.year.toString(),
          ),
          const SizedBox(height: AppSpacing.lg),
          GlassPanel(
            child: Column(
              children: [
                _DetailRow(label: 'Name', value: owner.name),
                _DetailRow(label: 'Mobile', value: owner.phone),
                _DetailRow(label: 'Car', value: owner.car.displayName),
                _DetailRow(label: 'Colour', value: owner.car.colourName),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          GlassPanel(
            onTap: () => _testNotification(context, ref),
            child: Row(
              children: [
                Icon(Icons.notifications_outlined, color: colors.primary),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Notifications', style: textTheme.titleSmall),
                      Text(
                        'Reminders 30 and 7 days before documents expire. '
                        'Tap to send a test.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: TextButton(
              onPressed: () => _restartOnboarding(ref),
              style: TextButton.styleFrom(
                foregroundColor: colors.onSurfaceVariant,
                textStyle: textTheme.labelLarge,
              ),
              child: const Text('Restart onboarding (demo)'),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Label ........ value" on one line.
class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              value,
              style: textTheme.bodyMedium,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
