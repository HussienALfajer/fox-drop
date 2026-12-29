import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'pictures.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  if (drawing) setUpAll(preparePictures);
  await testMain();
}
