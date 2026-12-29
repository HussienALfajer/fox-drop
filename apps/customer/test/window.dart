// The customer app in a window of the computer, to try a screen with the mouse:
// `node scripts/local-run.mjs window` builds it apart, answers it, and reloads
// it after each edit. It is the app itself but for what only a phone has, which
// the tests' stand-ins give.
import 'package:core_auth/core_auth.dart';
import 'package:core_ui/core_ui.dart';
import 'package:customer/src/app.dart';
import 'package:customer/src/location/position.dart';
import 'package:customer/src/media_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'fakes.dart';
import 'support.dart';

/// Takes the mouse for a finger, so it drags a page as one does.
class _MouseAsFinger extends WidgetsFlutterBinding {
  @override
  void handlePointerEvent(PointerEvent event) => super.handlePointerEvent(
    event is PointerDownEvent ||
            event is PointerMoveEvent ||
            event is PointerUpEvent ||
            event is PointerCancelEvent
        ? event.copyWith(kind: PointerDeviceKind.touch)
        : event,
  );
}

Future<void> main() async {
  _MouseAsFinger();
  debugDefaultTargetPlatformOverride = TargetPlatform.android;
  WidgetsApp.debugAllowBannerOverride = false;
  await loadFoxFonts();
  final app = TestApp(signedIn: true, ride: true)..keepPlace();
  runApp(
    UncontrolledProviderScope(
      container: appContainer(
        overrides: [
          ...app.phone,
          mediaLoaderProvider.overrideWithValue(NetworkImage.new),
          positionSourceProvider.overrideWithValue(FakePositionSource()),
        ],
      ),
      child: const CustomerApp(),
    ),
  );
}
