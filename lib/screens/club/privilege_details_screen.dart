import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/club_data.dart';
import '../../theme/app_accent.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_icons.dart';
import '../../widgets/motion.dart';

/// Club → Privilege: the partner's offer and how to use it,
/// then "Show my card" (the membership card with QR).
class PrivilegeDetailsScreen extends StatelessWidget {
  const PrivilegeDetailsScreen({super.key, required this.privilegeId});

  final String privilegeId;

  @override
  Widget build(BuildContext context) {
    final privilege = ClubData.privilegeById(privilegeId);
    if (privilege == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This offer is no longer available.')),
      );
    }

    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final accent = AppAccent.of(context);

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.bottomClearance,
        ),
        children: staggered([
          Container(
            height: 140,
            decoration: BoxDecoration(
              gradient: accent.gradient,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Icon(privilege.icon, size: 64, color: accent.onAccent),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            privilege.category.toUpperCase(),
            style: textTheme.labelSmall?.copyWith(
              color: colors.primary,
              letterSpacing: 2,
            ),
          ),
          Text(privilege.partnerName, style: textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.sm),
          Text(privilege.offer, style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          Text(
            privilege.details,
            style: textTheme.bodyLarge?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton.icon(
            onPressed: () =>
                context.go('/home/club/privilege/${privilege.id}/card'),
            icon: const Icon(AppIcons.qrCode),
            label: const Text('Show my card'),
          ),
        ]),
      ),
    );
  }
}
