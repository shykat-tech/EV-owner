import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// The owner's avatar: their photo if they set one (Edit profile),
/// otherwise their initial on a light-to-deep blue gradient.
/// With [ring], a thin silver ring around it (Profile header).
class MemberAvatar extends StatelessWidget {
  const MemberAvatar({
    super.key,
    required this.name,
    this.photoPath,
    this.size = 44,
    this.ring = false,
  });

  final String name;
  final String? photoPath;
  final double size;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '' : name.trim()[0].toUpperCase();
    final path = photoPath;
    final textTheme = Theme.of(context).textTheme;

    final Widget face = Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.avatarLight, AppColors.avatarDeep],
        ),
        // FileImage: a picture from the phone's storage.
        image: path == null
            ? null
            : DecorationImage(image: FileImage(File(path)), fit: BoxFit.cover),
      ),
      alignment: Alignment.center,
      child: path == null
          ? Text(
              initial,
              // The initial grows with the avatar.
              style: switch (size) {
                > 80 => textTheme.displaySmall,
                > 50 => textTheme.titleLarge,
                _ => textTheme.titleMedium,
              }?.copyWith(color: AppColors.textPrimary),
            )
          : null,
    );

    return Semantics(
      label: '$name, profile picture',
      image: true,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: ring
            ? Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.silverLight, AppColors.silverDark],
                  ),
                ),
                child: face,
              )
            : face,
      ),
    );
  }
}
