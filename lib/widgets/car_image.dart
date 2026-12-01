import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers/asset_manifest_provider.dart';
import '../theme/app_icons.dart';

/// A car picture in a chosen colour.
///
/// 1. If there's a real photo in that colour, it uses it:
///    `byd_seal.webp` + "Arctic Blue" → `byd_seal_arctic_blue.webp`.
/// 2. Otherwise it recolours the base photo in code (approximate).
/// 3. No photo at all: a car icon in the colour.
///
/// Changing the colour cross-fades between pictures.
class CarImage extends ConsumerWidget {
  const CarImage({
    super.key,
    required this.imagePath,
    required this.colour,
    required this.colourName,
  });

  final String? imagePath;
  final Color colour;
  final String colourName;

  /// `assets/cars/byd_seal.webp` + "Arctic Blue"
  /// → `assets/cars/byd_seal_arctic_blue.webp`
  static String colourPath(String imagePath, String colourName) {
    final suffix = colourName.toLowerCase().replaceAll(' ', '_');
    return imagePath.replaceFirst('.webp', '_$suffix.webp');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final base = imagePath;
    final Widget picture;

    if (base == null) {
      picture = Icon(AppIcons.car, size: 120, color: colour);
    } else {
      final exact = colourPath(base, colourName);
      // `.value` is null while the manifest loads: tint until we know.
      final hasExact = ref.watch(assetManifestProvider).value?.contains(exact);
      picture = hasExact == true
          ? Image.asset(exact, fit: BoxFit.contain)
          : ColorFiltered(
              colorFilter: ColorFilter.matrix(_recolour(colour)),
              child: Image.asset(base, fit: BoxFit.contain),
            );
    }

    // AnimatedSwitcher: when the key (the colour) changes, the old picture
    // fades out and the new one fades in.
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      child: KeyedSubtree(key: ValueKey('$base/$colourName'), child: picture),
    );
  }

  /// A 4×5 colour matrix: each output channel = brightness of the pixel ×
  /// (a bit of the target colour + a bit of grey). Keeps light and shadow
  /// (highlights, tyres, windows stay dark) but swaps the paint colour.
  /// Alpha stays as it was, so the transparent background stays clear.
  static List<double> _recolour(Color target) {
    const tint = 1.25; // how strongly the colour shows
    const grey = 0.3; // keeps white highlights from turning fully coloured
    // How each channel adds up to brightness (standard luminance weights).
    const lr = 0.2126, lg = 0.7152, lb = 0.0722;

    List<double> row(double channel) {
      final k = channel * tint + grey;
      return [lr * k, lg * k, lb * k, 0, 0];
    }

    return [
      ...row(target.r),
      ...row(target.g),
      ...row(target.b),
      0, 0, 0, 1, 0, // alpha unchanged
    ];
  }
}
