import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/owner_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/member_avatar.dart';
import '../../widgets/motion.dart';
import '../../widgets/section_label.dart';
import '../../utils/haptics.dart';

/// Profile → Edit profile: the photo, full name and mobile number.
///
/// Prototype: saved on the phone right away. Phase 8: the server keeps
/// it, and a new number is confirmed with an SMS code first.
/// Known gap: the photo stays in image_picker's cache folder (like
/// document photos); copying it to app storage comes later.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  static const path = '/profile/edit';

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _owner = ref.read(ownerProvider);
  late final _name = TextEditingController(text: _owner?.name ?? '');
  // The number without +880, like the sign-in screen: '1712345678'.
  late final _phone = TextEditingController(
    text: (_owner?.phone ?? '').replaceFirst('+880', ''),
  );
  late String? _photoPath = _owner?.photoPath;

  @override
  void initState() {
    super.initState();
    // Rebuild while typing: the avatar's initial follows the name.
    _name.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  /// A sheet: take a photo, choose one, or remove the current one.
  Future<void> _changePhoto() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true, // above everything
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(AppIcons.camera),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(sheet, 'camera'),
            ),
            ListTile(
              leading: const Icon(AppIcons.gallery),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(sheet, 'gallery'),
            ),
            if (_photoPath != null)
              ListTile(
                leading: const Icon(AppIcons.delete),
                title: const Text('Remove photo'),
                onTap: () => Navigator.pop(sheet, 'remove'),
              ),
          ],
        ),
      ),
    );
    if (choice == null) return; // dismissed
    if (choice == 'remove') {
      setState(() => _photoPath = null);
      return;
    }
    // A square, smallish photo is plenty for an avatar.
    final file = await ImagePicker().pickImage(
      source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 600,
      imageQuality: 85,
    );
    if (file == null || !mounted) return; // cancelled, or screen gone
    setState(() => _photoPath = file.path);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await ref
        .read(ownerProvider.notifier)
        .updateProfile(
          name: _name.text.trim(),
          phone: '+880${_phone.text}',
          photoPath: _photoPath,
        );
    if (!mounted) return;
    Haptics.lightImpact();
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Profile saved')));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          children: staggered([
            // The avatar, large, with a small camera button on its edge.
            Center(
              child: Pressable(
                onTap: _changePhoto,
                child: Semantics(
                  button: true,
                  label: 'Change photo',
                  child: SizedBox(
                    width: 108,
                    height: 108,
                    child: Stack(
                      children: [
                        MemberAvatar(
                          name: _name.text,
                          photoPath: _photoPath,
                          size: 108,
                          ring: true,
                        ),
                        Positioned(
                          right: 2,
                          bottom: 2,
                          child: Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.pill,
                              border: Border.all(
                                color: AppColors.background,
                                width: 2.5,
                              ),
                            ),
                            child: const Icon(
                              AppIcons.camera,
                              size: 16,
                              color: AppColors.onPill,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Center(
              child: TextButton(
                onPressed: _changePhoto,
                child: Text(_photoPath == null ? 'Add photo' : 'Change photo'),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const SectionLabel('Full name'),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.name],
              decoration: const InputDecoration(hintText: 'Your name'),
              validator: (value) => (value ?? '').trim().length < 2
                  ? 'Please enter your name'
                  : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            const SectionLabel('Mobile number'),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumberNational],
              decoration: const InputDecoration(
                prefixText: '+880 ',
                hintText: '1712 345678',
              ),
              // Only digits, at most 10 (e.g. 1712345678).
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              validator: (value) {
                final digits = value ?? '';
                if (digits.length != 10 || !digits.startsWith('1')) {
                  return 'Enter a 10-digit number, e.g. 1712345678';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Later, a new number will be confirmed with a code by SMS.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            FilledButton(onPressed: _save, child: const Text('Save')),
          ]),
        ),
      ),
    );
  }
}
