import 'dart:async';
import 'dart:io';

import 'package:alchemist/alchemist.dart';
import 'package:core_theme/core_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// The goldens are made on Linux only (CI, and scripts/goldens.mjs in Docker),
// with the licensed font that scripts/fonts.mjs fetches into .fonts/ (DS.3,
// docs/code/infra.md "Fonts"). On another system they are skipped.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await _loadFont();
  return AlchemistConfig.runWithConfig(
    config: AlchemistConfig(
      platformGoldensConfig: PlatformGoldensConfig(
        platforms: {HostPlatform.linux},
      ),
      ciGoldensConfig: const CiGoldensConfig(enabled: false),
    ),
    run: testMain,
  );
}

// Registers every file in .fonts/ under the family the text styles name, so
// the goldens render with the real font.
Future<void> _loadFont() async {
  // flutter test runs in the package's folder, two levels below the root.
  final fonts = Directory('${Directory.current.parent.parent.path}/.fonts');
  final files = fonts.existsSync()
      ? fonts.listSync().whereType<File>().where((f) => f.path.endsWith('.ttf'))
      : const <File>[];
  if (files.isEmpty) {
    if (Platform.isLinux) {
      throw StateError(
        'No font in ${fonts.path}: run `node scripts/fonts.mjs` first.',
      );
    }
    return;
  }
  final loader = FontLoader(FoxTextStyles.titleMd.fontFamily!);
  for (final file in files) {
    final bytes = file.readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}
