import 'package:flutter/services.dart';

/// Knows which optional image files were added to the app (3D pictures, mascot PNGs), so a
/// widget can pick the PNG or its drawn fallback in the very first frame, without flicker.
///
/// [preload] reads the asset manifest once (main() awaits it). Until it has run (for example in
/// widget tests) [has] answers null and widgets fall back to "try the file, draw the fallback
/// while it loads or if it fails".
class BfAssets {
  BfAssets._();

  static Set<String>? _known;

  static Future<void> preload([AssetBundle? bundle]) async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(bundle ?? rootBundle);
      _known = manifest.listAssets().toSet();
    } catch (_) {
      _known = null;     // no manifest: keep the "try and fall back" behaviour
    }
  }

  /// true = the file is bundled, false = it is not, null = not known yet.
  static bool? has(String path) => _known?.contains(path);

  /// Tests use this to pretend a set of files is (or is not) bundled.
  static set debugKnown(Set<String>? paths) => _known = paths;
}
