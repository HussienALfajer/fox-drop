import 'dart:async';

import 'package:alchemist/alchemist.dart';

/// Only the CI goldens: their text is drawn as blocks, so neither the platform
/// nor the brand's fonts, absent from a pull request, change a picture.
Future<void> testExecutable(FutureOr<void> Function() testMain) =>
    AlchemistConfig.runWithConfig(
      config: const AlchemistConfig(
        platformGoldensConfig: PlatformGoldensConfig(enabled: false),
      ),
      run: () async => testMain(),
    );
