import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// A QR code on a white rounded tile (scanners read dark-on-white best).
class QrBox extends StatelessWidget {
  const QrBox({super.key, required this.data, this.size = 200});

  /// The text the QR code contains, e.g. "EVCLUB:EVC 0001 2846".
  final String data;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.pill, // near-white
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: QrImageView(
        data: data,
        size: size,
        padding: EdgeInsets.zero,
        eyeStyle: const QrEyeStyle(
          eyeShape: QrEyeShape.square,
          color: AppColors.onPill,
        ),
        dataModuleStyle: const QrDataModuleStyle(
          dataModuleShape: QrDataModuleShape.square,
          color: AppColors.onPill,
        ),
      ),
    );
  }
}
