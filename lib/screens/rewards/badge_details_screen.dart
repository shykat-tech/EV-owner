import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/club_badge.dart';
import '../../providers/badges_provider.dart';
import '../../providers/owner_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../widgets/badge_medal.dart';
import '../../widgets/motion.dart';
import 'share_badge.dart';

/// Rewards → one badge: the medal, large (drag to spin it), when it was
/// earned or how far to go, its reward, and Share.
class BadgeDetailsScreen extends ConsumerWidget {
  const BadgeDetailsScreen({super.key, required this.badgeId});

  final String badgeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(ownerProvider);
    // Find this badge's progress in the list (null if the id is unknown).
    final progress = ref
        .watch(badgesProvider)
        .where((b) => b.badge.id == badgeId)
        .firstOrNull;
    if (owner == null || progress == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Badge not found')),
      );
    }

    final badge = progress.badge;
    final reward = badge.reward;
    final unlocked = progress.unlockedAt;
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.bottomClearance,
        ),
        children: staggered([
          Center(
            child: SpinnableMedal(
              progress: progress,
              backText: unlocked == null
                  ? 'EV CLUB'
                  : 'EV CLUB\n${formatDate(unlocked).toUpperCase()}',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Drag to spin',
            textAlign: TextAlign.center,
            style: textTheme.labelSmall?.copyWith(
              color: AppColors.textTertiary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            badge.title,
            textAlign: TextAlign.center,
            style: textTheme.headlineLarge,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            unlocked == null
                ? progress.describe()
                : 'Earned ${formatDate(unlocked)}',
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          if (unlocked == null) ...[
            const SizedBox(height: AppSpacing.md),
            // A thin capsule progress bar.
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: LinearProgressIndicator(
                value: progress.progress,
                minHeight: 4,
                color: AppColors.accent,
                backgroundColor: AppColors.surfaceHighest,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Text(
            badge.description,
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge,
          ),
          if (reward != null) ...[
            const SizedBox(height: AppSpacing.xl),
            _RewardPanel(reward: reward, ready: unlocked != null),
          ],
          const SizedBox(height: AppSpacing.lg),
          if (reward != null && unlocked != null)
            FilledButton.icon(
              onPressed: () =>
                  context.go('/home/rewards/badge/${badge.id}/pass'),
              icon: const Icon(AppIcons.qrCode),
              label: const Text('Use reward'),
            ),
          if (unlocked != null)
            TextButton.icon(
              onPressed: () => shareBadge(badge, owner.car.displayName),
              icon: const Icon(AppIcons.share),
              label: const Text('Share'),
            ),
        ]),
      ),
    );
  }
}

/// What the badge gives you, and whether it's ready.
class _RewardPanel extends StatelessWidget {
  const _RewardPanel({required this.reward, required this.ready});

  final BadgeReward reward;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: ShapeDecoration(
        color: AppColors.surfaceHigh,
        shape: AppShapes.continuous(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                ready ? AppIcons.gift : AppIcons.lock,
                size: 18,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                ready ? 'YOUR REWARD' : 'UNLOCK TO GET',
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(reward.offer, style: textTheme.titleMedium),
          Text(
            reward.partnerName,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            reward.details,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
