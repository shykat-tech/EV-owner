import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The paths of every asset bundled in the app (from Flutter's asset
/// manifest). Lets screens check "does this optional file exist?" before
/// using it: the onboarding video, a car photo in a specific colour.
final assetManifestProvider = FutureProvider<Set<String>>((ref) async {
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  return manifest.listAssets().toSet();
});
