import 'dart:io';

import 'package:core_ui/core_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The app's assets as a build lists them. The brand's files are not in this
/// repository, so the SDK's own Roboto stands in for them.
class _Assets extends CachingAssetBundle {
  _Assets(this.files);

  final Map<String, ByteData> files;

  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage({
        for (final file in files.keys)
          file: [
            {'asset': file},
          ],
      })!;
    }
    return files[key]!;
  }
}

ByteData _roboto(String weight) {
  final sdk = Platform.environment['FLUTTER_ROOT']!;
  final name = 'roboto-$weight.ttf'.toLowerCase();
  // The files' letter case differs between the systems' SDKs.
  return Directory('$sdk/bin/cache/artifacts/material_fonts')
      .listSync()
      .whereType<File>()
      .singleWhere((file) => file.path.toLowerCase().endsWith(name))
      .readAsBytesSync()
      .buffer
      .asByteData();
}

const _folder = 'packages/core_ui/fonts';

Map<String, ByteData> _fonts() => {
  '$_folder/README.md': ByteData(1),
  // Not in the order of the weights: the order must not matter.
  for (final (name, weight) in [
    ('Bold', 'Bold'),
    ('Book', 'Regular'),
    ('Medium', 'Medium'),
  ]) ...{
    '$_folder/CoFoSansProArabic-$name.ttf': _roboto(weight),
    '$_folder/FoxDropLira-$name.ttf': _roboto(weight),
  },
};

double _width(String family, FontWeight weight) {
  final painter = TextPainter(
    text: TextSpan(
      text: 'Hamburgefonts 1,250',
      style: TextStyle(fontFamily: family, fontSize: 100, fontWeight: weight),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  return painter.width;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('without the files, a build for development goes on', () async {
    final bundle = _Assets({'$_folder/README.md': ByteData(1)});
    await loadFoxFonts(bundle: bundle, required: false);
  });

  test('without the files, a release build stops and says what to run', () {
    final bundle = _Assets({'$_folder/README.md': ByteData(1)});
    expect(
      loadFoxFonts(bundle: bundle, required: true),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('node scripts/fetch-fonts.mjs'),
        ),
      ),
    );
  });

  test('a release build stops when one weight is missing', () {
    final files = _fonts()..remove('$_folder/CoFoSansProArabic-Medium.ttf');
    expect(
      loadFoxFonts(bundle: _Assets(files), required: true),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('CoFoSansProArabic-Medium.ttf'),
        ),
      ),
    );
  });

  test('each weight is drawn with its own file, in both families', () async {
    final alone = <FontWeight, double>{};
    for (final (weight, file) in [
      (FoxType.book, 'Regular'),
      (FoxType.medium, 'Medium'),
      (FoxType.bold, 'Bold'),
    ]) {
      final loader = FontLoader('Alone $file')
        ..addFont(Future.value(_roboto(file)));
      await loader.load();
      alone[weight] = _width('Alone $file', weight);
    }
    expect(alone.values.toSet(), hasLength(3), reason: 'the weights differ');

    await loadFoxFonts(bundle: _Assets(_fonts()), required: true);
    for (final family in [FoxType.family, FoxType.signFamily]) {
      for (final MapEntry(key: weight, value: width) in alone.entries) {
        expect(_width(family, weight), width, reason: '$family $weight');
      }
    }
  });
}
