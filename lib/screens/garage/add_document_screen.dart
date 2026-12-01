import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/vehicle_document.dart';
import '../../providers/documents_provider.dart';
import '../../theme/app_spacing.dart';
import '../../utils/date_format.dart';
import '../../widgets/glass_panel.dart';
import '../../widgets/section_label.dart';

/// Garage → Documents → Add: pick a type, an expiry date and (optionally)
/// a photo of the document.
class AddDocumentScreen extends ConsumerStatefulWidget {
  const AddDocumentScreen({super.key});

  @override
  ConsumerState<AddDocumentScreen> createState() => _AddDocumentScreenState();
}

class _AddDocumentScreenState extends ConsumerState<AddDocumentScreen> {
  // The form's local state: only this screen needs it, so setState is fine.
  DocumentType? _type;
  DateTime? _expiryDate;
  String? _photoPath;

  bool get _canSave => _type != null && _expiryDate != null;

  Future<void> _pickDate() async {
    final now = DateTime.now();
    // showDatePicker opens Material's calendar dialog and waits (await)
    // until the owner picks a date (or cancels → null).
    final picked = await showDatePicker(
      context: context,
      helpText: 'Expiry date',
      initialDate: _expiryDate ?? DateTime(now.year + 1, now.month, now.day),
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 20),
    );
    if (picked != null) setState(() => _expiryDate = picked);
  }

  Future<void> _pickPhoto() async {
    // 1. Ask: camera or gallery? A bottom sheet slides up from the bottom.
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              // Close the sheet and hand back the chosen value.
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return; // sheet dismissed

    // 2. Open the camera / gallery. Smaller + compressed to save space.
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (file == null) return; // cancelled

    // After an `await`, the screen may have been closed meanwhile.
    // `mounted` is false then, and calling setState would crash.
    if (!mounted) return;
    setState(() => _photoPath = file.path);
  }

  Future<void> _save() async {
    final document = VehicleDocument(
      // Microseconds since 1970: unique enough for a prototype.
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      type: _type!,
      expiryDate: _expiryDate!,
      photoPath: _photoPath,
    );
    await ref.read(documentsProvider.notifier).add(document);
    if (!mounted) return;
    context.pop(); // back to the list
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final expiryDate = _expiryDate;
    final photoPath = _photoPath;

    return Scaffold(
      appBar: AppBar(title: const Text('Add document')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.bottomClearance,
        ),
        children: [
          const SectionLabel('Type'),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              // DocumentType.values = every value of the enum, in order.
              for (final type in DocumentType.values)
                ChoiceChip(
                  avatar: Icon(type.icon, size: AppSpacing.md + AppSpacing.xs),
                  label: Text(type.label),
                  selected: _type == type,
                  onSelected: (_) => setState(() => _type = type),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          const SectionLabel('Expiry date'),
          GlassPanel(
            onTap: _pickDate,
            child: Row(
              children: [
                Icon(Icons.event_outlined, color: colors.primary),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    expiryDate == null
                        ? 'Choose a date'
                        : formatDate(expiryDate),
                    style: textTheme.bodyLarge?.copyWith(
                      color: expiryDate == null
                          ? colors.onSurfaceVariant
                          : colors.onSurface,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right, color: colors.onSurfaceVariant),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          const SectionLabel('Photo (optional)'),
          GlassPanel(
            onTap: _pickPhoto,
            padding: EdgeInsets.zero,
            child: SizedBox(
              height: 180,
              width: double.infinity,
              child: photoPath == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_a_photo_outlined,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Add a photo of the document',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    )
                  // Image.file shows a picture from the phone's storage.
                  : Image.file(File(photoPath), fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          FilledButton(
            onPressed: _canSave ? _save : null, // disabled until ready
            child: const Text('Save document'),
          ),
        ],
      ),
    );
  }
}
