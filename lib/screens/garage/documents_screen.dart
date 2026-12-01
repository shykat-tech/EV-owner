import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/vehicle_document.dart';
import '../../providers/documents_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/glass_panel.dart';
import '../../theme/app_icons.dart';

/// Garage → Documents: every car document, soonest expiry first.
/// Due-soon and expired ones are highlighted. Swipe left to delete.
class DocumentsScreen extends ConsumerWidget {
  const DocumentsScreen({super.key});

  static const addPath = '/garage/documents/add';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final documents = ref.watch(documentsProvider);
    final today = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Documents'),
        actions: [
          IconButton(
            tooltip: 'Add document',
            icon: const Icon(AppIcons.add),
            onPressed: () => context.go(addPath),
          ),
        ],
      ),
      body: documents.isEmpty
          ? const _EmptyState()
          // ListView.builder: builds rows only as they scroll into view
          // (like a virtualised list in React).
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.bottomClearance,
              ),
              itemCount: documents.length,
              itemBuilder: (context, index) {
                final document = documents[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _DismissibleDocument(document: document, today: today),
                );
              },
            ),
    );
  }
}

/// A document row you can swipe left to delete (with Undo).
class _DismissibleDocument extends ConsumerWidget {
  const _DismissibleDocument({required this.document, required this.today});

  final VehicleDocument document;
  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final notifier = ref.read(documentsProvider.notifier);

    return Dismissible(
      // The key tells Flutter which row this is, so the right one is removed.
      key: ValueKey(document.id),
      direction: DismissDirection.endToStart, // swipe right → left only
      // What shows behind the row while swiping.
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.lg),
        decoration: BoxDecoration(
          color: colors.error,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Icon(AppIcons.delete, color: colors.onError),
      ),
      onDismissed: (_) {
        notifier.remove(document.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${document.type.label} deleted'),
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () => notifier.add(document),
            ),
          ),
        );
      },
      child: DocumentRow(document: document, today: today),
    );
  }
}

/// One document: icon, name, status text, photo thumbnail.
/// Public: Home's "Coming up" can reuse the colours via [statusColor].
class DocumentRow extends StatelessWidget {
  const DocumentRow({super.key, required this.document, required this.today});

  final VehicleDocument document;
  final DateTime today;

  /// Amber when due soon, red when expired, normal otherwise.
  static Color? statusColor(BuildContext context, DocumentStatus status) {
    return switch (status) {
      DocumentStatus.expired => Theme.of(context).colorScheme.error,
      DocumentStatus.dueSoon => AppColors.warning,
      DocumentStatus.valid => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final highlight = statusColor(context, document.status(today));
    final photoPath = document.photoPath;

    return GlassPanel(
      borderColor: highlight,
      child: Row(
        children: [
          Icon(document.type.icon, color: highlight ?? colors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(document.type.label, style: textTheme.titleSmall),
                Text(
                  document.describe(today),
                  style: textTheme.bodySmall?.copyWith(
                    color: highlight ?? colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (photoPath != null)
            ClipRSuperellipse(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Image.file(
                File(photoPath),
                width: AppSpacing.xxl,
                height: AppSpacing.xxl,
                fit: BoxFit.cover,
                // If the photo file is gone, show an icon instead of crashing.
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(AppIcons.photo),
              ),
            ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              AppIcons.folder,
              size: AppSpacing.xxl,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: AppSpacing.md),
            Text('No documents yet', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Add your tax token, insurance and more. '
              "We'll remind you before they expire.",
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: () => context.go(DocumentsScreen.addPath),
              icon: const Icon(AppIcons.add),
              label: const Text('Add document'),
            ),
          ],
        ),
      ),
    );
  }
}
