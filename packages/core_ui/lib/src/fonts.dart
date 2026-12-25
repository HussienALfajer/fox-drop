import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'generated/tokens.dart';

const _folder = 'packages/core_ui/fonts/';

/// The start of each family's file names.
const _families = {
  'CoFoSansProArabic-': FoxType.family,
  'FoxDropLira-': FoxType.signFamily,
};

/// One file per weight of [FoxType]; the engine reads the weight in the file.
const _weights = ['Book', 'Medium', 'Bold'];

/// Loads the brand's typeface; called before the first frame.
///
/// The files are not in this public repository (`fonts/README.md`), so a
/// clone, a test and a pull request's build run without them, in the system's
/// font. A release build that lacks one stops here, before its first screen.
Future<void> loadFoxFonts({
  AssetBundle? bundle,
  bool required = kReleaseMode,
}) async {
  final assets = bundle ?? rootBundle;
  final manifest = await AssetManifest.loadFromAssetBundle(assets);
  final built = manifest.listAssets().toSet();
  final missing = <String>[];
  final loaders = <FontLoader>[];
  for (final MapEntry(key: start, value: family) in _families.entries) {
    final loader = FontLoader(family);
    for (final weight in _weights) {
      final file = '$start$weight.ttf';
      if (built.contains('$_folder$file')) {
        loader.addFont(assets.load('$_folder$file'));
      } else {
        missing.add(file);
      }
    }
    loaders.add(loader);
  }
  if (missing.isNotEmpty) {
    final message =
        'Built without the brand\'s fonts (${missing.join(', ')}): run '
        '`node scripts/fetch-fonts.mjs`, then build again.';
    if (required) throw StateError(message);
    debugPrint(message);
    return;
  }
  await Future.wait([for (final loader in loaders) loader.load()]);
}
